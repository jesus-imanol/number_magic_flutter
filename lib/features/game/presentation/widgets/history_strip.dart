import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/guess_attempt.dart';

/// Tira con el historial de intentos: un chip por número probado, con un ícono
/// que recuerda la pista (↓ se pasó, ↑ se quedó corto, ✓ acertó).
///
/// El más reciente aparece primero. Si aún no hay intentos, no ocupa espacio.
class HistoryStrip extends StatelessWidget {
  final List<GuessAttempt> attempts;

  const HistoryStrip({super.key, required this.attempts});

  @override
  Widget build(BuildContext context) {
    if (attempts.isEmpty) return const SizedBox.shrink();

    // Copia invertida: el intento más reciente queda a la izquierda.
    final ordered = attempts.reversed.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tus intentos',
          style: TextStyle(
            color: AppColors.inkMuted,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final a in ordered) _AttemptChip(attempt: a)],
        ),
      ],
    );
  }
}

class _AttemptChip extends StatelessWidget {
  final GuessAttempt attempt;

  const _AttemptChip({required this.attempt});

  @override
  Widget build(BuildContext context) {
    final correct = attempt.hint == GuessHint.correct;
    final color = correct ? AppColors.success : AppColors.primary;
    final icon = switch (attempt.hint) {
      GuessHint.tooHigh => Icons.south_rounded,
      GuessHint.tooLow => Icons.north_rounded,
      GuessHint.correct => Icons.check_rounded,
      GuessHint.none => Icons.remove_rounded,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            '${attempt.value}',
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
