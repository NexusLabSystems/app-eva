import 'package:flutter/material.dart';

/// Transição entre telas: a nova tela desliza da direita e aparece
/// suavemente; a anterior recua um pouco para a esquerda.
class EvaTransicao extends PageTransitionsBuilder {
  const EvaTransicao();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 420);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 320);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final entra = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutQuart,
      reverseCurve: Curves.easeInCubic,
    );
    final recua = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutQuart,
      reverseCurve: Curves.easeInCubic,
    );
    return SlideTransition(
      position: Tween(
        begin: Offset.zero,
        end: const Offset(-.08, 0),
      ).animate(recua),
      child: SlideTransition(
        position: Tween(
          begin: const Offset(.22, 0),
          end: Offset.zero,
        ).animate(entra),
        child: FadeTransition(
          opacity: Tween(begin: 0.0, end: 1.0).animate(
            CurvedAnimation(
              parent: animation,
              curve: const Interval(0, .7, curve: Curves.easeOut),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
