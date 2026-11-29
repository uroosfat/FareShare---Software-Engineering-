// Pakistan time helpers for the app (T2). The server sends UTC; students read Pakistan time (UTC+5).
// Using one fixed offset (not the phone's timezone) keeps times correct even on a phone or emulator
// whose clock is set to another country.

const Duration pakistanOffset = Duration(hours: 5);

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _hoursOnClockFace = 12;

/// Converts a moment into a DateTime whose fields (hour, day, ...) read as Pakistan time.
DateTime toPakistanTime(DateTime moment) => moment.toUtc().add(pakistanOffset);

/// The server's ISO text (e.g. "2026-12-01T03:00:00+00:00") as Pakistan time.
DateTime parsePakistanTime(String isoText) => toPakistanTime(DateTime.parse(isoText));

/// "Tue 1 Dec, 8:00 AM" for a server time.
String formatPakistanTime(String isoText) {
  final time = parsePakistanTime(isoText);
  return '${_days[time.weekday - 1]} ${time.day} ${_months[time.month - 1]}, ${formatClock(time.hour, time.minute)}';
}

/// "8:05 AM" for an hour (0-23) and minute.
String formatClock(int hour, [int minute = 0]) {
  final clockHour = hour % _hoursOnClockFace == 0 ? _hoursOnClockFace : hour % _hoursOnClockFace;
  final minuteText = minute.toString().padLeft(2, '0');
  return '$clockHour:$minuteText ${hour >= _hoursOnClockFace && hour < 24 ? 'PM' : 'AM'}';
}

/// "8 AM", "12 PM", "12 AM" for an hour (0-24); used by the hourly time filter.
String formatHourLabel(int hour) {
  final onClock = hour % 24;
  final clockHour = onClock % _hoursOnClockFace == 0 ? _hoursOnClockFace : onClock % _hoursOnClockFace;
  return '$clockHour ${onClock >= _hoursOnClockFace ? 'PM' : 'AM'}';
}

/// The UTC moment that matches a Pakistan wall-clock time, for sending to the server.
DateTime pakistanToUtc(int year, int month, int day, int hour, [int minute = 0]) =>
    DateTime.utc(year, month, day, hour, minute).subtract(pakistanOffset);
