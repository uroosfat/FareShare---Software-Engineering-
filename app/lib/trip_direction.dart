// Which way a trip runs (to campus, from campus, between the campuses), named in one place for every screen.
import 'constants/places.dart';

/// The three ways a trip can run. [apiValue] is the word the server uses; [label] is what the user reads.
enum TripDirection {
  toCampus('to_campus', 'To campus'),
  fromCampus('from_campus', 'From campus'),
  betweenCampuses('between_campuses', 'Between campuses');

  const TripDirection(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

/// The direction of a trip as sent by the server in its `direction` field.
/// Falls back to the trip's two ends when the field is missing (a server that does not send it yet),
/// so the app shows the right label either way.
TripDirection directionOfTrip(Map<String, dynamic> trip) {
  final serverDirection = trip['direction'];
  for (final direction in TripDirection.values) {
    if (direction.apiValue == serverDirection) return direction;
  }
  return directionFromEnds(trip['origin_area'] as String, trip['destination_area'] as String);
}

/// Works out the direction from the pickup and drop-off, the same rule the server uses.
TripDirection directionFromEnds(String originArea, String destinationArea) {
  if (isCampus(originArea) && isCampus(destinationArea)) return TripDirection.betweenCampuses;
  if (isCampus(destinationArea)) return TripDirection.toCampus;
  return TripDirection.fromCampus;
}

/// The words shown to the user for a direction, e.g. "To campus".
String directionLabel(TripDirection direction) => direction.label;
