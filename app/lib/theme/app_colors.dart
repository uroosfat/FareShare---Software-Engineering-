// Every colour the app uses, in one place. The palette is "Graphite & Lime": near-black graphite for the
// main buttons, one lime highlight for the actions that matter, and calm greys for everything else.
// There is a light and a dark set; no screen or widget writes a colour of its own.
import 'package:flutter/material.dart';

/// One complete set of colours for one brightness (light or dark).
class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.background,
    required this.surface,
    required this.text,
    required this.muted,
    required this.border,
    required this.divider,
    required this.success,
    required this.waiting,
    required this.info,
    required this.danger,
    required this.star,
  });

  final Brightness brightness;
  final Color primary; // main buttons, selected tab text
  final Color onPrimary; // text and icons on a main button
  final Color accent; // the one highlight: "Post a trip", important actions
  final Color onAccent;
  final Color accentSoft; // a pale accent for selected chips and the selected tab
  final Color background; // behind every screen
  final Color surface; // cards, sheets, text boxes
  final Color text;
  final Color muted; // times, hints, small print
  final Color border; // the edge of a text box (strong enough to see)
  final Color divider; // the soft edge of a card
  final Color success; // open, accepted, completed
  final Color waiting; // pending, needs action soon
  final Color info; // "now", neutral news
  final Color danger; // declined, cancelled, errors
  final Color star; // rating stars
}

class AppColors {
  AppColors._(); // only static values; nobody creates an AppColors

  static const AppPalette light = AppPalette(
    brightness: Brightness.light,
    primary: Color(0xFF1F2933),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFA3E635),
    onAccent: Color(0xFF1A2E05),
    accentSoft: Color(0xFFD9F2A8),
    background: Color(0xFFF6F7F8),
    surface: Color(0xFFFFFFFF),
    text: Color(0xFF1A1F24),
    muted: Color(0xFF5F6B76),
    border: Color(0xFF76828F),
    divider: Color(0xFFDCE1E5),
    success: Color(0xFF276C2B),
    waiting: Color(0xFF9F4A06),
    info: Color(0xFF1D4ED8),
    danger: Color(0xFFC62828),
    star: Color(0xFFC98200),
  );

  static const AppPalette dark = AppPalette(
    brightness: Brightness.dark,
    primary: Color(0xFFA3E635), // in dark mode the lime becomes the main button
    onPrimary: Color(0xFF1A2E05),
    accent: Color(0xFFA3E635),
    onAccent: Color(0xFF1A2E05),
    accentSoft: Color(0xFF2C3A12),
    background: Color(0xFF0F1418),
    surface: Color(0xFF1A2128),
    text: Color(0xFFF1F4F6),
    muted: Color(0xFFA0ACB8),
    border: Color(0xFF7A8796),
    divider: Color(0xFF2C3640),
    success: Color(0xFF6FCF73),
    waiting: Color(0xFFF2B04A),
    info: Color(0xFF6FB1FF),
    danger: Color(0xFFFF8080),
    star: Color(0xFFF2C94C),
  );
}

/// The colours that carry a meaning (status chips, the progress bar, stars). They live in the theme,
/// so each one is right for the current light or dark mode. Read them with `context.statusColors`.
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.success,
    required this.waiting,
    required this.info,
    required this.danger,
    required this.muted,
    required this.star,
  });

  factory StatusColors.from(AppPalette palette) => StatusColors(
        success: palette.success,
        waiting: palette.waiting,
        info: palette.info,
        danger: palette.danger,
        muted: palette.muted,
        star: palette.star,
      );

  final Color success;
  final Color waiting;
  final Color info;
  final Color danger;
  final Color muted;
  final Color star;

  @override
  StatusColors copyWith({Color? success, Color? waiting, Color? info, Color? danger, Color? muted, Color? star}) {
    return StatusColors(
      success: success ?? this.success,
      waiting: waiting ?? this.waiting,
      info: info ?? this.info,
      danger: danger ?? this.danger,
      muted: muted ?? this.muted,
      star: star ?? this.star,
    );
  }

  @override
  StatusColors lerp(ThemeExtension<StatusColors>? other, double t) {
    if (other is! StatusColors) return this;
    return StatusColors(
      success: Color.lerp(success, other.success, t)!,
      waiting: Color.lerp(waiting, other.waiting, t)!,
      info: Color.lerp(info, other.info, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      star: Color.lerp(star, other.star, t)!,
    );
  }
}

extension StatusColorsOnContext on BuildContext {
  StatusColors get statusColors => Theme.of(this).extension<StatusColors>()!;
}
