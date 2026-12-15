import 'package:flutter/material.dart';

import 'app_colors.dart';


class AppTheme {
  // Light theme  
  static final ThemeData light = _buildTheme(Brightness.light);

  // Dark theme  
  static final ThemeData dark = _buildTheme(Brightness.dark);

  // Build the application theme
  static ThemeData _buildTheme(Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;

    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      brightness: brightness,
    ).copyWith(
      primary: isDark
          ? AppColors.darkButton
          : AppColors.lightButton,

      onPrimary: isDark
          ? AppColors.darkButtonText
          : AppColors.lightButtonText,

      secondary: AppColors.accent,
      onSecondary: AppColors.lightText,

      surface: isDark
          ? AppColors.darkSurface
          : AppColors.lightSurface,

      onSurface: isDark
          ? AppColors.darkText
          : AppColors.lightText,

      onSurfaceVariant: isDark
          ? AppColors.darkSecondaryText
          : AppColors.lightSecondaryText,

      outline: isDark
          ? AppColors.darkBorder
          : AppColors.lightBorder,

      error: isDark
          ? AppColors.darkError
          : AppColors.lightError,

      onError: isDark
          ? AppColors.lightText
          : AppColors.lightField,
    );

    return ThemeData(
      scaffoldBackgroundColor: isDark
    ? AppColors.darkBackground
    : AppColors.lightBackground,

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
