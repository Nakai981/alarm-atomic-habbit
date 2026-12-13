import 'package:flutter/material.dart';

class AppTheme {
  // Warm Sand-Champagne & Atomic Orange-Gold Palette
  static const Color gold = Color(0xFFFFCF48);
  static const Color amber = Color(0xFFF59E0B);
  static const Color primary = Color(0xFFEA580C);
  static const Color ink = Color(0xFF1E1C1A);
  static const Color espresso = Color(0xFF23201D);
  static const Color secondary = Color(0xFF1E1C1A);
  static const Color muted = Color(0xFF6F685D);

  // Richer warm sand-almond canvas so porcelain cards pop effortlessly
  static const Color backgroundTop = Color(0xFFEFE7D6);
  static const Color background = Color(0xFFE9DFCB);
  static const Color backgroundBottom = Color(0xFFE2D5BC);

  static const Color surface = Color(0xFFFFFDF9);
  static const Color sheetSurface = Color(0xFFF5EFE2);
  static const Color sand = Color(0xFFEAE2D3);
  static const Color border = Color(0xFFDCD2BF);

  static const Color good = Color(0xFF15803D);
  static const Color goodSoft = Color(0xFFE9F7EF);
  static const Color bad = Color(0xFFD93829);
  static const Color badSoft = Color(0xFFFDEEEB);
  static const Color neutral = Color(0xFF5C564E);
  static const Color warning = Color(0xFFD97706);

  static List<BoxShadow> get softShadow => const [
    BoxShadow(
      color: Color(0x14382E1E),
      blurRadius: 20,
      offset: Offset(0, 8),
    ),
  ];

  static OutlinedBorder squircle({
    double radius = 38,
    BorderSide side = BorderSide.none,
  }) {
    return ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: side,
    );
  }

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: primary,
      onPrimary: Colors.white,
      secondary: ink,
      onSecondary: Colors.white,
      surface: surface,
      onSurface: ink,
      outline: border,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'BeVietnamPro',
      scaffoldBackgroundColor: background,
      colorScheme: scheme,
      iconTheme: const IconThemeData(color: ink, size: 20),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: ink),
        titleTextStyle: TextStyle(
          fontFamily: 'BeVietnamPro',
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: ink,
          letterSpacing: -0.5,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: squircle(radius: 40),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 14,
        ),
        labelStyle: const TextStyle(color: muted, fontSize: 13.5),
        prefixIconColor: ink,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primary, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 2,
          shadowColor: const Color(0x40EA580C),
          minimumSize: const Size(0, 48),
          shape: squircle(radius: 28),
          textStyle: const TextStyle(
            fontFamily: 'BeVietnamPro',
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: surface,
          foregroundColor: ink,
          minimumSize: const Size(0, 46),
          side: const BorderSide(color: border, width: 1.2),
          shape: squircle(radius: 26),
          textStyle: const TextStyle(
            fontFamily: 'BeVietnamPro',
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: sheetSurface,
        surfaceTintColor: Colors.transparent,
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(56)),
        ),
      ),
    );
  }
}
