import 'package:flutter/material.dart';

class AppTheme {
  static const Color primaryColor = Color(0xFF54408C);

  static ThemeData get light {
    const surface = Color(0xFFFFFFFF);
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: primaryColor,
          brightness: Brightness.light,
        ).copyWith(
          primary: primaryColor,
          onPrimary: Colors.white,
          surface: surface,
          onSurface: const Color(0xFF121212),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surface,
      dividerColor: const Color(0xFFE8E8E8),
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        foregroundColor: Color(0xFF121212),
        surfaceTintColor: Colors.transparent,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: primaryColor,
        unselectedItemColor: Color(0xFFA6A6A6),
      ),
    );
  }

  static ThemeData get dark {
    const surface = Color(0xFF121212);
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: primaryColor,
          brightness: Brightness.dark,
        ).copyWith(
          primary: primaryColor,
          onPrimary: Colors.white,
          surface: surface,
          onSurface: const Color(0xFFF5F3FA),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surface,
      dividerColor: const Color(0xFF393641),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF1D1B22),
        foregroundColor: Color(0xFFF5F3FA),
        surfaceTintColor: Colors.transparent,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Color(0xFF1D1B22),
        selectedItemColor: primaryColor,
        unselectedItemColor: Color(0xFFB8B5BF),
      ),
    );
  }
}
