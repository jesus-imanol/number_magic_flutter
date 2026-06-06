import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/game_state.dart';
import '../../domain/entities/guess_attempt.dart';

/// Banner de retroalimentación inmediata: traduce el estado de la partida en un
/// mensaje claro con color + ícono + texto (nunca solo color, por accesibilidad).
///
/// Cubre los cinco casos: arranque, "muy por encima", "muy por debajo",
/// victoria y derrota. Transiciona con un fade+scale corto al cambiar de estado.
class FeedbackBanner extends StatelessWidget {
  final GameState state;

  const FeedbackBanner({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final visual = _FeedbackVisual.of(state);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1).animate(animation),
          child: child,
        ),
      ),
      child: Container(
        // La clave hace que el switcher anime cada cambio de mensaje.
        key: ValueKey(visual.signature),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: visual.background,
          borderRadius: BorderRadius.circular(AppTheme.radiusField),
          border: Border.all(color: visual.foreground.withValues(alpha: 0.22)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: visual.foreground.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(visual.icon, color: visual.foreground, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    visual.title,
                    style: TextStyle(
                      color: visual.foreground,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    visual.subtitle,
                    style: const TextStyle(
                      color: AppColors.inkMuted,
                      fontSize: 13.5,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Resuelve el aspecto del banner (color, ícono y textos) a partir del estado.
class _FeedbackVisual {
  final String signature;
  final Color background;
  final Color foreground;
  final IconData icon;
  final String title;
  final String subtitle;

  const _FeedbackVisual({
    required this.signature,
    required this.background,
    required this.foreground,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  factory _FeedbackVisual.of(GameState s) {
    if (s.hasWon) {
      return _FeedbackVisual(
        signature: 'won',
        background: AppColors.successGlow,
        foreground: AppColors.success,
        icon: Icons.celebration_rounded,
        title: '¡Adivinaste! 🎉',
        subtitle: 'El número secreto era ${s.secretNumber}.',
      );
    }
    if (s.hasLost) {
      return _FeedbackVisual(
        signature: 'lost',
        background: AppColors.errorGlow,
        foreground: AppColors.error,
        icon: Icons.heart_broken_rounded,
        title: 'Te quedaste sin vidas 💔',
        subtitle: 'El número secreto era ${s.secretNumber}. ¡Inténtalo otra vez!',
      );
    }

    switch (s.lastHint) {
      case GuessHint.tooHigh:
        return _FeedbackVisual(
          signature: 'high',
          background: AppColors.surfaceCream,
          foreground: AppColors.primary,
          icon: Icons.south_rounded,
          title: 'Muy por encima',
          subtitle: 'Tu número (${s.lastGuess}) es mayor al secreto. Prueba uno más bajo.',
        );
      case GuessHint.tooLow:
        return _FeedbackVisual(
          signature: 'low',
          background: AppColors.surfaceCream,
          foreground: AppColors.primary,
          icon: Icons.north_rounded,
          title: 'Muy por debajo',
          subtitle: 'Tu número (${s.lastGuess}) es menor al secreto. Prueba uno más alto.',
        );
      case GuessHint.none:
      case GuessHint.correct:
        return _FeedbackVisual(
          signature: 'start',
          background: AppColors.surfaceCream,
          foreground: AppColors.primaryStrong,
          icon: Icons.lightbulb_outline_rounded,
          title: 'Estoy pensando un número…',
          subtitle: 'Está entre ${s.minNumber} y ${s.maxNumber}. ¡Haz tu primer intento!',
        );
    }
  }
}
