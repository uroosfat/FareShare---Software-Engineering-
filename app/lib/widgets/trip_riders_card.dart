// The manager's list of accepted riders on a trip. Each rider has a Report button (US11).
import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../app_state.dart';
import '../rating_text.dart';
import '../theme/app_theme.dart';
import 'report_button.dart';

class TripRidersCard extends StatefulWidget {
  const TripRidersCard({super.key, required this.tripId});

  final int tripId;

  @override
  State<TripRidersCard> createState() => _TripRidersCardState();
}

class _TripRidersCardState extends State<TripRidersCard> {
  List<Map<String, dynamic>> _acceptedRiders = [];

  @override
  void initState() {
    super.initState();
    _loadRiders();
  }

  Future<void> _loadRiders() async {
    try {
      final rows = await api.get('/trips/${widget.tripId}/riders') as List;
      if (!mounted) return;
      setState(() => _acceptedRiders = rows.map((row) => Map<String, dynamic>.from((row as Map)['rider'] as Map)).toList());
    } on ApiException {
      // The list is a convenience; the rest of the screen still works without it.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_acceptedRiders.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.large, AppSpacing.small, AppSpacing.large, 0),
              child: Text('Riders on this trip', style: Theme.of(context).textTheme.titleMedium),
            ),
            for (final rider in _acceptedRiders)
              ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text('${rider['full_name']}'),
                subtitle: Text(ratingText(rider)),
                trailing: ReportButton(
                  tripId: widget.tripId,
                  personId: rider['user_id'] as int,
                  personName: '${rider['full_name']}',
                ),
              ),
          ],
        ),
      ),
    );
  }
}
