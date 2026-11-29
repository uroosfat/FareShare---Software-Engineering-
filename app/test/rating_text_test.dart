// Unit tests for how ratings are written (US19). Run from the app folder:  flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:fareshare/rating_text.dart';

void main() {
  test('someone nobody has rated is shown as New', () {
    expect(ratingText({'rating_average': null, 'rating_count': 0}), 'New');
  });

  test('the average shows one decimal and the count says ratings', () {
    expect(ratingText({'rating_average': 4.6, 'rating_count': 12}), '4.6 ★ (12 ratings)');
  });

  test('a whole-number average still shows one decimal', () {
    expect(ratingText({'rating_average': 5, 'rating_count': 3}), '5.0 ★ (3 ratings)');
  });

  test('one rating says rating, not ratings', () {
    expect(ratingText({'rating_average': 4.0, 'rating_count': 1}), '4.0 ★ (1 rating)');
  });

  test('a user without the rating fields is treated as New', () {
    expect(ratingText({'full_name': 'Old data'}), 'New');
  });
}
