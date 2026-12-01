// The one Material theme for the whole app, so every screen looks and behaves the same.
// buildAppTheme(AppColors.light) and buildAppTheme(AppColors.dark) are the two themes main.dart uses.
import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Spacing steps used everywhere, so gaps are consistent (proximity: related things sit close).
class AppSpacing {
  AppSpacing._();

  static const double tight = 4;
  static const double small = 8;
  static const double medium = 12;
  static const double large = 16;
  static const double huge = 24;
}

const double _cornerRadius = 12;
const double _minimumTapHeight = 48; // easy to hit with a thumb

/// The Material colour scheme built straight from the palette, so every Material widget picks the right colours.
ColorScheme _colorSchemeFrom(AppPalette palette) {
  final isDark = palette.brightness == Brightness.dark;
  return ColorScheme(
    brightness: palette.brightness,
    primary: palette.primary,
    onPrimary: palette.onPrimary,
    secondary: palette.accent,
    onSecondary: palette.onAccent,
    secondaryContainer: palette.accentSoft, // selected chip, selected tab
    onSecondaryContainer: palette.text,
    error: palette.danger,
    onError: isDark ? palette.onPrimary : Colors.white,
    errorContainer: Color.alphaBlend(palette.danger.withValues(alpha: 0.10), palette.surface),
    onErrorContainer: palette.danger,
    surface: palette.surface,
    onSurface: palette.text,
    onSurfaceVariant: palette.muted,
    surfaceContainerHighest: palette.background,
    outline: palette.border,
    outlineVariant: palette.divider,
    inverseSurface: isDark ? palette.text : palette.primary,
    onInverseSurface: isDark ? palette.background : palette.onPrimary,
  );
}

/// Builds the app-wide theme for one palette (light or dark). Called from main.dart.
ThemeData buildAppTheme([AppPalette palette = AppColors.light]) {
  final colorScheme = _colorSchemeFrom(palette);
  final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(_cornerRadius));
  final textBox = OutlineInputBorder(
    borderRadius: BorderRadius.circular(_cornerRadius),
    borderSide: BorderSide(color: palette.border),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: palette.brightness,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: palette.background,
    extensions: [StatusColors.from(palette)],
    // A flat title bar that sits on the screen colour, with a bold title.
    appBarTheme: AppBarTheme(
      backgroundColor: palette.background,
      foregroundColor: palette.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(color: palette.text, fontSize: 20, fontWeight: FontWeight.w700),
    ),
    // Same look for every text field: white box, clear edge, a thick edge while typing, clear error text.
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.surface,
      border: textBox,
      enabledBorder: textBox,
      focusedBorder: textBox.copyWith(borderSide: BorderSide(color: palette.primary, width: 2)),
      errorBorder: textBox.copyWith(borderSide: BorderSide(color: palette.danger)),
      focusedErrorBorder: textBox.copyWith(borderSide: BorderSide(color: palette.danger, width: 2)),
      helperMaxLines: 2,
      errorMaxLines: 3,
    ),
    // Buttons are tall, rounded and show a clear ripple while pressed (AppButton adds the press-in animation).
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(64, _minimumTapHeight), shape: rounded),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, _minimumTapHeight),
        shape: rounded,
        side: BorderSide(color: palette.border),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(48, 44), shape: rounded),
    ),
    // The one highlight: the lime button for the action that matters most on a screen.
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: palette.accent,
      foregroundColor: palette.onAccent,
      elevation: 2,
    ),
    // White cards with a soft edge instead of a heavy shadow.
    cardTheme: CardThemeData(
      color: palette.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_cornerRadius + 4),
        side: BorderSide(color: palette.divider),
      ),
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.small),
    ),
    chipTheme: ChipThemeData(
      selectedColor: palette.accentSoft,
      backgroundColor: palette.surface,
      side: BorderSide(color: palette.divider),
      labelStyle: TextStyle(color: palette.text),
      checkmarkColor: palette.text,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: palette.surface,
      indicatorColor: palette.accentSoft,
      surfaceTintColor: Colors.transparent,
    ),
    dialogTheme: DialogThemeData(backgroundColor: palette.surface, shape: rounded),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: palette.surface, surfaceTintColor: Colors.transparent),
    dividerTheme: DividerThemeData(color: palette.divider, space: 1),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, shape: rounded),
  );
}
