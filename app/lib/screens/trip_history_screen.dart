// US16: trips that are over (completed or cancelled), newest first, each with the user's role on it.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../api/api_client.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';
import '../utils.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_message.dart';
import '../widgets/route_label.dart';
import '../widgets/status_chip.dart';

/// The words shown for the user's role on a past trip, from the server's "manager" or "rider".
String historyRoleLabel(String role) => role == 'manager' ? 'Manager' : 'Rider';

class TripHistoryScreen extends StatefulWidget {
  const TripHistoryScreen({super.key});

  @override
  State<TripHistoryScreen> createState() => _TripHistoryScreenState();
}

class _TripHistoryScreenState extends State<TripHistoryScreen> {
  List<Map<String, dynamic>> _pastTrips = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final trips = await api.get('/trips/history') as List;
      if (!mounted) return;
      setState(() => _pastTrips = [for (final trip in trips) Map<String, dynamic>.from(trip as Map)]);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.large),
        child: ErrorMessage(message: _error!, onRetry: _loadHistory),
      );
    }
    if (_pastTrips.isEmpty) {
      return EmptyState(
        icon: Icons.history,
        message: 'No past trips yet.',
        hint: 'Trips you complete or cancel will appear here.',
        actionLabel: 'Find a trip',
        onAction: () => context.go('/home'),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadHistory,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.large),
        children: [for (final trip in _pastTrips) _PastTripCard(trip: trip)],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trip history')),
      body: _buildBody(),
    );
  }
}

/// One past trip: route, date, status and role. Tapping it opens the trip's details.
class _PastTripCard extends StatelessWidget {
  const _PastTripCard({required this.trip});

  final Map<String, dynamic> trip;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: () => context.push('/trip/${trip['trip_id']}'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.medium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RouteLabel(trip: trip),
              const SizedBox(height: AppSpacing.tight),
              Text(formatTime(trip['departure_time'] as String)),
              const SizedBox(height: AppSpacing.small),
              Wrap(
                spacing: AppSpacing.small,
                children: [
                  tripStatusChip(trip['status'] as String),
                  StatusChip(label: historyRoleLabel(trip['role'] as String)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
