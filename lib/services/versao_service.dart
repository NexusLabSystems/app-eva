import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Verifica se há uma versão nova do app.
///
/// Lê o documento `config/app` do Firestore (1 leitura por abertura), com:
/// - `versaoAtual`  (número): build mais recente publicado (o número depois
///   do "+" em `version:` do pubspec.yaml, ex.: 1.0.1+2 → 2);
/// - `versaoMinima` (número, opcional): abaixo dela o aviso não pode ser
///   fechado;
/// - `urlDownload`  (texto): link do APK novo;
/// - `mensagem`     (texto, opcional): o que mudou.
///
/// Se o documento não existir ou não puder ser lido, não faz nada.
class VersaoService {
  static bool _jaVerificou = false;

  static Future<void> verificar(BuildContext context) async {
    if (_jaVerificou) return;
    _jaVerificou = true;

    try {
      final info = await PackageInfo.fromPlatform();
      final buildInstalado = int.tryParse(info.buildNumber) ?? 0;

      final doc = await FirebaseFirestore.instance
          .collection('config')
          .doc('app')
          .get();
      final dados = doc.data();
      if (dados == null) return;

      final versaoAtual = (dados['versaoAtual'] as num?)?.toInt() ?? 0;
      final versaoMinima = (dados['versaoMinima'] as num?)?.toInt() ?? 0;
      final url = (dados['urlDownload'] as String?)?.trim() ?? '';
      final mensagem = (dados['mensagem'] as String?)?.trim() ?? '';

      if (buildInstalado >= versaoAtual || url.isEmpty) return;
      final obrigatoria = buildInstalado < versaoMinima;

      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: !obrigatoria,
        builder: (ctx) => PopScope(
          canPop: !obrigatoria,
          child: AlertDialog(
            title: const Text('Nova versão disponível'),
            content: Text(
              [
                if (mensagem.isNotEmpty) mensagem,
                obrigatoria
                    ? 'Esta versão do app não é mais suportada. '
                          'Baixe e instale a versão nova para continuar.'
                    : 'Baixe e instale a versão nova por cima da atual. '
                          'Seus dados e login são mantidos.',
              ].join('\n\n'),
            ),
            actions: [
              if (!obrigatoria)
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Depois'),
                ),
              FilledButton(
                onPressed: () => launchUrl(
                  Uri.parse(url),
                  mode: LaunchMode.externalApplication,
                ),
                child: const Text('Baixar'),
              ),
            ],
          ),
        ),
      );
    } catch (_) {
      // Sem conexão, sem permissão ou documento inválido: ignora.
    }
  }
}
