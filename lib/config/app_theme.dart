// lib/config/app_theme.dart

import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  // ── Brand Palette ──────────────────────────────────────────────────────────
  static const Color primary = Color(0xFF00C2FF); // Indigo
  static const Color primaryDark = Color(0xFF00C2FF);
  static const Color accent = Color(0xFF26C6DA); // Cyan
  static const Color success = Color(0xFF66BB6A);
  static const Color warning = Color(0xFFFFA726);
  static const Color error = Color(0xFFEF5350);

  // Light Surface
  static const Color surfaceLight = Color(0xFFF5F6FF);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color textPrimaryLight = Color(0xFF1A1D3F);
  static const Color textSecondaryLight = Color(0xFF6B7280);

  // Dark Surface
  static const Color surfaceDark = Color(0xFF0F1123);
  static const Color cardDark = Color(0xFF1C1F3A);
  static const Color textPrimaryDark = Color(0xFFEEEFF8);
  static const Color textSecondaryDark = Color(0xFF9CA3AF);

  // ── Light Theme ───────────────────────────────────────────────────────────
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primary,
          brightness: Brightness.light,
          primary: primary,
          secondary: accent,
          surface: surfaceLight,
          error: error,
        ),
        scaffoldBackgroundColor: surfaceLight,
        cardTheme: CardThemeData(
          color: cardLight,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          surfaceTintColor: Colors.transparent,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: surfaceLight,
          foregroundColor: textPrimaryLight,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: textPrimaryLight,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 0.2),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: primary,
            side: const BorderSide(color: primary, width: 1.5),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: surfaceLight,
          selectedColor: primary.withValues(alpha: 0.12),
          labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: Color(0xFFE0E0E0)),
          ),
          showCheckmark: false,
        ),
        dividerTheme: const DividerThemeData(color: Color(0xFFEEEFF5), thickness: 1),
        textTheme: _textTheme(textPrimaryLight, textSecondaryLight),
      );

  // ── Dark Theme ────────────────────────────────────────────────────────────
  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primary,
          brightness: Brightness.dark,
          primary: const Color(0xFF00C2FF),
          secondary: accent,
          surface: surfaceDark,
          error: error,
        ),
        scaffoldBackgroundColor: surfaceDark,
        cardTheme: CardThemeData(
          color: cardDark,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          surfaceTintColor: Colors.transparent,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: surfaceDark,
          foregroundColor: textPrimaryDark,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleTextStyle:
              TextStyle(color: textPrimaryDark, fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.5),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF00C2FF),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 0.2),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF00C2FF),
            side: const BorderSide(color: Color(0xFF00C2FF), width: 1.5),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: cardDark,
          selectedColor: const Color(0xFF00C2FF).withValues(alpha: 0.2),
          labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: textPrimaryDark),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: Color(0xFF00C2FF)),
          ),
          showCheckmark: false,
        ),
        dividerTheme: const DividerThemeData(color: Color(0xFF00C2FF), thickness: 1),
        textTheme: _textTheme(textPrimaryDark, textSecondaryDark),
      );

  static TextTheme _textTheme(Color primary, Color secondary) => TextTheme(
        displayLarge: TextStyle(color: primary, fontSize: 32, fontWeight: FontWeight.w800),
        displayMedium: TextStyle(color: primary, fontSize: 26, fontWeight: FontWeight.w700),
        headlineLarge: TextStyle(color: primary, fontSize: 22, fontWeight: FontWeight.w700),
        headlineMedium: TextStyle(color: primary, fontSize: 18, fontWeight: FontWeight.w600),
        headlineSmall: TextStyle(color: primary, fontSize: 16, fontWeight: FontWeight.w600),
        titleLarge: TextStyle(color: primary, fontSize: 15, fontWeight: FontWeight.w600),
        titleMedium: TextStyle(color: primary, fontSize: 14, fontWeight: FontWeight.w500),
        bodyLarge: TextStyle(color: primary, fontSize: 15),
        bodyMedium: TextStyle(color: secondary, fontSize: 13),
        labelLarge: TextStyle(color: primary, fontSize: 14, fontWeight: FontWeight.w600),
        labelMedium: TextStyle(color: secondary, fontSize: 12),
      );
}
