// Widget tests for the Home filters (US12 direction, US13 hour range).
// The hour picker is tested on its own; the Home screen is checked for its direction buttons.
// (Search results need the server: manual tests.)
// Run from the app folder:  flutter test test/home_filters_test.dart
import 'package:fareshare/screens/home_screen.dart';
import 'package:fareshare/theme/app_theme.dart';
import 'package:fareshare/widgets/hour_range_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The hour picker wired up the way Home wires it: it keeps the chosen window itself.
class _PickerHarness extends StatefulWidget {
  const _PickerHarness({required this.start});
  final RangeValues start;

  @override
  State<_PickerHarness> createState() => _PickerHarnessState();
}

class _PickerHarnessState extends State<_PickerHarness> {
  late RangeValues _hours = widget.start;

  @override
  Widget build(BuildContext context) {
    return HourRangePicker(
      hours: _hours,
      onChanged: (values) => setState(() => _hours = values),
      onChangeEnd: (_) {},
    );
  }
}

Future<void> showPicker(WidgetTester tester, RangeValues start) {
  return tester.pumpWidget(MaterialApp(
    theme: buildAppTheme(),
    home: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: _PickerHarness(start: start))),
  ));
}

void main() {
  group('hour range picker', () {
    testWidgets('the whole day reads "Any time" and has no reset button', (tester) async {
      await showPicker(tester, wholeDay);

      expect(find.text('Leaves between'), findsOneWidget);
      expect(find.text('Any time'), findsOneWidget); // the label only
      expect(find.byType(TextButton), findsNothing);
    });

    testWidgets('a window reads "8 AM to 10 AM" and shows the Any time button', (tester) async {
      await showPicker(tester, const RangeValues(8, 10));

      expect(find.text('8 AM to 10 AM'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Any time'), findsOneWidget);
    });

    testWidgets('tapping Any time puts the slider back to the whole day', (tester) async {
      await showPicker(tester, const RangeValues(8, 10));

      await tester.tap(find.widgetWithText(TextButton, 'Any time'));
      await tester.pump();

      expect(find.text('8 AM to 10 AM'), findsNothing);
      expect(find.text('Any time'), findsOneWidget);
      expect(find.byType(TextButton), findsNothing);
      final slider = tester.widget<RangeSlider>(find.byType(RangeSlider));
      expect(slider.values, wholeDay);
    });

    testWidgets('the slider works in whole hours from 0 to 24', (tester) async {
      await showPicker(tester, wholeDay);

      final slider = tester.widget<RangeSlider>(find.byType(RangeSlider));
      expect(slider.min, 0);
      expect(slider.max, 24);
      expect(slider.divisions, 24);
    });
  });

  group('Home screen direction buttons', () {
    testWidgets('shows Any, To campus, From campus and Between campuses', (tester) async {
      await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: const Scaffold(body: HomeScreen())));
      await tester.pump();

      expect(find.text('Find a trip'), findsOneWidget);
      expect(find.text('Any'), findsOneWidget);
      expect(find.text('To campus'), findsOneWidget);
      expect(find.text('From campus'), findsOneWidget);
      expect(find.text('Between campuses'), findsOneWidget);
    });

    testWidgets('starts on Any and moves to To campus when tapped', (tester) async {
      await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: const Scaffold(body: HomeScreen())));
      await tester.pump();

      // The button's value type is TripDirection?, so find it by a test on the widget instead of by type.
      dynamic buttons() => tester.widget(find.byWidgetPredicate((widget) => widget is SegmentedButton));
      expect(buttons().selected, {null});

      await tester.tap(find.text('To campus'));
      await tester.pump();

      expect(buttons().selected.first.toString(), contains('toCampus'));
    });
  });
}
