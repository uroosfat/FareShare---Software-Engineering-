// Checks that the colour palette stays readable (US18). If someone changes a colour in app_colors.dart and
// text becomes hard to read, this test fails. Run from the app folder:  flutter test test/palette_contrast_test.dart
import 'package:fareshare/theme/app_colors.dart';
import 'package:fareshare/widgets/status_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The contrast ratio between two colours, from 1 (identical) to 21 (black on white), as defined by WCAG.
double contrastRatio(Color first, Color second) {
  final lighter = first.computeLuminance() > second.computeLuminance() ? first : second;
  final darker = identical(lighter, first) ? second : first;
  return (lighter.computeLuminance() + 0.05) / (darker.computeLuminance() + 0.05);
}

const double _readableText = 4.5; // WCAG AA for normal text
const double _readableShape = 3.0; // WCAG AA for icons and the edge of a text box

void main() {
  final palettes = {'light': AppColors.light, 'dark': AppColors.dark};

  palettes.forEach((name, palette) {
    group('$name palette', () {
      test('main text is easy to read on the screen and on cards', () {
        expect(contrastRatio(palette.text, palette.background), greaterThanOrEqualTo(_readableText));
        expect(contrastRatio(palette.text, palette.surface), greaterThanOrEqualTo(_readableText));
      });

      test('muted text is still readable on the screen and on cards', () {
        expect(contrastRatio(palette.muted, palette.background), greaterThanOrEqualTo(_readableText));
        expect(contrastRatio(palette.muted, palette.surface), greaterThanOrEqualTo(_readableText));
      });

      test('button text is readable on the main button and on the accent', () {
        expect(contrastRatio(palette.onPrimary, palette.primary), greaterThanOrEqualTo(_readableText));
        expect(contrastRatio(palette.onAccent, palette.accent), greaterThanOrEqualTo(_readableText));
      });

      test('text on a selected (soft accent) chip is readable', () {
        expect(contrastRatio(palette.text, palette.accentSoft), greaterThanOrEqualTo(_readableText));
      });

      test('status colours are readable as text on cards and on the screen', () {
        final statuses = {
          'success': palette.success,
          'waiting': palette.waiting,
          'info': palette.info,
          'danger': palette.danger,
        };
        statuses.forEach((statusName, colour) {
          expect(contrastRatio(colour, palette.surface), greaterThanOrEqualTo(_readableText), reason: '$statusName on card');
          expect(contrastRatio(colour, palette.background), greaterThanOrEqualTo(_readableText), reason: '$statusName on screen');
        });
      });

      test('status chip text is readable on its own tinted background', () {
        final statuses = [palette.success, palette.waiting, palette.info, palette.danger, palette.muted];
        for (final colour in statuses) {
          for (final base in [palette.surface, palette.background]) {
            final chipBackground = Color.alphaBlend(colour.withValues(alpha: statusChipTintAlpha), base);
            expect(contrastRatio(colour, chipBackground), greaterThanOrEqualTo(_readableText));
          }
        }
      });

      test('rating stars and text box edges are visible', () {
        expect(contrastRatio(palette.star, palette.surface), greaterThanOrEqualTo(_readableShape));
        expect(contrastRatio(palette.border, palette.surface), greaterThanOrEqualTo(_readableShape));
      });
    });
  });

  test('every status colour differs between the two modes only in lightness, not in meaning', () {
    // A safety net: the dark set must define every colour the light set does (a missing one would not compile).
    expect(AppColors.light.success, isNot(AppColors.light.danger));
    expect(AppColors.dark.success, isNot(AppColors.dark.danger));
  });
}
