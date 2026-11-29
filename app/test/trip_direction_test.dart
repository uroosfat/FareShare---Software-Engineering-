// Unit tests for trip directions (US12). Run from the app folder:  flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:fareshare/trip_direction.dart';

const cityCampus = 'IBA City Campus';
const mainCampus = 'IBA Main Campus';

Map<String, dynamic> tripFrom(String origin, String destination, [String? direction]) => {
      'origin_area': origin,
      'destination_area': destination,
      'direction': ?direction,
    };

void main() {
  test('the direction sent by the server is used as it is', () {
    expect(directionOfTrip(tripFrom('Clifton', cityCampus, 'to_campus')), TripDirection.toCampus);
    expect(directionOfTrip(tripFrom(mainCampus, 'Clifton', 'from_campus')), TripDirection.fromCampus);
    expect(directionOfTrip(tripFrom(mainCampus, cityCampus, 'between_campuses')), TripDirection.betweenCampuses);
  });

  test('without a direction field, the ends decide, for both campuses', () {
    for (final campus in [cityCampus, mainCampus]) {
      expect(directionOfTrip(tripFrom('Clifton', campus)), TripDirection.toCampus);
      expect(directionOfTrip(tripFrom(campus, 'Clifton')), TripDirection.fromCampus);
    }
    expect(directionOfTrip(tripFrom(cityCampus, mainCampus)), TripDirection.betweenCampuses);
    expect(directionOfTrip(tripFrom(mainCampus, cityCampus)), TripDirection.betweenCampuses);
  });

  test('an unknown direction word falls back to the ends', () {
    expect(directionOfTrip(tripFrom(cityCampus, 'Saddar', 'sideways')), TripDirection.fromCampus);
  });

  test('labels are plain words', () {
    expect(directionLabel(TripDirection.toCampus), 'To campus');
    expect(directionLabel(TripDirection.fromCampus), 'From campus');
    expect(directionLabel(TripDirection.betweenCampuses), 'Between campuses');
  });

  test('api values match the words the server uses', () {
    expect(TripDirection.values.map((d) => d.apiValue).toList(), ['to_campus', 'from_campus', 'between_campuses']);
  });
}
