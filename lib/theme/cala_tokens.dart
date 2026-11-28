import 'package:flutter/material.dart';

/// CALA GROUP — brand yang bicara pelan.
/// Hitam pekat, teks putih, abu supporting, hairline ultra-tipis, tanpa aksen kromatik.
class CalaTokens {
  const CalaTokens._();

  static const bg = Color(0xFF050505);
  static const surface = Color(0xFF0B0B0B);
  static const surfaceRaised = Color(0xFF121212);

  static const hairline = Color(0x14FFFFFF);
  static const hairlineStrong = Color(0x26FFFFFF);

  static const textPrimary = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFF9A9A9A);
  static const textTertiary = Color(0xFF636363);

  static const ink = Color(0xFF050505);

  /// Satu-satunya warna non-netral, diredam supaya tidak berteriak.
  static const danger = Color(0xFF9C4A38);

  static const curve = Cubic(0.16, 1, 0.3, 1);
  static const duration = Duration(milliseconds: 600);
  static const revealOffset = 20.0;
  static const stagger = Duration(milliseconds: 100);

  static const pagePadding = EdgeInsets.symmetric(horizontal: 20);
}

/// Satu font (Inter), tipografi editorial.
class CalaType {
  const CalaType._();

  static const fontFamily = 'Inter';

  static const display = TextStyle(
    fontFamily: fontFamily,
    fontSize: 30,
    fontWeight: FontWeight.w300,
    letterSpacing: -0.6,
    height: 1.15,
    color: CalaTokens.textPrimary,
  );

  static const title = TextStyle(
    fontFamily: fontFamily,
    fontSize: 19,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    height: 1.3,
    color: CalaTokens.textPrimary,
  );

  static const body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14.5,
    fontWeight: FontWeight.w400,
    height: 1.55,
    color: CalaTokens.textSecondary,
  );

  static const bodyStrong = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14.5,
    fontWeight: FontWeight.w500,
    height: 1.55,
    color: CalaTokens.textPrimary,
  );

  /// Akronim kecil abu di atas tiap judul section.
  static const eyebrow = TextStyle(
    fontFamily: fontFamily,
    fontSize: 10,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.8,
    height: 1.2,
    color: CalaTokens.textTertiary,
  );

  static const caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11.5,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.2,
    height: 1.4,
    color: CalaTokens.textTertiary,
  );

  static const button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
    color: CalaTokens.ink,
  );
}

ThemeData buildCalaTheme() {
  const scheme = ColorScheme.dark(
    primary: CalaTokens.textPrimary,
    onPrimary: CalaTokens.ink,
    secondary: CalaTokens.textSecondary,
    onSecondary: CalaTokens.ink,
    surface: CalaTokens.surface,
    onSurface: CalaTokens.textPrimary,
    error: CalaTokens.danger,
    onError: CalaTokens.textPrimary,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: CalaType.fontFamily,
    colorScheme: scheme,
    scaffoldBackgroundColor: CalaTokens.bg,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: const AppBarTheme(
      backgroundColor: CalaTokens.bg,
      surfaceTintColor: Colors.transparent,
      foregroundColor: CalaTokens.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    dividerTheme: const DividerThemeData(
      color: CalaTokens.hairline,
      thickness: 1,
      space: 1,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: CalaTokens.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: CalaTokens.hairline),
      ),
      titleTextStyle: CalaType.title,
      contentTextStyle: CalaType.body,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: CalaTokens.surfaceRaised,
      contentTextStyle: CalaType.bodyStrong,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: CalaTokens.hairline),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: CalaTokens.textPrimary,
        textStyle: CalaType.bodyStrong.copyWith(fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: CalaTokens.textPrimary,
        side: const BorderSide(color: CalaTokens.hairlineStrong),
        textStyle: CalaType.bodyStrong.copyWith(fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
    ),
    dropdownMenuTheme: const DropdownMenuThemeData(
      textStyle: TextStyle(
        fontFamily: CalaType.fontFamily,
        fontSize: 14,
        color: CalaTokens.textPrimary,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: CalaTokens.surface,
      hintStyle: CalaType.caption.copyWith(color: CalaTokens.textTertiary),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: _fieldBorder(CalaTokens.hairline),
      enabledBorder: _fieldBorder(CalaTokens.hairline),
      focusedBorder: _fieldBorder(CalaTokens.hairlineStrong),
      errorBorder: _fieldBorder(CalaTokens.danger),
      focusedErrorBorder: _fieldBorder(CalaTokens.danger),
    ),
    dividerColor: CalaTokens.hairline,
    tabBarTheme: const TabBarThemeData(
      labelColor: CalaTokens.textPrimary,
      unselectedLabelColor: CalaTokens.textTertiary,
      indicatorColor: CalaTokens.textPrimary,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: Colors.transparent,
      labelStyle: TextStyle(
        fontFamily: CalaType.fontFamily,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.6,
      ),
      unselectedLabelStyle: TextStyle(
        fontFamily: CalaType.fontFamily,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.6,
      ),
    ),
  );
}

OutlineInputBorder _fieldBorder(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: 1),
    );
