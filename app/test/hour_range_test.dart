// Unit tests for the hourly time filter label (US13). Run from the app folder:  flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:fareshare/widgets/hour_range_picker.dart';

void main() {
  test('the whole day reads as "Any time"', () {
    expect(hourRangeLabel(0, 24), 'Any time');
  });

  test('a window reads as start to end in 12-hour time', () {
    expect(hourRangeLabel(8, 10), '8 AM to 10 AM');
    expect(hourRangeLabel(13, 17), '1 PM to 5 PM');
  });

  test('noon and midnight use the right words', () {
    expect(hourRangeLabel(0, 12), '12 AM to 12 PM');
    expect(hourRangeLabel(12, 24), '12 PM to 12 AM');
  });
}
