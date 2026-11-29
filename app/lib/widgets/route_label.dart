// A trip's route written the same way on every screen: "Clifton → IBA City Campus" plus a direction chip.
import 'package:flutter/material.dart';

import '../constants/places.dart';
import '../trip_direction.dart';
import 'status_chip.dart';

class RouteLabel extends StatelessWidget {
  const RouteLabel({super.key, required this.trip, this.textStyle});

  /// The trip as the server sends it; only `origin_area`, `destination_area` and `direction` are read.
  final Map<String, dynamic> trip;

  /// Text style for the route line; defaults to the theme's titleMedium so cards and lists match.
  final TextStyle? textStyle;

  static const double _campusIconSize = 18;
  static const double _gapBelowRoute = 4;

  @override
  Widget build(BuildContext context) {
    final originArea = trip['origin_area'] as String;
    final destinationArea = trip['destination_area'] as String;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            style: textStyle ?? Theme.of(context).textTheme.titleMedium,
            children: [_place(originArea), const TextSpan(text: '  →  '), _place(destinationArea)],
          ),
        ),
        const SizedBox(height: _gapBelowRoute),
        StatusChip(label: directionLabel(directionOfTrip(trip)), tone: StatusTone.info),
      ],
    );
  }

  /// A campus end gets a school icon and bold text, so the IBA end of the trip stands out at a glance.
  InlineSpan _place(String place) {
    if (!isCampus(place)) return TextSpan(text: place);
    return TextSpan(children: [
      const WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Padding(
          padding: EdgeInsets.only(right: 4),
          child: Icon(Icons.school_outlined, size: _campusIconSize),
        ),
      ),
      TextSpan(text: place, style: const TextStyle(fontWeight: FontWeight.bold)),
    ]);
  }
}
