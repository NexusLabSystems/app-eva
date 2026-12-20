import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Faixas onduladas em tons de roxo e lilás, usadas na abertura do app e
/// no topo do login. As faixas sobem a partir da borda de baixo da área.
class EvaOndas extends CustomPainter {
  /// 0 = faixas escondidas abaixo da área; 1 = faixas no lugar.
  final double subida;

  /// Deslocamento horizontal das ondas (0..1), para dar movimento.
  final double fase;

  /// Altura ocupada pelas faixas, em fração da altura da área.
  final double altura;

  /// Opacidade geral das faixas.
  final double opacidade;

  const EvaOndas({
    this.subida = 1,
    this.fase = 0,
    this.altura = .42,
    this.opacidade = 1,
  });

  static const cores = [
    Color(0xFF4E2D74),
    Color(0xFF6B3FA0),
    Color(0xFF8E5BCB),
    Color(0xFFC084FC),
    Color(0xFFE6B3F2),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (subida <= 0 || opacidade <= 0) return;
    final w = size.width, h = size.height;
    final faixa = h * altura;
    for (var i = 0; i < cores.length; i++) {
      // Cada faixa entra um pouco depois da anterior.
      final atraso = i * .09;
      final p = ((subida - atraso) / (1 - atraso)).clamp(0.0, 1.0);
      if (p <= 0) continue;
      final ease = Curves.easeOutCubic.transform(p);
      // Faixas de trás ficam mais altas; as da frente, mais baixas.
      final topo = h - faixa * (1 - i / cores.length) * ease;
      final amp = faixa * .16;
      final desl = (fase + i * .17) * 2 * math.pi;
      final y0 = topo + amp * math.sin(desl);
      final y1 = topo - amp * 1.4 + amp * math.cos(desl * .8);
      final y2 = topo + amp * .9 + amp * math.sin(desl + 1.3);
      final y3 = topo - amp * .6 * math.cos(desl + .4);
      final path = Path()
        ..moveTo(0, y0)
        ..cubicTo(w * .3, y1, w * .62, y2, w, y3)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = cores[i].withValues(alpha: opacidade),
      );
    }
  }

  @override
  bool shouldRepaint(EvaOndas old) =>
      old.subida != subida ||
      old.fase != fase ||
      old.altura != altura ||
      old.opacidade != opacidade;
}
