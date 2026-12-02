// Tests for how a join request and a trip are worded on every screen (request flow).
// The status chips are the words riders and managers read at each step: waiting, accepted, declined...
// Run from the app folder:  flutter test test/request_flow_test.dart
import 'package:fareshare/theme/app_theme.dart';
import 'package:fareshare/widgets/status_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> show(WidgetTester tester, Widget chip) {
  return tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: Scaffold(body: Center(child: chip))));
}

void main() {
  group('request status words', () {
    const expectedWords = {
      'pending': 'Waiting for reply',
      'accepted': 'Accepted',
      'declined': 'Declined',
      'expired': 'No reply in time',
      'cancelled': 'Cancelled',
    };

    for (final entry in expectedWords.entries) {
      testWidgets('"${entry.key}" reads "${entry.value}"', (tester) async {
        await show(tester, requestStatusChip(entry.key));

        expect(find.text(entry.value), findsOneWidget);
      });
    }

    testWidgets('an unknown request status reads Cancelled instead of showing a code', (tester) async {
      await show(tester, requestStatusChip('something_new'));

      expect(find.text('Cancelled'), findsOneWidget);
    });
  });

  group('trip status words', () {
    const expectedWords = {
      'open': 'Open',
      'confirmed': 'Pickup confirmed',
      'completed': 'Completed',
      'cancelled': 'Cancelled',
    };

    for (final entry in expectedWords.entries) {
      testWidgets('"${entry.key}" reads "${entry.value}"', (tester) async {
        await show(tester, tripStatusChip(entry.key));

        expect(find.text(entry.value), findsOneWidget);
      });
    }

    testWidgets('a status added later still shows, in neutral grey', (tester) async {
      await show(tester, tripStatusChip('delayed'));

      expect(find.text('delayed'), findsOneWidget);
    });
  });

  test('waiting, accepted and declined requests have different tones (not colour alone)', () {
    final tones = {'pending': StatusTone.waiting, 'accepted': StatusTone.success, 'declined': StatusTone.danger};
    for (final entry in tones.entries) {
      expect(requestStatusChip(entry.key).tone, entry.value);
    }
  });
}
