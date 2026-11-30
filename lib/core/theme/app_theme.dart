import 'package:flutter/material.dart';

/// Dark space theme: deep-black surfaces, NASA blue as the primary
/// colour and NASA red as the accent. Text meets WCAG AA contrast
/// against the dark background (near-white on #05070D).
class AppTheme {
  AppTheme._();

  static const Color background = Color(0xFF05070D);
  static const Color surface = Color(0xFF0D1420);
  static const Color surfaceRaised = Color(0xFF141E2E);
  static const Color nasaBlue = Color(0xFF0B3D91);
  static const Color nasaRed = Color(0xFFFC3D21);
  static const Color primaryText = Color(0xFFF2F5F9);
  static const Color secondaryText = Color(0xFFB7C2D0);
  static const Color mutedText = Color(0xFF8A97A8);

  static ThemeData get dark {
    const colorScheme = ColorScheme.dark(
      primary: nasaBlue,
      secondary: nasaRed,
      surface: surface,
      onSurface: primaryText,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      colorScheme: colorScheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: primaryText,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: primaryText,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF1E2A3A)),
        ),
      ),
      textTheme: const TextTheme(
        titleLarge: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: primaryText,
          height: 1.25,
        ),
        titleMedium: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: primaryText,
          height: 1.3,
        ),
        bodyLarge: TextStyle(fontSize: 16, color: primaryText, height: 1.55),
        bodyMedium: TextStyle(fontSize: 15, color: secondaryText, height: 1.5),
        bodySmall: TextStyle(fontSize: 13, color: mutedText, height: 1.4),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: nasaBlue,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryText,
          minimumSize: const Size(0, 48),
          side: const BorderSide(color: Color(0xFF33445C)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: Colors.white,
        unselectedItemColor: mutedText,
        selectedLabelStyle: TextStyle(fontSize: 12),
        unselectedLabelStyle: TextStyle(fontSize: 12),
        type: BottomNavigationBarType.fixed,
      ),
      dividerColor: const Color(0xFF1E2A3A),
    );
  }
}
