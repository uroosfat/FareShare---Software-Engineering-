// Unit tests for the Pakistan time helpers (T2). Run from the app folder:  flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:fareshare/pakistan_time.dart';

void main() {
  test('server UTC time is shown as Pakistan time (UTC+5)', () {
    expect(formatPakistanTime('2026-12-01T03:00:00+00:00'), 'Tue 1 Dec, 8:00 AM');
  });

  test('a late UTC evening moves to the next Pakistan day', () {
    expect(formatPakistanTime('2026-12-01T20:30:00+00:00'), 'Wed 2 Dec, 1:30 AM');
  });

  test('clock text uses 12 for midnight and noon', () {
    expect(formatClock(0), '12:00 AM');
    expect(formatClock(12, 5), '12:05 PM');
    expect(formatClock(17, 45), '5:45 PM');
  });

  test('hour labels cover the whole day, with 24 meaning the next midnight', () {
    expect(formatHourLabel(0), '12 AM');
    expect(formatHourLabel(8), '8 AM');
    expect(formatHourLabel(12), '12 PM');
    expect(formatHourLabel(17), '5 PM');
    expect(formatHourLabel(24), '12 AM');
  });

  test('a Pakistan wall-clock time converts back to the matching UTC moment', () {
    expect(pakistanToUtc(2026, 12, 1, 8), DateTime.utc(2026, 12, 1, 3));
    expect(pakistanToUtc(2026, 12, 1, 2), DateTime.utc(2026, 11, 30, 21));
  });
}
