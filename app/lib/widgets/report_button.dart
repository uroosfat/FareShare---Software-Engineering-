// The small "Report" button used next to a person on a trip (US11). It opens the report sheet.
import 'package:flutter/material.dart';

import 'report_sheet.dart';

class ReportButton extends StatelessWidget {
  const ReportButton({super.key, required this.tripId, required this.personId, required this.personName});

  final int tripId;
  final int personId;
  final String personName;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      icon: const Icon(Icons.flag_outlined, size: 18),
      label: const Text('Report'),
      onPressed: () => showReportSheet(context, tripId: tripId, personId: personId, personName: personName),
    );
  }
}
