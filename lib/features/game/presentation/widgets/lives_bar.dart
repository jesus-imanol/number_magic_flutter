import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Indicador de vidas: una fila de corazones que reacciona al estado.
///
/// Los corazones "vivos" se dibujan rellenos en naranja; los perdidos pasan a
/// un contorno tenue con una transición de escala+fade (feedback de la pérdida).
/// Incluye un contador numérico y semántica para lectores de pantalla, de modo
/// que la información no dependa solo del color.
class LivesBar extends StatelessWidget {
  final int livesRemaining;
  final int maxLives;

  const LivesBar({
    super.key,
    required this.livesRemaining,
    required this.maxLives,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Vidas restantes: $livesRemaining de $maxLives',
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: List.generate(maxLives, (i) {
              final alive = i < livesRemaining;
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: Tween<double>(begin: 0.6, end: 1).animate(animation),
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: Icon(
                  alive ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  // La clave distingue el corazón vivo del perdido para que el
                  // AnimatedSwitcher anime el cambio en cada posición.
                  key: ValueKey(alive),
                  size: 22,
                  color: alive ? AppColors.primary : AppColors.outline,
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Text(
            '$livesRemaining / $maxLives vidas',
            style: const TextStyle(
              color: AppColors.inkMuted,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
