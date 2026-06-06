import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/game_state.dart';

/// Panel protagonista: un disco naranja con glow que muestra "?" mientras la
/// partida sigue en curso y revela el número secreto (teñido de victoria o
/// derrota) cuando termina.
///
/// El contenido cambia con una transición de escala+fade para que la revelación
/// se sienta como un desenlace, no como un parpadeo.
class NumberDisplay extends StatelessWidget {
  final GameState state;

  const NumberDisplay({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final Color accent = state.hasWon
        ? AppColors.success
        : state.hasLost
            ? AppColors.error
            : AppColors.primary;

    final String value = state.isOver ? '${state.secretNumber}' : '?';

    return Container(
      width: 168,
      height: 168,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            accent.withValues(alpha: 0.16),
            accent.withValues(alpha: 0.04),
          ],
        ),
        border: Border.all(color: accent.withValues(alpha: 0.35), width: 2),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.22),
            blurRadius: 36,
            spreadRadius: 2,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOut,
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: Tween<double>(begin: 0.7, end: 1).animate(animation),
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: Text(
          value,
          key: ValueKey('$value-${state.status}'),
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 76,
            fontWeight: FontWeight.w800,
            color: accent,
            letterSpacing: -2,
          ),
        ),
      ),
    );
  }
}
