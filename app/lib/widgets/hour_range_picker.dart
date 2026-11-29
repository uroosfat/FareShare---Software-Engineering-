// A two-handle slider for choosing a time window by the hour (Pakistan time), e.g. "8 AM to 10 AM".
// It replaces the vague Morning / Afternoon / Evening choice, because everyone means something different by those words.
import 'package:flutter/material.dart';

import '../pakistan_time.dart';
import '../theme/app_theme.dart';

const int firstHourOfDay = 0;
const int lastHourOfDay = 24; // 24 = the end of the day (midnight)

/// The window that means "no time limit".
const RangeValues wholeDay = RangeValues(0, 24);

/// The window as words: "Any time" for the whole day, otherwise "8 AM to 10 AM".
/// The start hour is included and the end hour is not, so "8 AM to 10 AM" means trips leaving from 8:00 to 9:59.
String hourRangeLabel(int fromHour, int toHour) {
  if (fromHour == firstHourOfDay && toHour == lastHourOfDay) return 'Any time';
  return '${formatHourLabel(fromHour)} to ${formatHourLabel(toHour)}';
}

class HourRangePicker extends StatelessWidget {
  const HourRangePicker({
    super.key,
    required this.hours,
    required this.onChanged,
    required this.onChangeEnd,
  });

  /// The chosen window; the slider values are whole hours from 0 to 24.
  final RangeValues hours;

  /// Called while the handles move, so the label updates live.
  final ValueChanged<RangeValues> onChanged;

  /// Called when the finger lifts, so the trip search runs once, not on every pixel.
  final ValueChanged<RangeValues> onChangeEnd;

  bool get _isWholeDay => hours.start == wholeDay.start && hours.end == wholeDay.end;

  @override
  Widget build(BuildContext context) {
    final fromHour = hours.start.round();
    final toHour = hours.end.round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.schedule, size: 20),
            const SizedBox(width: AppSpacing.small),
            Text('Leaves between', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(width: AppSpacing.small),
            Text(hourRangeLabel(fromHour, toHour),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
            const Spacer(),
            if (!_isWholeDay)
              TextButton(
                onPressed: () {
                  onChanged(wholeDay);
                  onChangeEnd(wholeDay);
                },
                child: const Text('Any time'),
              ),
          ],
        ),
        RangeSlider(
          values: hours,
          min: firstHourOfDay.toDouble(),
          max: lastHourOfDay.toDouble(),
          divisions: lastHourOfDay - firstHourOfDay,
          labels: RangeLabels(formatHourLabel(fromHour), formatHourLabel(toHour)),
          onChanged: onChanged,
          onChangeEnd: onChangeEnd,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('12 AM', style: Theme.of(context).textTheme.bodySmall),
            Text('12 PM', style: Theme.of(context).textTheme.bodySmall),
            Text('12 AM', style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ],
    );
  }
}
