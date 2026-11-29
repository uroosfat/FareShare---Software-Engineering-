// The one Material theme for the whole app, so every screen looks and behaves the same.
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

/// Builds the app-wide theme. Called once from main.dart.
ThemeData buildAppTheme() {
  final colorScheme = ColorScheme.fromSeed(seedColor: AppColors.brand);
  final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(_cornerRadius));

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    // Same look for every text field: outlined box, label above, clear error text.
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(_cornerRadius)),
      filled: true,
      helperMaxLines: 2,
      errorMaxLines: 3,
    ),
    // Buttons are tall, rounded and show a clear ripple while pressed (AppButton adds the press-in animation).
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(64, _minimumTapHeight), shape: rounded),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size(64, _minimumTapHeight), shape: rounded),
    ),
    cardTheme: CardThemeData(
      shape: rounded,
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.small),
    ),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, shape: rounded),
  );
}
