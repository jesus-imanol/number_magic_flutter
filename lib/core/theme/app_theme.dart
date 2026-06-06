import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Tema Material 3 de Number Magic.
///
/// Tipografía con personalidad: **Space Grotesk** para display/títulos y el
/// número gigante, **Plus Jakarta Sans** para cuerpo y etiquetas. Una sola
/// escala de radios y un único acento de marca (naranja neón).
class AppTheme {
  AppTheme._();

  /// Radio de esquina estándar para tarjetas/superficies.
  static const double radiusCard = 24;

  /// Radio para inputs.
  static const double radiusField = 16;

  /// Radio para botones.
  static const double radiusButton = 18;

  static ThemeData get light {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer: AppColors.surfaceCream,
      onPrimaryContainer: AppColors.ink,
      secondary: AppColors.primaryStrong,
      onSecondary: AppColors.onPrimary,
      secondaryContainer: AppColors.primaryGlow,
      onSecondaryContainer: AppColors.ink,
      tertiary: AppColors.success,
      onTertiary: Colors.white,
      tertiaryContainer: AppColors.successGlow,
      onTertiaryContainer: Color(0xFF0E3D22),
      error: AppColors.error,
      onError: Colors.white,
      errorContainer: AppColors.errorGlow,
      onErrorContainer: Color(0xFF7A1611),
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.inkMuted,
      surfaceContainerHighest: AppColors.surfaceCream,
      outline: AppColors.outline,
      outlineVariant: AppColors.outlineSoft,
      shadow: Color(0x1A1A1008),
      scrim: Color(0x99000000),
      inverseSurface: AppColors.ink,
      onInverseSurface: AppColors.background,
      inversePrimary: AppColors.primaryGlow,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      splashFactory: InkSparkle.splashFactory,
    );

    return base.copyWith(
      textTheme: _textTheme(base.textTheme),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        titleTextStyle: GoogleFonts.spaceGrotesk(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          letterSpacing: -0.2,
        ),
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: const BorderSide(color: AppColors.outline, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceCream,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        labelStyle: const TextStyle(color: AppColors.inkMuted),
        floatingLabelStyle: const TextStyle(
          color: AppColors.primaryStrong,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: const TextStyle(color: AppColors.inkMuted),
        prefixIconColor: AppColors.inkMuted,
        suffixIconColor: AppColors.inkMuted,
        helperStyle: const TextStyle(color: AppColors.inkMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusField),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusField),
          borderSide: const BorderSide(color: AppColors.outline, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusField),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusField),
          borderSide: const BorderSide(color: AppColors.error, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusField),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
        errorStyle: const TextStyle(color: AppColors.error),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          minimumSize: const Size.fromHeight(56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusButton),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryStrong,
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w600,
            fontSize: 14.5,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        backgroundColor: AppColors.ink,
        contentTextStyle: GoogleFonts.plusJakartaSans(color: Colors.white),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.outline,
        thickness: 1,
        space: 1,
      ),
    );
  }

  /// Construye la escala tipográfica: Space Grotesk (display/títulos) sobre
  /// Plus Jakarta Sans (cuerpo).
  static TextTheme _textTheme(TextTheme base) {
    final body = GoogleFonts.plusJakartaSansTextTheme(base);

    TextStyle grotesk(
      TextStyle? style, {
      FontWeight weight = FontWeight.w700,
      double letterSpacing = -0.3,
    }) {
      return GoogleFonts.spaceGrotesk(
        textStyle: style,
        fontWeight: weight,
        color: AppColors.ink,
        letterSpacing: letterSpacing,
      );
    }

    return body
        .copyWith(
          displayLarge: grotesk(body.displayLarge, letterSpacing: -1.5),
          displayMedium: grotesk(body.displayMedium, letterSpacing: -1),
          displaySmall: grotesk(body.displaySmall, letterSpacing: -0.6),
          headlineLarge: grotesk(body.headlineLarge, letterSpacing: -0.6),
          headlineMedium: grotesk(body.headlineMedium, letterSpacing: -0.4),
          headlineSmall: grotesk(body.headlineSmall, letterSpacing: -0.3),
          titleLarge: grotesk(body.titleLarge, weight: FontWeight.w600),
        )
        .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);
  }
}
