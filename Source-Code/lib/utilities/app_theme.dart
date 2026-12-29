import 'package:flutter/material.dart';

import 'design_tokens.dart';

class AppTheme {
  static final light = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: DesignColors.green).copyWith(
      primary: DesignColors.green,
      onPrimary: DesignColors.white,
      primaryContainer: DesignColors.softGreen,
      onPrimaryContainer: DesignColors.deepGreen,
      secondary: DesignColors.deepGreen,
      onSecondary: DesignColors.white,
      surface: DesignColors.white,
      onSurface: DesignColors.ink,
      error: DesignColors.error,
    ),
    scaffoldBackgroundColor: DesignColors.cream,
    textTheme: const TextTheme(
      displayLarge: TextStyle(
        color: DesignColors.ink,
        fontSize: 57,
        fontWeight: FontWeight.w400,
        height: 1.12,
        letterSpacing: -0.25,
      ),
      displayMedium: TextStyle(
        color: DesignColors.ink,
        fontSize: 45,
        fontWeight: FontWeight.w400,
        height: 1.16,
      ),
      displaySmall: TextStyle(
        color: DesignColors.ink,
        fontSize: 36,
        fontWeight: FontWeight.w500,
        height: 1.2,
      ),
      headlineLarge: TextStyle(
        color: DesignColors.ink,
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.25,
      ),
      headlineMedium: TextStyle(
        color: DesignColors.ink,
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.25,
      ),
      headlineSmall: TextStyle(
        color: DesignColors.ink,
        fontSize: 24,
        fontWeight: FontWeight.w600,
        height: 1.3,
      ),
      titleLarge: TextStyle(
        color: DesignColors.ink,
        fontSize: 22,
        fontWeight: FontWeight.w600,
        height: 1.3,
      ),
      titleMedium: TextStyle(
        color: DesignColors.ink,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.5,
      ),
      titleSmall: TextStyle(
        color: DesignColors.ink,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.4,
      ),
      bodyLarge: TextStyle(
        color: DesignColors.ink,
        fontSize: 16,
        height: 1.5,
      ),
      bodyMedium: TextStyle(
        color: DesignColors.ink,
        fontSize: 14,
        height: 1.45,
      ),
      bodySmall: TextStyle(
        color: DesignColors.mutedInk,
        fontSize: 12,
        height: 1.4,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: DesignColors.cream,
      foregroundColor: DesignColors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: DesignColors.ink,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: DesignColors.green,
        foregroundColor: DesignColors.white,
        disabledBackgroundColor: DesignColors.softGreen,
        disabledForegroundColor: DesignColors.deepGreen,
        minimumSize: const Size(0, 56),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.lg,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: DesignColors.green,
        minimumSize: const Size(0, 56),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.lg,
        ),
        side: const BorderSide(color: DesignColors.outline),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: DesignColors.green,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: DesignColors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.lg,
      ),
      hintStyle: const TextStyle(color: DesignColors.mutedInk),
      labelStyle: const TextStyle(color: DesignColors.mutedInk),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: const BorderSide(color: DesignColors.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: const BorderSide(color: DesignColors.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: const BorderSide(color: DesignColors.green, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: const BorderSide(color: DesignColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: const BorderSide(color: DesignColors.error, width: 2),
      ),
    ),
    iconTheme: const IconThemeData(
      color: DesignColors.green,
      size: 24,
    ),
    dividerTheme: const DividerThemeData(
      color: DesignColors.outline,
      thickness: 1,
      space: AppSpacing.xl,
    ),
  );

  static final dark = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: DesignColors.green,
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFF8BC9A4),
      onPrimary: const Color(0xFF123522),
      surface: const Color(0xFF1B211D),
      onSurface: const Color(0xFFE8EEE9),
      error: const Color(0xFFFFB4AB),
    ),
    scaffoldBackgroundColor: const Color(0xFF121713),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF121713),
      foregroundColor: Color(0xFFE8EEE9),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
  );
}
