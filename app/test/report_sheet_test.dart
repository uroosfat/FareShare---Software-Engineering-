// Widget tests for the Report sheet (US11): a reason is required, the note limit is enforced,
// and a confirmation step shows before anything is sent. (Sending needs the server: manual tests.)
// Run from the app folder:  flutter test test/report_sheet_test.dart
import 'package:fareshare/constants/report_reasons.dart';
import 'package:fareshare/theme/app_theme.dart';
import 'package:fareshare/widgets/report_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Shows a Report button for "Sara" and opens the sheet, on a tall screen so nothing is cut off.
Future<void> openSheet(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(MaterialApp(
    theme: buildAppTheme(),
    home: const Scaffold(body: Center(child: ReportButton(tripId: 7, personId: 3, personName: 'Sara'))),
  ));
  await tester.tap(find.text('Report'));
  await tester.pumpAndSettle();
}

FilledButton continueButton(WidgetTester tester) =>
    tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'));

void main() {
  testWidgets('opens with the person name and every reason', (tester) async {
    await openSheet(tester);

    expect(find.text('Report Sara'), findsOneWidget);
    for (final reason in reportReasons) {
      expect(find.text(reason), findsOneWidget);
    }
  });

  testWidgets('Continue is disabled until a reason is chosen', (tester) async {
    await openSheet(tester);
    expect(continueButton(tester).onPressed, isNull);

    await tester.tap(find.text(reportReasons.first));
    await tester.pump();

    expect(continueButton(tester).onPressed, isNotNull);
  });

  testWidgets('the note stops at the 300-character limit', (tester) async {
    await openSheet(tester);

    await tester.enterText(find.byType(TextField), 'a' * (maxReportNoteLength + 50));
    await tester.pump();

    final note = tester.widget<TextField>(find.byType(TextField));
    expect(note.controller!.text.length, maxReportNoteLength);
    expect(find.text('$maxReportNoteLength/$maxReportNoteLength'), findsOneWidget);
  });

  testWidgets('Continue shows a confirmation with the person and the reason before anything is sent', (tester) async {
    await openSheet(tester);

    await tester.tap(find.text(reportReasons[2]));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pump();

    expect(find.text('Send this report?'), findsOneWidget);
    expect(find.text('About: Sara'), findsOneWidget);
    expect(find.text('Reason: ${reportReasons[2]}'), findsOneWidget);
    expect(find.text('Send report'), findsOneWidget);
  });

  testWidgets('Go back returns to the form with the reason still chosen', (tester) async {
    await openSheet(tester);

    await tester.tap(find.text(reportReasons.first));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pump();
    await tester.tap(find.text('Go back'));
    await tester.pump();

    expect(find.text('Report Sara'), findsOneWidget);
    expect(continueButton(tester).onPressed, isNotNull);
  });

  test('the app reason list has the five reasons the server accepts', () {
    expect(reportReasons.length, 5);
    expect(reportReasons.last, 'Other');
    expect(maxReportNoteLength, 300);
  });
}
