import 'package:flutter/material.dart';

/// Dark space theme on the ink neutral ramp: blue-black surfaces that
/// stay quiet around real NASA imagery, three text roles, and one sky
/// accent used only for selection, focus and progress. The primary
/// button is off-white with dark text, so no saturated brand colour
/// competes with the picture of the day.
class AppTheme {
  AppTheme._();

  // Ink ramp (dark), tinted toward the night sky.
  static const Color deepest = Color(0xFF07080D);
  static const Color background = Color(0xFF0B0D14);
  static const Color surface = Color(0xFF11141C);
  static const Color surfaceRaised = Color(0xFF1A1E28);
  static const Color primaryText = Color(0xFFEEF0F5);
  static const Color secondaryText = Color(0xFFA3A9B8);
  static const Color mutedText = Color(0xFF7A8296);

  /// Hairline: primary text at 8% opacity.
  static const Color hairline = Color(0x14EEF0F5);

  /// Stronger hairline for outlined controls: primary text at 20%.
  static const Color hairlineStrong = Color(0x33EEF0F5);

  /// The one accent: a clear sky blue, used rarely.
  static const Color accent = Color(0xFF8AB6E8);

  // Semantic colours, toned to sit inside the ramp.
  static const Color positive = Color(0xFF4CC38A);
  static const Color negative = Color(0xFFE5484D);
  static const Color warning = Color(0xFFD9A441);

  /// Signature meta style: dates, distances and counts read like an
  /// observatory log entry, in mono with tabular figures.
  static const TextStyle monoMeta = TextStyle(
    fontFamily: 'monospace',
    fontSize: 12,
    height: 1.4,
    color: mutedText,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Tabular figures for numeric values in the interface face.
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static ThemeData get dark {
    const colorScheme = ColorScheme.dark(
      primary: accent,
      onPrimary: background,
      secondary: accent,
      onSecondary: background,
      error: negative,
      surface: surface,
      onSurface: primaryText,
    );
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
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
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w500,
          color: primaryText,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: hairline),
        ),
      ),
      textTheme: const TextTheme(
        titleLarge: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w500,
          color: primaryText,
          height: 1.25,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: primaryText,
          height: 1.35,
        ),
        bodyLarge: TextStyle(fontSize: 16, color: primaryText, height: 1.55),
        bodyMedium: TextStyle(fontSize: 15, color: secondaryText, height: 1.5),
        bodySmall: TextStyle(fontSize: 13, color: mutedText, height: 1.4),
        labelSmall: monoMeta,
      ),
      iconTheme: const IconThemeData(color: secondaryText, size: 20),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryText,
          foregroundColor: background,
          elevation: 0,
          minimumSize: const Size(0, 48),
          shape: controlShape,
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryText,
          minimumSize: const Size(0, 48),
          side: const BorderSide(color: hairlineStrong),
          shape: controlShape,
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: accent),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceRaised,
        labelStyle: const TextStyle(color: secondaryText),
        hintStyle: const TextStyle(color: mutedText),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: accent),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: surface,
          foregroundColor: secondaryText,
          selectedBackgroundColor: surfaceRaised,
          selectedForegroundColor: primaryText,
          side: const BorderSide(color: hairline),
          shape: controlShape,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),
      chipTheme: const ChipThemeData(
        backgroundColor: surfaceRaised,
        labelStyle: TextStyle(fontSize: 13, color: secondaryText),
        side: BorderSide(color: hairline),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: accent,
        linearTrackColor: surfaceRaised,
        circularTrackColor: surfaceRaised,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceRaised,
        contentTextStyle: const TextStyle(fontSize: 14, color: primaryText),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: hairline),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: deepest,
        selectedItemColor: accent,
        unselectedItemColor: mutedText,
        selectedLabelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        unselectedLabelStyle: TextStyle(fontSize: 12),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      dividerColor: hairline,
    );
  }
}
