import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user_profile.dart';
import '../services/user_profile_service.dart';
import '../services/fcm_service.dart'; // ← NOVO

import 'abertura.dart';
import 'access_pending_page.dart';
import 'complete_profile_page.dart';
import 'main_shell_page.dart';
import 'login_page.dart';
import 'session_scope.dart';

class AuthGate extends StatelessWidget {
  AuthGate({super.key});

  final _profiles = UserProfileService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnap) {
        if (authSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = authSnap.data;
        if (user == null) return const MarcaPronto(child: LoginPage());

        return _ProfileGate(user: user, profiles: _profiles);
      },
    );
  }
}

class _ProfileGate extends StatefulWidget {
  final User user;
  final UserProfileService profiles;

  const _ProfileGate({required this.user, required this.profiles});

  @override
  State<_ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<_ProfileGate> {
  bool _ensuring = false;
  bool _fcmRegistered = false; // ← NOVO: garante que salva token apenas 1x
  int? _buildInstalado;
  bool _registrandoVersao = false;
  bool _falhaVersao = false;

  // Criado uma vez: no build() abriria um listener novo a cada setState.
  late final Stream<AppUserProfile?> _perfilStream = widget.profiles
      .watchProfile(widget.user.uid);

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform()
        .then((info) {
          if (!mounted) return;
          setState(() => _buildInstalado = int.tryParse(info.buildNumber) ?? 0);
        })
        .catchError((_) {
          if (mounted) setState(() => _buildInstalado = 0);
        });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUserProfile?>(
      stream: _perfilStream,
      builder: (context, snap) {
        if (snap.hasError) {
          return MarcaPronto(
            child: Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Erro ao carregar perfil: ${snap.error}'),
                ),
              ),
            ),
          );
        }

        if (!snap.hasData) {
          if (!_ensuring) {
            _ensuring = true;
            Future.microtask(() async {
              try {
                await widget.profiles.ensureProfile(widget.user);
              } catch (_) {}
            });
          }
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final profile = snap.data!;

        final nomeOk = (profile.nomeGuerra ?? '').trim().isNotEmpty;
        final ordemOk = (profile.numeroOrdem ?? '').trim().isNotEmpty;

        if (!nomeOk || !ordemOk) {
          return MarcaPronto(
            child: CompleteProfilePage(
              nomeGuerraInicial: profile.nomeGuerra,
              numeroOrdemInicial: profile.numeroOrdem,
            ),
          );
        }

        if (!profile.ativo) {
          return const MarcaPronto(child: AccessPendingPage());
        }

        // ── Usuário ativo: salva token FCM uma única vez por sessão ─────────
        if (!_fcmRegistered) {
          _fcmRegistered = true;
          Future.microtask(() => FCMService.instance.saveTokenForCurrentUser());
        }

        // ── Registra a versão do app no perfil antes de abrir o painel ─────
        // As regras do Firestore recusam leituras de quem não está com a
        // versão mínima registrada; por isso o painel só abre depois.
        final build = _buildInstalado;
        if (build == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (profile.versaoApp != build && !_falhaVersao) {
          if (!_registrandoVersao) {
            _registrandoVersao = true;
            Future.microtask(() async {
              try {
                await widget.profiles
                    .marcarVersaoApp(widget.user.uid, build)
                    .timeout(const Duration(seconds: 10));
              } catch (_) {
                if (mounted) setState(() => _falhaVersao = true);
              }
            });
          }
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return MarcaPronto(
          child: SessionScope(profile: profile, child: const MainShellPage()),
        );
      },
    );
  }
}
