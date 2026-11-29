// Opens the rating screen at the right moments (after a trip is completed, after a rider confirms).
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'api/api_client.dart';
import 'app_state.dart';

/// Opens the rating screen for [tripId], but only if there is someone to rate right now.
/// A failure here is ignored on purpose: rating is optional and must never block finishing a trip.
Future<void> offerRatings(BuildContext context, int tripId) async {
  try {
    final peopleToRate = await api.get('/trips/$tripId/ratings/pending') as List;
    if (peopleToRate.isEmpty || !context.mounted) return;
    await context.push('/rate-trip/$tripId');
  } on ApiException {
    // Nothing to do: the user can still rate later from My trips.
  }
}
