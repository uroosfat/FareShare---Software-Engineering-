// Tests for rating (US19): the star control that the Rating screen uses, and how the screen looks
// when the server cannot be reached. (Sending ratings needs the server: manual tests.)
// Run from the app folder:  flutter test test/rating_screen_test.dart
import 'package:fareshare/screens/rating_screen.dart';
import 'package:fareshare/theme/app_theme.dart';
import 'package:fareshare/widgets/error_message.dart';
import 'package:fareshare/widgets/star_rating.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Shows a star row that remembers the tapped number, like the Rating screen does.
class _StarsHarness extends StatefulWidget {
  const _StarsHarness({required this.onChosen});
  final ValueChanged<int> onChosen;

  @override
  State<_StarsHarness> createState() => _StarsHarnessState();
}

class _StarsHarnessState extends State<_StarsHarness> {
  int _stars = 0;

  @override
  Widget build(BuildContext context) {
    return StarRating(
      stars: _stars,
      onChanged: (chosen) {
        setState(() => _stars = chosen);
        widget.onChosen(chosen);
      },
    );
  }
}

Future<void> show(WidgetTester tester, Widget child) {
  return tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: Scaffold(body: Center(child: child))));
}

int filledStars(WidgetTester tester) => find.byIcon(Icons.star).evaluate().length;

void main() {
  testWidgets('shows five empty stars when nothing is rated', (tester) async {
    await show(tester, const StarRating(stars: 0));

    expect(find.byIcon(Icons.star_border), findsNWidgets(5));
    expect(find.byIcon(Icons.star), findsNothing);
  });

  testWidgets('tapping the fourth star gives 4 and fills four stars', (tester) async {
    int? chosen;
    await show(tester, _StarsHarness(onChosen: (stars) => chosen = stars));

    await tester.tap(find.byTooltip('4 stars'));
    await tester.pump();

    expect(chosen, 4);
    expect(filledStars(tester), 4);
    expect(find.byIcon(Icons.star_border), findsOneWidget);
  });

  testWidgets('tapping a lower star afterwards changes the rating', (tester) async {
    await show(tester, _StarsHarness(onChosen: (_) {}));

    await tester.tap(find.byTooltip('5 stars'));
    await tester.pump();
    await tester.tap(find.byTooltip('2 stars'));
    await tester.pump();

    expect(filledStars(tester), 2);
  });

  testWidgets('the first star is named "1 star" for screen readers', (tester) async {
    await show(tester, const StarRating(stars: 0));

    expect(find.byTooltip('1 star'), findsOneWidget);
    expect(find.byTooltip('2 stars'), findsOneWidget);
  });

  testWidgets('without onChanged the stars are read only', (tester) async {
    await show(tester, const StarRating(stars: 3));

    final buttons = tester.widgetList<IconButton>(find.byType(IconButton));
    expect(buttons.length, 5);
    expect(buttons.every((button) => button.onPressed == null), isTrue);
    expect(filledStars(tester), 3);
  });

  testWidgets('the Rating screen has its title and, with no server, a plain error and no Send button', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: const RatingScreen(tripId: 1)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Rate your trip'), findsOneWidget);
    expect(find.byType(ErrorMessage), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.textContaining('Send ratings'), findsNothing); // nobody to rate, so nothing to send
  });
}
