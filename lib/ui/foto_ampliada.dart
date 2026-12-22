import 'package:flutter/material.dart';

/// Foto em tela cheia: aproxima com os dedos ou com dois toques e fecha no X
/// ou no voltar do celular.
class FotoAmpliada extends StatefulWidget {
  final String url;
  final String titulo;

  const FotoAmpliada({super.key, required this.url, required this.titulo});

  /// A foto cresce a partir da miniatura, que precisa estar em um [Hero]
  /// com a mesma [url] como tag.
  static Future<void> abrir(
    BuildContext context, {
    required String url,
    required String titulo,
  }) {
    return Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 280),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, _, _) => FotoAmpliada(url: url, titulo: titulo),
        transitionsBuilder: (_, animacao, _, child) =>
            FadeTransition(opacity: animacao, child: child),
      ),
    );
  }

  @override
  State<FotoAmpliada> createState() => _FotoAmpliadaState();
}

class _FotoAmpliadaState extends State<FotoAmpliada> {
  static const _zoom = 2.5;

  final _controle = TransformationController();
  Offset _toque = Offset.zero;

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  void _alternarZoom() {
    if (_controle.value.getMaxScaleOnAxis() > 1.01) {
      _controle.value = Matrix4.identity();
      return;
    }
    // Mantém no lugar o ponto tocado.
    _controle.value = Matrix4.identity()
      ..translateByDouble(
        -_toque.dx * (_zoom - 1),
        -_toque.dy * (_zoom - 1),
        0,
        1,
      )
      ..scaleByDouble(_zoom, _zoom, 1, 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        shape: const RoundedRectangleBorder(),
        leading: const CloseButton(),
        title: Text(
          widget.titulo,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: GestureDetector(
          onDoubleTapDown: (d) => _toque = d.localPosition,
          onDoubleTap: _alternarZoom,
          child: InteractiveViewer(
            transformationController: _controle,
            maxScale: 5,
            child: SizedBox.expand(
              child: Hero(
                tag: widget.url,
                child: Image.network(
                  widget.url,
                  fit: BoxFit.contain,
                  semanticLabel: 'Foto de ${widget.titulo}',
                  loadingBuilder: (_, imagem, progresso) => progresso == null
                      ? imagem
                      : const Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        ),
                  errorBuilder: (_, _, _) => const Center(
                    child: Text(
                      'Não foi possível carregar a foto.\n'
                      'Confira a internet e tente de novo.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
