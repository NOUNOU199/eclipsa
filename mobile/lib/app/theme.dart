import 'package:flutter/material.dart';

abstract final class AstroColors {
  static const background = Color(0xff080808);
  static const secondary = Color(0xff101010);
  static const surface = Color(0xff151515);
  static const elevated = Color(0xff1d1d1d);
  static const border = Color(0xff262626);
  static const text = Color(0xfff5f5f5);
  static const subdued = Color(0xffa0a0a0);
  static const muted = Color(0xff707070);
  static const green = Color(0xffa6b69a);
  static const amber = Color(0xffdcba8a);
  static const red = Color(0xffdf958c);
  static const blue = Color(0xffa7b8ce);
}

abstract final class AstroSpace {
  static const edge = 22.0;
  static const section = 28.0;
  static const radius = 16.0;
  static const maxWidth = 760.0;
}

ThemeData astroTheme({bool red = false}) {
  final background = red ? const Color(0xff0b0202) : AstroColors.background;
  final surface = red ? const Color(0xff1c0707) : AstroColors.surface;
  final text = red ? const Color(0xffe88b81) : AstroColors.text;
  final subdued = red ? const Color(0xffbc766f) : AstroColors.subdued;
  final border = red ? const Color(0xff4c1815) : AstroColors.border;
  final primary = red ? const Color(0xffc56c62) : AstroColors.text;
  final scheme = ColorScheme.dark(
    primary: primary,
    onPrimary: background,
    surface: surface,
    onSurface: text,
    onSurfaceVariant: subdued,
    outline: border,
    outlineVariant: border,
    secondary: red ? primary : AstroColors.green,
    onSecondary: background,
    secondaryContainer: surface,
    onSecondaryContainer: text,
    error: AstroColors.red,
  );
  final base = ThemeData.dark(useMaterial3: true);
  final radius = BorderRadius.circular(12);
  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    dividerColor: border,
    textTheme: base.textTheme
        .apply(fontFamily: 'Manrope', bodyColor: text, displayColor: text)
        .copyWith(
          displaySmall: TextStyle(
            fontFamily: 'Manrope',
            color: text,
            fontSize: 46,
            height: 1.02,
            fontWeight: FontWeight.w700,
            letterSpacing: -2.5,
          ),
          headlineLarge: TextStyle(
            fontFamily: 'Manrope',
            color: text,
            fontSize: 35,
            height: 1.12,
            fontWeight: FontWeight.w700,
            letterSpacing: -1.4,
          ),
          titleLarge: TextStyle(
            fontFamily: 'Manrope',
            color: text,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -.5,
          ),
          bodyMedium: TextStyle(
            fontFamily: 'Manrope',
            color: subdued,
            fontSize: 14,
            height: 1.5,
          ),
        ),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: text,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      labelStyle: TextStyle(color: subdued),
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: subdued),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(
          fontFamily: 'Manrope',
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    chipTheme: ChipThemeData(
      side: BorderSide(color: border),
      backgroundColor: surface,
      selectedColor: surface,
      shape: const StadiumBorder(),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      showDragHandle: true,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: background,
      indicatorColor: AstroColors.elevated,
      height: 66,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: 'Manrope',
          fontSize: 10,
          color: states.contains(WidgetState.selected) ? text : subdued,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w400,
        ),
      ),
    ),
  );
}
