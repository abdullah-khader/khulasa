import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_typography.dart';
import 'app_spacing.dart';
import 'app_radius.dart';

class AppTheme {
  // Light theme
  static final ThemeData light = _buildTheme(Brightness.light);

  // Dark theme
  static final ThemeData dark = _buildTheme(Brightness.dark);

  // Build the application theme
  static ThemeData _buildTheme(Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;

    final ColorScheme colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.accent,
          brightness: brightness,
        ).copyWith(
          primary: isDark ? AppColors.darkButton : AppColors.lightButton,

          onPrimary: isDark
              ? AppColors.darkButtonText
              : AppColors.lightButtonText,

          secondary: AppColors.accent,
          onSecondary: AppColors.lightText,

          surface: isDark ? AppColors.darkSurface : AppColors.lightSurface,

          onSurface: isDark ? AppColors.darkText : AppColors.lightText,

          onSurfaceVariant: isDark
              ? AppColors.darkSecondaryText
              : AppColors.lightSecondaryText,

          outline: isDark ? AppColors.darkBorder : AppColors.lightBorder,

          error: isDark ? AppColors.darkError : AppColors.lightError,

          onError: isDark ? AppColors.lightText : AppColors.lightField,
        );

    return ThemeData(
      useMaterial3: true,

      // Color scheme
      colorScheme: colorScheme,

      // Typography
      fontFamily: AppTypography.bodyFont,
      textTheme: AppTypography.textTheme,

      // Scaffold background
      scaffoldBackgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,

      // Primary buttons
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
        ),
      ),

      // Secondary buttons
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          foregroundColor: colorScheme.onSurface,
          side: BorderSide(color: colorScheme.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
        ),
      ),

      // Input fields
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,

        fillColor: isDark ? AppColors.darkField : AppColors.lightField,

        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: BorderSide(color: colorScheme.outline),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: const BorderSide(color: AppColors.accent, width: 2),
        ),
      ),

      // Cards
      cardTheme: CardThemeData(
        color: colorScheme.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: colorScheme.outline),
        ),
      ),

      // Loading indicators
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.accent,
        linearTrackColor: colorScheme.outline,
        circularTrackColor: colorScheme.outline,
        strokeWidth: 3,
        linearMinHeight: 4,
      ),
    );
  }
}
