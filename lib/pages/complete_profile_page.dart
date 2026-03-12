import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/user_profile_service.dart';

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
        const SnackBar(content: Text('Preencha Nome de Guerra e Número de Ordem.')),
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao salvar: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Completar cadastro'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Informe seus dados operacionais para liberação de acesso.',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nomeCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nome de Guerra',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ordemCtrl,
              keyboardType: TextInputType.text,
              decoration: const InputDecoration(
                labelText: 'Número de Ordem',
                prefixIcon: Icon(Icons.confirmation_number_outlined),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _loading ? null : _salvar,
                child: _loading
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Salvar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
