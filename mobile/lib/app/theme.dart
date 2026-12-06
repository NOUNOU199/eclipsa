import 'package:flutter/material.dart';

/// AstroGaze tokens. Values mirror DESIGN.md at the repository root and the web
/// client's `web/src/styles/global.css` and `dashboard.css`. Change all three
/// together.
abstract final class AstroColors {
  // Night sky and surfaces
  static const background = Color(0xff0a0b10); // night-sky
  static const backgroundDeep = Color(0xff0c0d13); // night-sky-deep
  static const surface = Color(0xff111219);
  static const secondary = Color(0xff111219); // legacy alias of surface
  static const surfaceRaised = Color(0xff15171f);
  static const elevated = Color(0xff1a1d26); // surface-high

  // Text
  static const text = Color(0xffffffff); // starlight
  static const pressed = Color(0xffe8e8e8); // starlight-pressed
  static const subdued = Color(0xffb6b6b6); // haze-strong
  static const haze = Color(0xff8a8a8a);
  static const muted = Color(0xff6f6f74); // haze-dim

  // Lines
  static const border = Color(0xff2a2a2a); // hairline
  static const borderHover = Color(0xff4a4a4a);
  static const borderSoft = Color(0x17ffffff); // white at 9%

  // The one accent: moon rim glow. Use as light (lines, rings, tints) only.
  static const glow = Color(0xff9fb4ff);
  static const glowSoft = Color(0x1f9fb4ff); // 12%
  static const glowLine = Color(0x859fb4ff); // 52%
  static const glowDeep = Color(0xff52668f);

  // Status, for state the observer must act on
  static const green = Color(0xff34d399);
  static const amber = Color(0xfffbbf24);
  static const red = Color(0xfff87171);
  static const blue = glow;

  // Night vision (red mode)
  static const nightBackground = Color(0xff0b0202);
  static const nightSurface = Color(0xff1c0707);
  static const nightAccent = Color(0xffff6a5a);
  static const nightText = Color(0xe6ff7864); // field-red-text, 90%
  static const nightSubdued = Color(0x9eff7864);
  static const nightBorder = Color(0x3dff6a5a);
}

abstract final class AstroSpace {
  static const edge = 20.0;
  static const section = 28.0;
  static const radius = 18.0; // card-app
  static const nested = 12.0;
  static const maxWidth = 760.0;
}

abstract final class AstroType {
  static const family = 'Inter';

  /// Instrument label: mono uppercase, wide tracking. For data keys and units,
  /// never above a heading (DESIGN.md, "The Instrument Label Rule").
  static TextStyle label(Color color) => TextStyle(
    fontFamily: 'monospace',
    fontFamilyFallback: const ['Menlo', 'Courier'],
    fontSize: 10.5,
    letterSpacing: 1.9,
    fontWeight: FontWeight.w400,
    color: color,
  );
}

ThemeData astroTheme({bool red = false}) {
  final background = red ? AstroColors.nightBackground : AstroColors.background;
  final surface = red ? AstroColors.nightSurface : AstroColors.surface;
  final raised = red ? AstroColors.nightSurface : AstroColors.elevated;
  final text = red ? AstroColors.nightText : AstroColors.text;
  final subdued = red ? AstroColors.nightSubdued : AstroColors.subdued;
  final haze = red ? AstroColors.nightSubdued : AstroColors.haze;
  final border = red ? AstroColors.nightBorder : AstroColors.border;
  final softBorder = red ? AstroColors.nightBorder : AstroColors.borderSoft;
  final accent = red ? AstroColors.nightAccent : AstroColors.glow;
  // The primary button is the white pill; in night mode it becomes red.
  final primary = red ? AstroColors.nightAccent : AstroColors.text;
  final onPrimary = background;

  final scheme = ColorScheme.dark(
    primary: primary,
    onPrimary: onPrimary,
    secondary: accent,
    onSecondary: background,
    secondaryContainer: raised,
    onSecondaryContainer: text,
    tertiary: accent,
    surface: surface,
    onSurface: text,
    onSurfaceVariant: subdued,
    surfaceContainerLowest: background,
    surfaceContainerLow: surface,
    surfaceContainer: surface,
    surfaceContainerHigh: raised,
    surfaceContainerHighest: raised,
    outline: border,
    outlineVariant: softBorder,
    error: AstroColors.red,
    onError: background,
  );

  TextStyle t(
    double size,
    FontWeight weight, {
    double? height,
    double spacing = 0,
    Color? color,
  }) => TextStyle(
    fontFamily: AstroType.family,
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: spacing,
    color: color ?? text,
  );

  final base = ThemeData.dark(useMaterial3: true);
  const pill = StadiumBorder();
  // Single-line fields share the pill shape of buttons (DESIGN.md).
  final fieldRadius = BorderRadius.circular(999);
  final buttonText = t(14, FontWeight.w500, spacing: .1);

  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    canvasColor: background,
    dividerColor: softBorder,
    textTheme: base.textTheme
        .apply(
          fontFamily: AstroType.family,
          bodyColor: text,
          displayColor: text,
        )
        .copyWith(
          // Display: hero line only (web clamp(2.5rem, 6vw, 5rem), -0.038em).
          displaySmall: t(42, FontWeight.w600, height: 1.0, spacing: -1.6),
          // Headline: page and section titles (-0.03em).
          headlineLarge: t(32, FontWeight.w600, height: 1.06, spacing: -1.0),
          headlineMedium: t(26, FontWeight.w600, height: 1.1, spacing: -.7),
          headlineSmall: t(22, FontWeight.w600, height: 1.15, spacing: -.55),
          // Title: card, list and dialog titles (17px, -0.01em).
          titleLarge: t(19, FontWeight.w600, height: 1.2, spacing: -.3),
          titleMedium: t(17, FontWeight.w600, height: 1.25, spacing: -.17),
          titleSmall: t(15, FontWeight.w600, height: 1.3, spacing: -.1),
          // Body (14px / 1.65).
          bodyLarge: t(15, FontWeight.w400, height: 1.6, color: subdued),
          bodyMedium: t(14, FontWeight.w400, height: 1.6, color: subdued),
          bodySmall: t(12.5, FontWeight.w400, height: 1.5, color: haze),
          labelLarge: buttonText,
          labelMedium: t(12.5, FontWeight.w500, color: subdued),
          labelSmall: t(10.5, FontWeight.w500, spacing: .2, color: haze),
        ),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: text,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: t(17, FontWeight.w600, spacing: -.17),
      shape: Border(bottom: BorderSide(color: softBorder)),
    ),
    iconTheme: IconThemeData(color: text, size: 22),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AstroSpace.radius),
        side: BorderSide(color: softBorder),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: subdued,
      textColor: text,
      titleTextStyle: t(15, FontWeight.w500),
      subtitleTextStyle: t(13, FontWeight.w400, color: haze),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: red ? AstroColors.nightSurface : const Color(0x08ffffff),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      labelStyle: t(14, FontWeight.w400, color: haze),
      floatingLabelStyle: t(13, FontWeight.w500, color: subdued),
      hintStyle: t(14, FontWeight.w400, color: haze),
      helperStyle: t(12.5, FontWeight.w400, color: haze),
      errorStyle: t(12.5, FontWeight.w400, color: const Color(0xffff7a7a)),
      border: OutlineInputBorder(
        borderRadius: fieldRadius,
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: fieldRadius,
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: fieldRadius,
        borderSide: BorderSide(color: accent, width: 1.2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: fieldRadius,
        borderSide: const BorderSide(color: Color(0xffff7a7a)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: fieldRadius,
        borderSide: const BorderSide(color: Color(0xffff7a7a), width: 1.2),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: accent,
      selectionColor: accent.withValues(alpha: .28),
      selectionHandleColor: accent,
    ),
    // Primary: the white pill. One per view.
    filledButtonTheme: FilledButtonThemeData(
      style:
          FilledButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: onPrimary,
            disabledBackgroundColor: raised,
            disabledForegroundColor: haze,
            minimumSize: const Size(64, 48),
            padding: const EdgeInsets.symmetric(horizontal: 22),
            shape: pill,
            textStyle: buttonText,
          ).copyWith(
            overlayColor: WidgetStatePropertyAll(
              background.withValues(alpha: .08),
            ),
          ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        elevation: 0,
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        shape: pill,
        textStyle: buttonText,
      ),
    ),
    // Ghost: every secondary action.
    outlinedButtonTheme: OutlinedButtonThemeData(
      style:
          OutlinedButton.styleFrom(
            foregroundColor: text,
            minimumSize: const Size(64, 48),
            padding: const EdgeInsets.symmetric(horizontal: 22),
            side: BorderSide(color: border),
            shape: pill,
            textStyle: buttonText,
          ).copyWith(
            side: WidgetStateProperty.resolveWith(
              (states) => BorderSide(
                color:
                    states.contains(WidgetState.pressed) ||
                        states.contains(WidgetState.hovered)
                    ? AstroColors.borderHover
                    : border,
              ),
            ),
            overlayColor: WidgetStatePropertyAll(text.withValues(alpha: .04)),
          ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: subdued,
        shape: pill,
        textStyle: t(13.5, FontWeight.w500),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: text),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: primary,
      foregroundColor: onPrimary,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: pill,
      extendedTextStyle: buttonText,
    ),
    chipTheme: ChipThemeData(
      side: BorderSide(color: border),
      backgroundColor: Colors.transparent,
      selectedColor: Colors.transparent,
      disabledColor: Colors.transparent,
      checkmarkColor: text,
      labelStyle: t(12.5, FontWeight.w500, color: subdued),
      secondaryLabelStyle: t(12.5, FontWeight.w500, color: text),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      shape: StadiumBorder(side: BorderSide(color: border)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        foregroundColor: subdued,
        selectedForegroundColor: onPrimary,
        selectedBackgroundColor: primary,
        side: BorderSide(color: border),
        shape: pill,
        textStyle: t(13, FontWeight.w500),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? onPrimary : haze,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? primary : raised,
      ),
      trackOutlineColor: WidgetStatePropertyAll(border),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? primary : Colors.transparent,
      ),
      checkColor: WidgetStatePropertyAll(onPrimary),
      side: BorderSide(color: AstroColors.borderHover),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? primary : haze,
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: primary,
      inactiveTrackColor: raised,
      thumbColor: primary,
      overlayColor: accent.withValues(alpha: .12),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: primary,
      linearTrackColor: raised,
      circularTrackColor: Colors.transparent,
    ),
    dividerTheme: DividerThemeData(color: softBorder, thickness: 1, space: 1),
    tabBarTheme: TabBarThemeData(
      labelColor: text,
      unselectedLabelColor: haze,
      labelStyle: t(14, FontWeight.w600),
      unselectedLabelStyle: t(14, FontWeight.w500),
      indicatorColor: text,
      dividerColor: softBorder,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: raised,
      contentTextStyle: t(14, FontWeight.w400, color: text),
      actionTextColor: text,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AstroSpace.nested),
        side: BorderSide(color: border),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleTextStyle: t(19, FontWeight.w600, spacing: -.3),
      contentTextStyle: t(14, FontWeight.w400, height: 1.6, color: subdued),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AstroSpace.radius),
        side: BorderSide(color: softBorder),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: AstroColors.borderHover,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AstroSpace.radius),
        ),
        side: BorderSide(color: softBorder),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: raised,
      surfaceTintColor: Colors.transparent,
      textStyle: t(14, FontWeight.w400),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AstroSpace.nested),
        side: BorderSide(color: border),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: raised,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      textStyle: t(12, FontWeight.w500),
    ),
    // Bottom bar: haze icons, the active one white inside a raised pill.
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      indicatorColor: raised,
      indicatorShape: pill,
      elevation: 0,
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 22,
          color: states.contains(WidgetState.selected) ? text : haze,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => t(
          10.5,
          states.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w400,
          color: states.contains(WidgetState.selected) ? text : haze,
        ),
      ),
    ),
  );
}

/// Multi-line fields keep rounded corners, like the web's text areas, because
/// a pill shape breaks once the text wraps.
InputDecoration multilineDecoration(
  BuildContext context, {
  required String labelText,
}) {
  final theme = Theme.of(context).inputDecorationTheme;
  OutlineInputBorder? rounded(InputBorder? border) =>
      border is OutlineInputBorder
      ? border.copyWith(borderRadius: BorderRadius.circular(14))
      : null;
  return InputDecoration(
    labelText: labelText,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: rounded(theme.border),
    enabledBorder: rounded(theme.enabledBorder),
    focusedBorder: rounded(theme.focusedBorder),
    errorBorder: rounded(theme.errorBorder),
    focusedErrorBorder: rounded(theme.focusedErrorBorder),
  );
}
