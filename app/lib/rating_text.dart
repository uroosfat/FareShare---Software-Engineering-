// How a person's rating is written everywhere in the app, so every screen reads the same.

/// "4.6 ★ (12 ratings)" for someone with ratings, "New" for someone nobody has rated yet.
/// [person] is a user map from the API with 'rating_average' and 'rating_count'.
String ratingText(Map person) {
  final ratingCount = (person['rating_count'] as int?) ?? 0;
  if (ratingCount == 0) return 'New';
  final average = (person['rating_average'] as num).toStringAsFixed(1);
  final noun = ratingCount == 1 ? 'rating' : 'ratings';
  return '$average ★ ($ratingCount $noun)';
}
