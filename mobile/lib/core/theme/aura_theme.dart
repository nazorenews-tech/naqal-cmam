import 'package:flutter/material.dart';

class AuraTheme {
  static const Color bgDeep = Color(0xFF05070B);
  static const Color bgSurface = Color(0xFF0E141F);
  static const Color glassFill = Color(0x1FFFFFFF);
  static const Color glassBorder = Color(0x2E7DD3FC);
  static const Color skyAccent = Color(0xFF38BDF8);
  static const Color skyLight = Color(0xFF7DD3FC);
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);

  static ThemeData darkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgDeep,
      colorScheme: const ColorScheme.dark(
        primary: skyAccent,
        secondary: skyLight,
        surface: bgSurface,
        onPrimary: Color(0xFF020617),
        onSurface: textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: textPrimary,
      ),
      cardTheme: CardTheme(
        color: bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: glassBorder, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: skyAccent,
          foregroundColor: const Color(0xFF020617),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
