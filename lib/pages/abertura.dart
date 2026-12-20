import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_theme.dart';
import '../ui/eva_ondas.dart';

/// Abertura animada do app. Fica por cima do conteúdo enquanto ele carrega
/// (login ou perfil) e, quando a primeira tela de verdade está pronta, sobe
/// como uma cortina com a barra ondulada, revelando o app.
class AberturaEva extends StatefulWidget {
  final Widget child;

  const AberturaEva({super.key, required this.child});

  /// Fica true quando a primeira tela de verdade (login, painel etc.) já
  /// foi desenhada. Ver [MarcaPronto].
  static final pronto = ValueNotifier<bool>(false);

  /// Fica true quando a cortina começa a subir (ou se não houver abertura):
  /// a primeira tela usa isso para começar a própria animação de entrada.
  static final revelando = ValueNotifier<bool>(false);

  /// Testes de tela desligam a abertura.
  static bool desligada = false;

  @override
  State<AberturaEva> createState() => _AberturaEvaState();
}

class _AberturaEvaState extends State<AberturaEva>
    with TickerProviderStateMixin {
  late final AnimationController _entrada = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  late final AnimationController _ondas = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  );
  late final AnimationController _saida = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );

  bool _terminou = false;
  bool _forcar = false;
  Timer? _limite;

  @override
  void initState() {
    super.initState();
    if (AberturaEva.desligada) {
      _terminou = true;
      AberturaEva.revelando.value = true;
      return;
    }
    _ondas.repeat();
    _entrada.forward().whenComplete(_tentarSair);
    AberturaEva.pronto.addListener(_tentarSair);
    // Se algo demorar demais (rede ruim), abre assim mesmo.
    _limite = Timer(const Duration(seconds: 8), () {
      _forcar = true;
      _tentarSair();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Quem desligou as animações no sistema não vê a abertura.
    if (!_terminou && MediaQuery.of(context).disableAnimations) {
      _encerrar();
    }
  }

  void _tentarSair() {
    if (!mounted || _terminou || _saida.isAnimating) return;
    if (!_entrada.isCompleted) return;
    if (!AberturaEva.pronto.value && !_forcar) return;
    AberturaEva.revelando.value = true;
    _saida.forward().whenComplete(_encerrar);
  }

  void _encerrar() {
    if (!mounted) return;
    _limite?.cancel();
    _ondas.stop();
    AberturaEva.pronto.removeListener(_tentarSair);
    AberturaEva.revelando.value = true;
    setState(() => _terminou = true);
  }

  @override
  void dispose() {
    _limite?.cancel();
    AberturaEva.pronto.removeListener(_tentarSair);
    _entrada.dispose();
    _ondas.dispose();
    _saida.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        widget.child,
        if (!_terminou)
          Positioned.fill(
            child: AbsorbPointer(
              child: AnimatedBuilder(
                animation: Listenable.merge([_entrada, _ondas, _saida]),
                builder: (context, _) => _cortina(context),
              ),
            ),
          ),
      ],
    );
  }

  double _intervalo(double ini, double fim, [Curve c = Curves.easeOut]) {
    final t = ((_entrada.value - ini) / (fim - ini)).clamp(0.0, 1.0);
    return c.transform(t);
  }

  Widget _cortina(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    final s = Curves.easeInOutCubic.transform(_saida.value);

    final logoEscala = .35 + .65 * _intervalo(0, .42, Curves.easeOutBack);
    final logoGiro = -.6 * (1 - _intervalo(0, .5, Curves.easeOutCubic));
    final logoOpac = _intervalo(0, .22);
    final subOpac = _intervalo(.62, .9);
    final conteudoOpac = (1 - s * 1.8).clamp(0.0, 1.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Transform.translate(
        offset: Offset(0, -h * 1.12 * s),
        child: ClipPath(
          clipper: _BordaOndulada(s),
          child: CustomPaint(
            painter: _Fundo(
              subida: _intervalo(.25, 1),
              fase: _ondas.value,
              borda: s,
            ),
            child: Center(
              child: Opacity(
                opacity: conteudoOpac,
                child: Transform.translate(
                  offset: Offset(0, -h * .06 - 50 * s),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Opacity(
                        opacity: logoOpac,
                        child: Transform.rotate(
                          angle: logoGiro,
                          child: Transform.scale(
                            scale: logoEscala,
                            child: Image.asset(
                              'assets/icon/eva_logo.png',
                              width: 104,
                              filterQuality: FilterQuality.high,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < 3; i++) _letra('Eva'[i], i),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Opacity(
                        opacity: subOpac,
                        child: Transform.translate(
                          offset: Offset(0, 8 * (1 - subOpac)),
                          child: const Text(
                            'PATRULHA MARIA DA PENHA · 3º BPM',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              fontFamily: AppTheme.fontBody,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                              color: EvaColors.onHeaderMuted,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _letra(String l, int i) {
    final ini = .32 + i * .09;
    final p = _intervalo(ini, ini + .3, Curves.easeOutCubic);
    return Opacity(
      opacity: p,
      child: Transform.translate(
        offset: Offset(0, 22 * (1 - p)),
        child: Text(
          l,
          textDirection: TextDirection.ltr,
          style: const TextStyle(
            fontFamily: AppTheme.fontHeading,
            fontSize: 40,
            fontWeight: FontWeight.w800,
            letterSpacing: -.5,
            color: Colors.white,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }
}

/// Fundo roxo com as faixas onduladas na parte de baixo.
class _Fundo extends CustomPainter {
  final double subida, fase, borda;

  _Fundo({required this.subida, required this.fase, required this.borda});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = EvaColors.primary);
    // Na saída as faixas engrossam, formando a barra da cortina.
    EvaOndas(
      subida: subida,
      fase: fase,
      altura: .34 + .1 * borda,
    ).paint(canvas, size);
  }

  @override
  bool shouldRepaint(_Fundo old) =>
      old.subida != subida || old.fase != fase || old.borda != borda;
}

/// Borda de baixo da cortina: reta parada, ondulada quando sobe.
class _BordaOndulada extends CustomClipper<Path> {
  final double s;

  _BordaOndulada(this.s);

  @override
  Path getClip(Size size) {
    final w = size.width, h = size.height;
    if (s <= 0) return Path()..addRect(Offset.zero & size);
    final amp = h * .07 * math.min(1.0, s * 3);
    return Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h - amp * .4)
      ..cubicTo(w * .72, h - amp * 1.6, w * .38, h + amp * .2, 0, h - amp)
      ..close();
  }

  @override
  bool shouldReclip(_BordaOndulada old) => old.s != s;
}

/// Coloque em volta da primeira tela de verdade: avisa a abertura que ela
/// já pode subir.
class MarcaPronto extends StatefulWidget {
  final Widget child;

  const MarcaPronto({super.key, required this.child});

  @override
  State<MarcaPronto> createState() => _MarcaProntoState();
}

class _MarcaProntoState extends State<MarcaPronto> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AberturaEva.pronto.value = true;
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
