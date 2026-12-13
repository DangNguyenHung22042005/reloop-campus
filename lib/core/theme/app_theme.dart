import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static final light = _build(false);
  static final dark = _build(true);
  static ThemeData _build(bool dark) {
    final ink = dark ? AppColors.paper : AppColors.navy;
    final muted = dark ? const Color(0xffbed1c6) : AppColors.muted;
    final primary = dark ? AppColors.lime : AppColors.forest;
    final surface = dark ? const Color(0xff172e26) : AppColors.card;
    final line = dark ? const Color(0xff476357) : AppColors.line;
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.forest,
          brightness: dark ? Brightness.dark : Brightness.light,
          surface: surface,
        ).copyWith(
          primary: primary,
          onPrimary: dark ? AppColors.forest : AppColors.paper,
          secondary: primary,
          secondaryContainer: AppColors.lime,
          onSecondaryContainer: AppColors.forest,
          onSurface: ink,
          onSurfaceVariant: muted,
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      dividerColor: line,
      dialogTheme: DialogThemeData(backgroundColor: surface),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        modalBackgroundColor: surface,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),

      scaffoldBackgroundColor: dark
          ? const Color(0xff0c1e18)
          : AppColors.background,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.navy,
        contentTextStyle: const TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w600,
          color: AppColors.paper,
        ),
        actionTextColor: AppColors.lime,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      fontFamily: 'Inter',
      appBarTheme: AppBarTheme(
        backgroundColor: dark ? const Color(0xff0c1e18) : AppColors.paper,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
      ),
      textTheme: TextTheme(
        headlineLarge: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: ink,
          height: 1.2,
        ),
        headlineMedium: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: ink,
          height: 1.25,
        ),
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: ink,
        ),
        titleMedium: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
        bodyLarge: TextStyle(fontSize: 14, color: ink, height: 1.45),
        bodyMedium: TextStyle(fontSize: 13, color: ink, height: 1.4),
        bodySmall: TextStyle(fontSize: 11, color: muted, height: 1.35),
        labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? surface : const Color(0xFFFBF8F0),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        hintStyle: TextStyle(color: muted, fontSize: 13),
        prefixIconColor: muted,
        suffixIconColor: muted,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.red),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: dark ? AppColors.forest : AppColors.cream,
          minimumSize: const Size.fromHeight(52),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      dividerTheme: DividerThemeData(color: line, thickness: 1),
    );
  }
}
