import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../api/api_client.dart';
import '../utils.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/empty_state.dart';
import '../widgets/trip_card.dart';

class MyTripsScreen extends StatefulWidget {
  const MyTripsScreen({super.key});

  @override
  State<MyTripsScreen> createState() => _MyTripsScreenState();
}

class _MyTripsScreenState extends State<MyTripsScreen> {
  List<dynamic> _managing = [];
  List<dynamic> _joined = [];
  Set<int> _tripsToRate = {}; // completed trips where I still have someone to rate (US19)
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await api.get('/trips/mine') as Map;
      final tripsToRate = await _loadTripsToRate();
      if (!mounted) return; // the screen may have closed while we waited
      setState(() {
        _managing = res['managing'] as List;
        _joined = res['joined'] as List;
        _tripsToRate = tripsToRate;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// The ids of completed trips with people left to rate. If this lookup fails the list is simply
  /// empty: a problem with ratings must not stop My trips from loading.
  Future<Set<int>> _loadTripsToRate() async {
    try {
      final pending = await api.get('/ratings/pending') as List;
      return {for (final trip in pending) (trip as Map)['trip_id'] as int};
    } on ApiException {
      return {};
    }
  }

  /// The "Rate" button shown on a trip card until everyone on that trip has been rated.
  Widget _rateButton(int tripId) => AppButton(
        label: 'Rate people',
        icon: Icons.star_outline,
        onPressed: () async {
          await context.push('/rate-trip/$tripId');
          if (mounted) _load();
        },
      );

  @override
  Widget build(BuildContext context) {
    final empty = _managing.isEmpty && _joined.isEmpty;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final changed = await context.push<bool>('/post-trip');
          if (changed == true) _load();
        },
        icon: const Icon(Icons.add),
        label: const Text('Post trip'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.huge, AppSpacing.huge, AppSpacing.huge, 90),
          children: [
            Text('My trips', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.medium),
            AppButton(
              label: 'Trip history',
              icon: Icons.history,
              kind: AppButtonKind.secondary,
              onPressed: () => context.push('/history'),
              expandToFullWidth: true,
            ),
            const SizedBox(height: AppSpacing.medium),
            if (_loading) const LinearProgressIndicator(),
            if (_error != null) errorText(context, _error!),
            if (!_loading && _error == null && empty)
              const EmptyState(
                message: 'No trips yet.',
                hint: 'Post a trip, or find one on Home.',
                icon: Icons.directions_car_outlined,
              ),
            for (final t in _managing)
              TripCard(
                trip: t as Map<String, dynamic>,
                tags: ['Manager', capitalize(t['status'] as String)],
                onTap: () async {
                  await context.push('/trip/${t['trip_id']}');
                  if (mounted) _load();
                },
                actions: [
                  Text('${t['pending_requests']} pending · ${t['accepted_riders']} accepted'),
                  if (t['status'] == 'open')
                    AppButton(
                      label: 'Edit',
                      kind: AppButtonKind.secondary,
                      onPressed: () async {
                        final changed = await context.push<bool>('/post-trip', extra: t);
                        if (changed == true) _load();
                      },
                    ),
                  if (t['status'] == 'open' && (t['accepted_riders'] as int) > 0)
                    AppButton(
                      label: 'Confirm pickup',
                      onPressed: () async {
                        final changed = await context.push<bool>('/confirm-trip/${t['trip_id']}');
                        if (changed == true) _load();
                      },
                    ),
                  if (t['status'] == 'confirmed')
                    AppButton(
                      label: 'Mark completed',
                      onPressed: () async {
                        final changed = await context.push<bool>('/complete-trip/${t['trip_id']}');
                        if (changed == true) _load();
                      },
                    ),
                  if ((t['pending_requests'] as int) > 0 && t['status'] == 'open')
                    AppButton(label: 'View requests', onPressed: () => context.go('/requests')),
                  if (_tripsToRate.contains(t['trip_id'])) _rateButton(t['trip_id'] as int),
                ],
              ),
            for (final t in _joined)
              TripCard(
                trip: t as Map<String, dynamic>,
                tags: ['Rider', capitalize(((t['my_request'] as Map?)?['status'] ?? 'pending') as String)],
                actions: [if (_tripsToRate.contains(t['trip_id'])) _rateButton(t['trip_id'] as int)],
                onTap: () async {
                  await context.push('/trip/${t['trip_id']}');
                  if (mounted) _load();
                },
              ),
          ],
        ),
      ),
    );
  }
}
