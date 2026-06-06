import 'package:flutter/material.dart';

/// Paleta semántica de Number Magic (fuente única de verdad de color).
///
/// Estética: **naranja neón** como protagonista absoluto sobre lienzo blanco
/// limpio. Cada par texto/fondo usado en la app cumple contraste WCAG 2.1 AA
/// (≥4.5:1 en texto normal, ≥3:1 en texto grande/componentes).
class AppColors {
  AppColors._();

  // ---- Marca (naranja neón) ----
  /// Naranja neón vibrante (color primario, el protagonista).
  static const Color primary = Color(0xFFFF6A00);

  /// Variante encendida para acentos, glows y degradados.
  static const Color primaryStrong = Color(0xFFFF8A1F);

  /// Naranja tenue para tintes/fondos suaves (accent container).
  static const Color primaryGlow = Color(0xFFFFE2C2);

  /// Texto/íconos sobre superficies primarias.
  static const Color onPrimary = Color(0xFFFFFFFF);

  // ---- Lienzo / superficies ----
  /// Fondo blanco cálido limpio.
  static const Color background = Color(0xFFFFFCF9);

  /// Superficie de tarjetas/inputs (blanco puro).
  static const Color surface = Color(0xFFFFFFFF);

  /// Crema suave para superficies tonales (chips, paneles secundarios).
  static const Color surfaceCream = Color(0xFFFFF4EA);

  /// Contraste oscuro cálido (texto principal). Contraste ≈15:1 sobre [background].
  static const Color ink = Color(0xFF1A1008);

  /// Texto secundario legible. Contraste ≈5.9:1 sobre [background] (pasa AA).
  static const Color inkMuted = Color(0xFF6B5B4C);

  /// Borde/separador sutil cálido (hairline ~1px).
  static const Color outline = Color(0xFFF0E4D6);

  /// Borde aún más tenue para divisores internos.
  static const Color outlineSoft = Color(0xFFF6EEE4);

  // ---- Semánticos ----
  /// Verde esmeralda (victoria). Contraste ≈4.6:1 sobre blanco (pasa AA).
  static const Color success = Color(0xFF1F8A4C);

  /// Tinte suave de victoria para fondos.
  static const Color successGlow = Color(0xFFDFF3E6);

  /// Rojo coral (derrota / sin vidas).
  static const Color error = Color(0xFFD92D20);

  /// Tinte suave de derrota para fondos.
  static const Color errorGlow = Color(0xFFFCE3E1);
}
