// Unit tests for the plain-words error messages. Run from the app folder:  flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:fareshare/api/friendly_error.dart';

void main() {
  test('no message shows an error code to the user', () {
    for (final code in [400, 401, 403, 404, 409, 422, 429, 500, 503, 418]) {
      expect(plainMessageForStatus(code), isNot(matches(RegExp(r'\d'))), reason: 'status $code');
    }
  });

  test('a server problem tells the user it is not their fault', () {
    expect(plainMessageForStatus(500), contains('not your fault'));
  });

  test('a field name becomes a readable label', () {
    expect(plainFieldMessage('cost_per_person', 'must be 0 or more'), 'Cost per person: must be 0 or more');
  });
}
