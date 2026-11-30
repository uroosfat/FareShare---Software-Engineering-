// Unit tests for the password rule (US10). Run from the app folder:  flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:fareshare/password_rule.dart';

void main() {
  test('a password of 8 characters with a number is accepted', () {
    expect(passwordRuleProblem('abcdefg1'), isNull);
  });

  test('a short password is refused', () {
    expect(passwordRuleProblem('abc1'), isNotNull);
  });

  test('a password without a number is refused', () {
    expect(passwordRuleProblem('abcdefghij'), isNotNull);
  });
}
