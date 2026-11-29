// The places a student can pick from, so nobody has to remember or type a spelling.
// To add an area, add one line to [karachiAreas]; every screen that shows the list updates.
import '../config.dart';

/// Neighbourhoods students commonly travel from and to, in alphabetical order.
const List<String> karachiAreas = [
  'Bahadurabad',
  'Clifton',
  'DHA Phase 1',
  'DHA Phase 2',
  'DHA Phase 4',
  'DHA Phase 5',
  'DHA Phase 6',
  'DHA Phase 8',
  'Defence Morr',
  'Gulberg',
  'Gulistan-e-Jauhar',
  'Gulshan-e-Iqbal',
  'Gulshan-e-Maymar',
  'Johar Morr',
  'Kemari',
  'Korangi',
  'Landhi',
  'Malir',
  'Mehmoodabad',
  'Nazimabad',
  'North Karachi',
  'North Nazimabad',
  'PECHS',
  'Saddar',
  'Safoora Chowrangi',
  'Scheme 33',
  'Shahrah-e-Faisal',
  'Sohrab Goth',
  'Tariq Road',
  'University Road',
];

/// Every place offered in a picker: the two IBA campuses first (the most common end of a trip), then the areas.
List<String> get allPlaces => [...campuses, ...karachiAreas];

/// True when [place] is one of the IBA campuses.
bool isCampus(String place) => campuses.contains(place);
