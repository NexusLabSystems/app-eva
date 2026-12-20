import 'dart:async';

import 'app_firestore.dart';
import 'package:flutter/material.dart';
import 'package:ota_update/ota_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Verifica se há uma versão nova do app e atualiza com um toque.
///
/// Lê o documento `config/app` do Firestore (1 leitura por verificação), com:
/// - `versaoAtual`  (número): build mais recente publicado (o número depois
///   do "+" em `version:` do pubspec.yaml, ex.: 1.0.1+3 → 3);
/// - `versaoMinima` (número, opcional): abaixo dela o aviso não pode ser
///   fechado;
/// - `urlDownload`  (texto): link direto do APK novo (ex.: Firebase Storage);
/// - `mensagem`     (texto, opcional): o que mudou.
///
/// O app baixa o APK sozinho e abre o instalador do Android; a pessoa só
/// confirma "Atualizar". Se o documento não existir ou não puder ser lido,
/// não faz nada.
class VersaoService {
  /// Volta a conferir no máximo a cada 6 horas (o app pode ficar dias aberto
  /// em segundo plano).
  static const _intervalo = Duration(hours: 6);
  static DateTime? _ultima;
  static bool _aberto = false;

  static Future<void> verificar(BuildContext context) async {
    final agora = DateTime.now();
    if (_aberto) return;
    if (_ultima != null && agora.difference(_ultima!) < _intervalo) return;
    _ultima = agora;

    try {
      final info = await PackageInfo.fromPlatform();
      final buildInstalado = int.tryParse(info.buildNumber) ?? 0;

      final doc = await AppFirestore.instance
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

      if (!context.mounted || _aberto) return;
      _aberto = true;
      try {
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => DialogoAtualizacao(
            url: url,
            versao: versaoAtual,
            mensagem: mensagem,
            obrigatoria: obrigatoria,
          ),
        );
      } finally {
        _aberto = false;
      }
    } catch (_) {
      // Sem conexão, sem permissão ou documento inválido: ignora.
    }
  }
}

enum _Etapa { pergunta, baixando, instalando, erro }

class DialogoAtualizacao extends StatefulWidget {
  final String url;
  final int versao;
  final String mensagem;
  final bool obrigatoria;

  const DialogoAtualizacao({
    super.key,
    required this.url,
    required this.versao,
    required this.mensagem,
    required this.obrigatoria,
  });

  @override
  State<DialogoAtualizacao> createState() => _DialogoAtualizacaoState();
}

class _DialogoAtualizacaoState extends State<DialogoAtualizacao> {
  _Etapa _etapa = _Etapa.pergunta;
  int _progresso = 0;
  String _erro = '';
  StreamSubscription<OtaEvent>? _sub;

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _atualizar() {
    setState(() {
      _etapa = _Etapa.baixando;
      _progresso = 0;
    });
    try {
      _sub = OtaUpdate()
          .execute(widget.url, destinationFilename: 'eva-${widget.versao}.apk')
          .listen(_evento, onError: (_) => _falhou(_textoErroGenerico));
    } catch (_) {
      _falhou(_textoErroGenerico);
    }
  }

  static const _textoErroGenerico =
      'Não foi possível baixar a atualização. Confira a internet e tente de '
      'novo, ou baixe pelo navegador.';

  void _evento(OtaEvent e) {
    if (!mounted) return;
    switch (e.status) {
      case OtaStatus.DOWNLOADING:
        setState(() => _progresso = int.tryParse(e.value ?? '') ?? _progresso);
      case OtaStatus.INSTALLING:
      case OtaStatus.INSTALLATION_DONE:
        setState(() => _etapa = _Etapa.instalando);
      case OtaStatus.ALREADY_RUNNING_ERROR:
        break;
      case OtaStatus.PERMISSION_NOT_GRANTED_ERROR:
        _falhou(
          'O Android não deu a permissão necessária para baixar a '
          'atualização. Toque em "Tentar de novo" e permita quando ele '
          'perguntar.',
        );
      default:
        _falhou(_textoErroGenerico);
    }
  }

  void _falhou(String msg) {
    if (!mounted) return;
    setState(() {
      _etapa = _Etapa.erro;
      _erro = msg;
    });
  }

  Future<void> _navegador() async {
    await launchUrl(
      Uri.parse(widget.url),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    final podeFechar =
        !widget.obrigatoria &&
        (_etapa == _Etapa.pergunta ||
            _etapa == _Etapa.erro ||
            _etapa == _Etapa.instalando);

    return PopScope(
      canPop: podeFechar,
      child: AlertDialog(
        title: Text(
          _etapa == _Etapa.instalando
              ? 'Quase pronto'
              : 'Nova versão disponível',
        ),
        content: AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          child: _conteudo(context),
        ),
        actions: _acoes(podeFechar),
      ),
    );
  }

  Widget _conteudo(BuildContext context) {
    switch (_etapa) {
      case _Etapa.pergunta:
        return Text(
          [
            if (widget.mensagem.isNotEmpty) widget.mensagem,
            widget.obrigatoria
                ? 'Esta versão do app não é mais suportada. '
                      'Atualize para continuar usando.'
                : 'A atualização leva menos de um minuto. '
                      'Seus dados e login são mantidos.',
          ].join('\n\n'),
        );
      case _Etapa.baixando:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Baixando a atualização… $_progresso%'),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                minHeight: 8,
                value: _progresso <= 0 ? null : _progresso / 100,
              ),
            ),
          ],
        );
      case _Etapa.instalando:
        return const Text(
          'Na tela do Android, toque em "Atualizar" (ou "Instalar"). '
          'O app fecha e abre já na versão nova.\n\n'
          'Na primeira vez, o Android pode pedir para permitir que o Eva '
          'instale apps: toque em "Configurações", ative "Permitir desta '
          'fonte" e volte.',
        );
      case _Etapa.erro:
        return Text(_erro);
    }
  }

  List<Widget> _acoes(bool podeFechar) {
    final fechar = TextButton(
      onPressed: () => Navigator.of(context).pop(),
      child: Text(_etapa == _Etapa.pergunta ? 'Depois' : 'Fechar'),
    );
    switch (_etapa) {
      case _Etapa.pergunta:
        return [
          if (podeFechar) fechar,
          FilledButton(
            onPressed: _atualizar,
            child: const Text('Atualizar agora'),
          ),
        ];
      case _Etapa.baixando:
        return const [];
      case _Etapa.instalando:
        return [
          if (podeFechar) fechar,
          TextButton(
            onPressed: _atualizar,
            child: const Text('Abrir instalador de novo'),
          ),
        ];
      case _Etapa.erro:
        return [
          if (podeFechar) fechar,
          TextButton(
            onPressed: _navegador,
            child: const Text('Pelo navegador'),
          ),
          FilledButton(
            onPressed: _atualizar,
            child: const Text('Tentar de novo'),
          ),
        ];
    }
  }
}
