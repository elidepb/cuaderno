import 'package:flutter/material.dart';

import 'cuaderno_colors.dart';

abstract final class AppTheme {
  static const radius = 12.0;

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: CuadernoColors.emphasis,
      onPrimary: CuadernoColors.onPrimary,
      secondary: CuadernoColors.title,
      onSecondary: CuadernoColors.onPrimary,
      surface: CuadernoColors.background,
      onSurface: CuadernoColors.title,
      onSurfaceVariant: CuadernoColors.secondary,
      outline: CuadernoColors.divider,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: CuadernoColors.background,
      canvasColor: CuadernoColors.background,
      dividerColor: CuadernoColors.divider,
      appBarTheme: const AppBarTheme(
        backgroundColor: CuadernoColors.background,
        foregroundColor: CuadernoColors.title,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: CuadernoColors.title,
          fontSize: 22,
          fontWeight: FontWeight.w600,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: CuadernoColors.emphasis,
        foregroundColor: CuadernoColors.onPrimary,
      ),
      iconTheme: const IconThemeData(color: CuadernoColors.title),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          color: CuadernoColors.title,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: TextStyle(
          color: CuadernoColors.title,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(color: CuadernoColors.title, height: 1.4),
        bodyMedium: TextStyle(color: CuadernoColors.secondary, height: 1.4),
      ),
      cardTheme: CardThemeData(
        color: CuadernoColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}
