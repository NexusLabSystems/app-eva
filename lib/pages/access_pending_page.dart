import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../app_theme.dart';
import '../ui/eva_widgets.dart';

class AccessPendingPage extends StatelessWidget {
  const AccessPendingPage({super.key});

  @override
  Widget build(BuildContext context) {
    Widget passo(String texto, {required bool feito}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(
            feito ? Icons.check_circle : Icons.hourglass_top,
            size: 22,
            color: feito ? EvaColors.success : EvaColors.warning,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              texto,
              style: TextStyle(
                fontWeight: feito ? FontWeight.w500 : FontWeight.w700,
                color: EvaColors.text,
              ),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Acesso pendente')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
        children: [
          const Center(
            child: EvaIconSquare(
              icone: Icons.lock_clock_outlined,
              tamanho: 72,
              fundo: EvaColors.warningSoft,
              cor: EvaColors.warning,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Cadastro recebido',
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
            'Seu acesso ainda precisa ser liberado por um administrador. '
            'Assim que isso acontecer, o app abre sozinho.',
            textAlign: TextAlign.center,
            style: TextStyle(color: EvaColors.textMuted, height: 1.35),
          ),
          const SizedBox(height: 20),
          EvaSectionCard(
            child: Column(
              children: [
                passo('Conta criada', feito: true),
                passo('Nome de guerra e nº de ordem informados', feito: true),
                passo('Liberação pelo administrador', feito: false),
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => FirebaseAuth.instance.signOut(),
            icon: const Icon(Icons.logout),
            label: const Text('Sair e entrar com outra conta'),
          ),
        ],
      ),
    );
  }
}
