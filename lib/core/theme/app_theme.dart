import 'package:flutter/material.dart';

/// Botanika Design System — "Clash Royale / Brawl Stars" aesthetic
/// Smooth, cartoonish, colorful with soft pastel gradients.
class AppTheme {
  AppTheme._();

  // ── Brand Colors ──────────────────────────────────────────
  static const Color primary = Color(0xFF4CAF50);       // Lush Green
  static const Color primaryDark = Color(0xFF2E7D32);
  static const Color accent = Color(0xFFFFD54F);         // Sunny Yellow
  static const Color background = Color(0xFFF5FFF5);     // Soft mint
  static const Color surface = Color(0xFFFFFFFF);
  static const Color error = Color(0xFFE57373);
  static const Color textPrimary = Color(0xFF1B1B1F);
  static const Color textSecondary = Color(0xFF6B6B7B);
  static const Color bubbleBackground = Color(0xFFFFFFFF);

  // ── Pastel Gradient (Main Screen Background) ──────────────
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFE8F5E9), Color(0xFFFFF8E1)],
  );

  // ── Theme Data ────────────────────────────────────────────
  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primary,
          brightness: Brightness.light,
          surface: surface,
          error: error,
        ),
        scaffoldBackgroundColor: Colors.transparent,
        fontFamily: 'Nunito', // Rounded, playful — add font asset later
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
}
