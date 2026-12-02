// Widget tests for the shared widgets (US18): StatusChip, EmptyState, ErrorMessage, and the status wording helpers.
// Each one is built in the light AND the dark theme to prove neither throws an error.
// Run from the app folder:  flutter test test/shared_widgets_test.dart
import 'package:fareshare/theme/app_colors.dart';
import 'package:fareshare/theme/app_theme.dart';
import 'package:fareshare/widgets/empty_state.dart';
import 'package:fareshare/widgets/error_message.dart';
import 'package:fareshare/widgets/status_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final Map<String, ThemeData> themes = {
  'light': buildAppTheme(AppColors.light),
  'dark': buildAppTheme(AppColors.dark),
};

Future<void> show(WidgetTester tester, ThemeData theme, Widget child) {
  return tester.pumpWidget(MaterialApp(theme: theme, home: Scaffold(body: child)));
}

void main() {
  for (final entry in themes.entries) {
    group('in the ${entry.key} theme', () {
      testWidgets('every StatusChip tone builds with its label', (tester) async {
        await show(
          tester,
          entry.value,
          Column(children: [for (final tone in StatusTone.values) StatusChip(label: tone.name, tone: tone)]),
        );

        expect(tester.takeException(), isNull);
        for (final tone in StatusTone.values) {
          expect(find.text(tone.name), findsOneWidget);
        }
      });

      testWidgets('EmptyState shows the message, the hint and the action', (tester) async {
        var tapped = false;
        await show(
          tester,
          entry.value,
          EmptyState(
            message: 'No trips match your filters.',
            hint: 'Try a wider time range.',
            actionLabel: 'Post a trip',
            onAction: () => tapped = true,
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('No trips match your filters.'), findsOneWidget);
        expect(find.text('Try a wider time range.'), findsOneWidget);
        await tester.tap(find.text('Post a trip'));
        expect(tapped, isTrue);
      });

      testWidgets('ErrorMessage shows the plain message and Try again calls onRetry', (tester) async {
        var retried = 0;
        await show(tester, entry.value, ErrorMessage(message: 'Could not reach the server.', onRetry: () => retried++));

        expect(tester.takeException(), isNull);
        expect(find.text('Could not reach the server.'), findsOneWidget);
        await tester.tap(find.text('Try again'));
        expect(retried, 1);
      });
    });
  }

  testWidgets('EmptyState shows no button when there is no action', (tester) async {
    await show(tester, themes['light']!, const EmptyState(message: 'Nothing here.'));

    expect(find.byType(OutlinedButton), findsNothing);
  });

  testWidgets('ErrorMessage shows no Try again button when there is no retry', (tester) async {
    await show(tester, themes['light']!, const ErrorMessage(message: 'Something went wrong.'));

    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('a StatusChip carries an icon as well as colour', (tester) async {
    await show(tester, themes['light']!, const StatusChip(label: 'Accepted', tone: StatusTone.success));

    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
  });
}
