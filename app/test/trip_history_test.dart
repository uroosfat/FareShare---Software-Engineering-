// Unit tests for the trip History screen (US16). Run from the app folder:  flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:fareshare/screens/trip_history_screen.dart';

void main() {
  test('the role on a past trip is shown in plain words', () {
    expect(historyRoleLabel('manager'), 'Manager');
    expect(historyRoleLabel('rider'), 'Rider');
  });
}
