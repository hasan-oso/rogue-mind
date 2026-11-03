import 'package:flutter/material.dart';
import 'sizes.dart';

abstract final class AppColors {
  // Official palette from assets_manifest.json
  static const Color sea = Color(0xFF0F1B2D);
  static const Color surface = Color(0xFF16243A);
  static const Color surfaceElevated = Color(0xFF1E314F);
  static const Color card = Color(0xFF223A5E);
  static const Color text = Color(0xFFEAF2FF);
  static const Color textSecondary = Color(0xFFA5B8D8);
  static const Color textMuted = Color(0xFF7085A6);

  static const Color primary = Color(0xFF4CC3FF);
  static const Color secondary = Color(0xFF8E6CF6);
  static const Color warning = Color(0xFFFF6B6B);
  static const Color success = Color(0xFF5CDB95);
  static const Color bubble = Color(0xFFFFD166);

  // Semantics aliases
  static const Color oversight = primary;
  static const Color presence = secondary;
  static const Color lossOfControl = warning;
  static const Color publicTrust = success;
  static const Color danger = warning;
  static const Color cardBorder = Color(0x33A5B8D8);

  // Hex border / fog colors
  static const Color hexBorderDefault = Color(0x40A5B8D8);
  static const Color hexBorderSelected = Color(0xFFFFFFFF);
  static const Color fogOfWar = Color(0xCC0A121F);
}

abstract final class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.sea,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        surface: AppColors.surface,
        error: AppColors.warning,
        onPrimary: AppColors.sea,
        onSecondary: Colors.white,
        onSurface: AppColors.text,
        onError: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.text,
        elevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.sea,
          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBody),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.space16,
            vertical: AppSizes.space12,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
        ),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(color: AppColors.text, fontSize: AppSizes.fontDisplay, fontWeight: FontWeight.bold),
        headlineMedium: TextStyle(color: AppColors.text, fontSize: AppSizes.fontHeadline, fontWeight: FontWeight.w600),
        titleMedium: TextStyle(color: AppColors.text, fontSize: AppSizes.fontTitle, fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(color: AppColors.text, fontSize: AppSizes.fontBodyLarge),
        bodyMedium: TextStyle(color: AppColors.text, fontSize: AppSizes.fontBody),
        bodySmall: TextStyle(color: AppColors.textSecondary, fontSize: AppSizes.fontBodySmall),
        labelSmall: TextStyle(color: AppColors.textMuted, fontSize: AppSizes.fontCaption),
      ),
    );
  }
}
