// Shows where a trip is: what is done, what is happening now, what comes next.
// The same bar is used on every screen that shows a trip, so the user never has to guess the status.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// The steps every trip goes through, in order.
const List<String> tripSteps = ['Posted', 'Riders joined', 'Pickup confirmed', 'Completed'];

/// Works out which step a trip is on from its status and how many riders it has accepted.
int tripStepIndex({required String status, required int acceptedRiders}) {
  if (status == 'completed') return 3;
  if (status == 'confirmed') return 2;
  return acceptedRiders > 0 ? 1 : 0; // an 'open' trip
}

class TripProgressBar extends StatelessWidget {
  const TripProgressBar({super.key, required this.currentStep, this.steps = tripSteps});

  /// Index into [steps] of the step happening now.
  final int currentStep;
  final List<String> steps;

  /// Builds the bar straight from a trip map as sent by the server.
  factory TripProgressBar.forTrip(Map<String, dynamic> trip) => TripProgressBar(
        currentStep: tripStepIndex(
          status: trip['status'] as String,
          acceptedRiders: (trip['accepted_riders'] as int?) ?? 0,
        ),
      );

  bool get _isFinished => currentStep >= steps.length - 1;

  @override
  Widget build(BuildContext context) {
    final nowText = steps[currentStep];
    final nextText = _isFinished ? 'All done' : steps[currentStep + 1];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [for (var i = 0; i < steps.length; i++) Expanded(child: _buildStep(context, i))]),
        const SizedBox(height: AppSpacing.small),
        Text('Now: $nowText  ·  Next: $nextText', style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  Widget _buildStep(BuildContext context, int index) {
    final isDone = index < currentStep || (_isFinished && index == currentStep);
    final isNow = index == currentStep && !isDone;
    final colors = context.statusColors;
    final color = isDone ? colors.success : (isNow ? colors.info : colors.muted);
    return Column(
      children: [
        Row(children: [
          Expanded(child: _line(index == 0 ? null : (index <= currentStep ? colors.success : colors.muted))),
          Icon(isDone ? Icons.check_circle : (isNow ? Icons.radio_button_checked : Icons.radio_button_unchecked),
              color: color, size: 22),
          Expanded(child: _line(index == steps.length - 1 ? null : (index < currentStep ? colors.success : colors.muted))),
        ]),
        const SizedBox(height: AppSpacing.tight),
        Text(
          steps[index],
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: color, fontWeight: isNow ? FontWeight.bold : FontWeight.normal),
        ),
      ],
    );
  }

  /// A thin line joining two steps; null colour means "no line" (the first and last step have one side only).
  Widget _line(Color? color) =>
      Container(height: 2, color: color == null ? Colors.transparent : color.withValues(alpha: 0.6));
}
