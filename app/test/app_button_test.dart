// Widget tests for AppButton (US18): label, disabled, spinner while loading, ignores taps while loading, kinds.
// Run from the app folder:  flutter test test/app_button_test.dart
import 'package:fareshare/theme/app_theme.dart';
import 'package:fareshare/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Shows [button] on a plain screen with the app's real theme.
Future<void> showButton(WidgetTester tester, Widget button) {
  return tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: Scaffold(body: Center(child: button))));
}

void main() {
  testWidgets('shows its label and calls onPressed once per tap', (tester) async {
    var taps = 0;
    await showButton(tester, AppButton(label: 'Save', onPressed: () => taps++));

    expect(find.text('Save'), findsOneWidget);
    await tester.tap(find.text('Save'));
    expect(taps, 1);
  });

  testWidgets('is disabled when onPressed is null', (tester) async {
    await showButton(tester, const AppButton(label: 'Save', onPressed: null));

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('shows a spinner and the loading text while loading', (tester) async {
    await showButton(
      tester,
      AppButton(label: 'Send', loadingLabel: 'Sending...', isLoading: true, onPressed: () {}),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Sending...'), findsOneWidget);
    expect(find.text('Send'), findsNothing);
  });

  testWidgets('falls back to the normal label while loading when there is no loading text', (tester) async {
    await showButton(tester, AppButton(label: 'Send', isLoading: true, onPressed: () {}));

    expect(find.text('Send'), findsOneWidget);
  });

  testWidgets('ignores taps while loading (no double send)', (tester) async {
    var taps = 0;
    await showButton(tester, AppButton(label: 'Send', isLoading: true, onPressed: () => taps++));

    await tester.tap(find.byType(FilledButton), warnIfMissed: false);
    expect(taps, 0);
  });

  testWidgets('shows no spinner when it is not loading', (tester) async {
    await showButton(tester, AppButton(label: 'Send', onPressed: () {}));

    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('secondary is an outlined button, primary and danger are filled', (tester) async {
    await showButton(tester, AppButton(label: 'Back', kind: AppButtonKind.secondary, onPressed: () {}));
    expect(find.byType(OutlinedButton), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);

    await showButton(tester, AppButton(label: 'Cancel trip', kind: AppButtonKind.danger, onPressed: () {}));
    expect(find.byType(FilledButton), findsOneWidget);

    await showButton(tester, AppButton(label: 'Post', onPressed: () {}));
    expect(find.byType(FilledButton), findsOneWidget);
  });

  testWidgets('danger uses the theme error colour so costly actions look different', (tester) async {
    await showButton(tester, AppButton(label: 'Cancel trip', kind: AppButtonKind.danger, onPressed: () {}));

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    final background = button.style!.backgroundColor!.resolve(<WidgetState>{});
    expect(background, buildAppTheme().colorScheme.error);
  });

  testWidgets('shows its icon and can stretch to full width', (tester) async {
    await showButton(
      tester,
      AppButton(label: 'Search', icon: Icons.search, expandToFullWidth: true, onPressed: () {}),
    );

    expect(find.byIcon(Icons.search), findsOneWidget);
    final width = tester.getSize(find.byType(AppButton)).width;
    expect(width, tester.getSize(find.byType(Scaffold)).width);
  });
}
