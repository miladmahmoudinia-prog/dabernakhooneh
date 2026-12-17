import 'package:flutter/material.dart';

class AppTheme {
  static const Color bgDark = Color(0xFF06131D);
  static const Color surfaceDark = Color(0xFF102834);
  static const Color cardSurface = Color(0xFF193844);
  static const Color turquoise = Color(0xFF63E0C6);
  static const Color gold = Color(0xFFF6BD57);
  static const Color goldLight = Color(0xFFFFDC8A);
  static const Color coral = Color(0xFFE76F51);
  static const Color emerald = Color(0xFF2A9D8F);
  static const Color textPrimary = Color(0xFFF8F9FA);
  static const Color textSecondary = Color(0xFFB1C6CB);

  static ThemeData get darkTheme {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: bgDark,
      colorScheme: const ColorScheme.dark(
        primary: turquoise,
        secondary: gold,
        surface: surfaceDark,
        error: coral,
      ),
      textTheme: base.textTheme.apply(
        fontFamily: 'Vazirmatn',
        bodyColor: textPrimary,
        displayColor: textPrimary,
      ),
      navigationBarTheme: NavigationBarThemeData(
          labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: states.contains(WidgetState.selected)
                  ? goldLight
                  : textSecondary)),
          iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? goldLight
                  : textSecondary))),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: textPrimary,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: gold,
          foregroundColor: bgDark,
          textStyle: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
    );
  }
}
