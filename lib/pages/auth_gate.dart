import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user_profile.dart';
import '../services/user_profile_service.dart';
import '../services/fcm_service.dart'; // ← NOVO

import 'access_pending_page.dart';
import 'complete_profile_page.dart';
import 'home_dashboard_page.dart';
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
        if (user == null) return const LoginPage();

        return _ProfileGate(user: user, profiles: _profiles);
      },
    );
  }
}

class _ProfileGate extends StatefulWidget {
  final User user;
  final UserProfileService profiles;

  const _ProfileGate({
    required this.user,
    required this.profiles,
  });

  @override
  State<_ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<_ProfileGate> {
  bool _ensuring = false;
  bool _fcmRegistered = false; // ← NOVO: garante que salva token apenas 1x

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUserProfile?>(
      stream: widget.profiles.watchProfile(widget.user.uid),
      builder: (context, snap) {
        if (snap.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Erro ao carregar perfil: ${snap.error}'),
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

        final nomeOk  = (profile.nomeGuerra   ?? '').trim().isNotEmpty;
        final ordemOk = (profile.numeroOrdem  ?? '').trim().isNotEmpty;

        if (!nomeOk || !ordemOk) {
          return CompleteProfilePage(
            nomeGuerraInicial:   profile.nomeGuerra,
            numeroOrdemInicial:  profile.numeroOrdem,
          );
        }

        if (!profile.ativo) return const AccessPendingPage();

        // ── Usuário ativo: salva token FCM uma única vez por sessão ─────────
        if (!_fcmRegistered) {
          _fcmRegistered = true;
          Future.microtask(() => FCMService.instance.saveTokenForCurrentUser());
        }

        return SessionScope(
          profile: profile,
          child: const HomeDashboardPage(),
        );
      },
    );
  }
}