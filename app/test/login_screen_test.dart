// Widget tests for the Login screen: what it shows, and what happens when the fields are empty.
// (A wrong password needs the live server, so that case is in the manual tests.)
// Run from the app folder:  flutter test test/login_screen_test.dart
import 'package:fareshare/screens/login_screen.dart';
import 'package:fareshare/theme/app_theme.dart';
import 'package:fareshare/widgets/error_message.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> showLogin(WidgetTester tester) {
  return tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: const LoginScreen()));
}

void main() {
  testWidgets('shows the welcome text, both fields and the buttons', (tester) async {
    await showLogin(tester);

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'IBA email'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Password'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Sign up'), findsOneWidget);
  });

  testWidgets('the password field hides what is typed', (tester) async {
    await showLogin(tester);

    final password = tester.widget<TextField>(find.widgetWithText(TextField, 'Password'));
    expect(password.obscureText, isTrue);
  });

  testWidgets('no error and no spinner show before anything is tapped', (tester) async {
    await showLogin(tester);

    expect(find.byType(ErrorMessage), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('empty fields show the shared error box with a plain message', (tester) async {
    await showLogin(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pump();

    expect(find.byType(ErrorMessage), findsOneWidget);
    expect(find.text('Enter your email and password.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing); // nothing was sent
  });

  testWidgets('an email without a password still asks for both', (tester) async {
    await showLogin(tester);

    await tester.enterText(find.widgetWithText(TextField, 'IBA email'), 'someone@khi.iba.edu.pk');
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pump();

    expect(find.text('Enter your email and password.'), findsOneWidget);
  });
}
