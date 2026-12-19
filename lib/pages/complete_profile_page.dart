import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../services/user_profile_service.dart';
import '../ui/eva_widgets.dart';

class CompleteProfilePage extends StatefulWidget {
  final String? nomeGuerraInicial;
  final String? numeroOrdemInicial;

  const CompleteProfilePage({
    super.key,
    this.nomeGuerraInicial,
    this.numeroOrdemInicial,
  });

  @override
  State<CompleteProfilePage> createState() => _CompleteProfilePageState();
}

class _CompleteProfilePageState extends State<CompleteProfilePage> {
  final _svc = UserProfileService();
  final _nomeCtrl = TextEditingController();
  final _ordemCtrl = TextEditingController();

  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _nomeCtrl.text = widget.nomeGuerraInicial ?? '';
    _ordemCtrl.text = widget.numeroOrdemInicial ?? '';
  }

  @override
  void dispose() {
    _nomeCtrl.dispose();
    _ordemCtrl.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final nome = _nomeCtrl.text.trim();
    final ordem = _ordemCtrl.text.trim();

    if (nome.isEmpty || ordem.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Preencha Nome de Guerra e Número de Ordem.'),
        ),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      await _svc.updateDadosBasicos(
        uid: user.uid,
        nomeGuerra: nome,
        numeroOrdem: ordem,
      );
      // Ao salvar, o AuthGate receberá o profile atualizado e seguirá o fluxo.
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Completar cadastro')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
        children: [
          const Center(
            child: EvaIconSquare(icone: Icons.badge_outlined, tamanho: 72),
          ),
          const SizedBox(height: 16),
          const Text(
            'Quase lá',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTheme.fontHeading,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: EvaColors.text,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Informe seus dados operacionais para o administrador liberar seu acesso.',
            textAlign: TextAlign.center,
            style: TextStyle(color: EvaColors.textMuted, height: 1.35),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _nomeCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nome de guerra',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ordemCtrl,
            keyboardType: TextInputType.text,
            decoration: const InputDecoration(
              labelText: 'Número de ordem',
              prefixIcon: Icon(Icons.confirmation_number_outlined),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _loading ? null : _salvar,
            child: _loading
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Continuar'),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => FirebaseAuth.instance.signOut(),
            icon: const Icon(Icons.logout),
            label: const Text('Sair'),
          ),
        ],
      ),
    );
  }
}
