import 'package:flutter/material.dart';

class AppTypography {
  // Font families
  static const String headingFont = 'NotoKufiArabic';
  static const String bodyFont = 'IBMPlexSansArabic';
  static const String monoFont = 'IBMPlexMono';

  // Text styles
  static const TextTheme textTheme = TextTheme(
    displayLarge: TextStyle(
      fontFamily: headingFont,
      fontSize: 32,
      fontWeight: FontWeight.w800,
    ),

    headlineLarge: TextStyle(
      fontFamily: headingFont,
      fontSize: 27,
      fontWeight: FontWeight.w800,
    ),

    headlineMedium: TextStyle(
      fontFamily: headingFont,
      fontSize: 21,
      fontWeight: FontWeight.w800,
    ),

    titleMedium: TextStyle(
      fontFamily: bodyFont,
      fontSize: 15.5,
      fontWeight: FontWeight.w600,
    ),

    bodyMedium: TextStyle(
      fontFamily: bodyFont,
      fontSize: 14.5,
      fontWeight: FontWeight.w400,
    ),

    labelLarge: TextStyle(
      fontFamily: bodyFont,
      fontSize: 13.5,
      fontWeight: FontWeight.w600,
    ),

    labelMedium: TextStyle(
      fontFamily: bodyFont,
      fontSize: 13.5,
      fontWeight: FontWeight.w600,
    ),
  );

  // Course codes and file information
  static const TextStyle mono = TextStyle(
    fontFamily: monoFont,
    fontSize: 12,
    fontWeight: FontWeight.w500,
  );
}
