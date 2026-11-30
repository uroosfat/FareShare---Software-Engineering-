// US11: the sheet that opens from a "Report" button. Step 1 picks a reason and adds an optional note,
// step 2 says what will happen before anything is sent (a report is hard to take back), then a thank-you.
import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../app_state.dart';
import '../constants/report_reasons.dart';
import '../theme/app_theme.dart';
import '../utils.dart';
import 'app_button.dart';
import 'error_message.dart';

/// Opens the report sheet about [personName] (user id [personId]) for the trip [tripId].
Future<void> showReportSheet(
  BuildContext context, {
  required int tripId,
  required int personId,
  required String personName,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true, // lets the sheet rise above the keyboard
    showDragHandle: true,
    builder: (_) => _ReportSheet(tripId: tripId, personId: personId, personName: personName),
  );
}

class _ReportSheet extends StatefulWidget {
  const _ReportSheet({required this.tripId, required this.personId, required this.personName});

  final int tripId;
  final int personId;
  final String personName;

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  final TextEditingController _noteController = TextEditingController();
  String? _chosenReason;
  bool _isConfirming = false; // false = step 1 (the form), true = step 2 (the confirmation)
  bool _isSending = false;
  String? _errorMessage;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _sendReport() async {
    setState(() {
      _isSending = true;
      _errorMessage = null;
    });
    try {
      await api.post('/trips/${widget.tripId}/reports', {
        'reported_user_id': widget.personId,
        'reason': _chosenReason,
        'note': _noteController.text,
      });
      if (!mounted) return;
      Navigator.of(context).pop();
      snack(context, 'Thank you. Your report was sent to the FareShare team.');
    } on ApiException catch (problem) {
      if (mounted) {
        setState(() {
          _errorMessage = problem.message;
          _isConfirming = false; // back to the form so they can fix it
        });
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Widget _formStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Report ${widget.personName}', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpacing.tight),
        const Text('What went wrong?'),
        const SizedBox(height: AppSpacing.small),
        Wrap(
          spacing: AppSpacing.small,
          children: [
            for (final reason in reportReasons)
              ChoiceChip(
                label: Text(reason),
                selected: _chosenReason == reason,
                onSelected: (_) => setState(() => _chosenReason = reason),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.large),
        TextField(
          controller: _noteController,
          maxLength: maxReportNoteLength, // shows the "0/300" counter
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Anything else we should know? (optional)',
            alignLabelWithHint: true,
          ),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: AppSpacing.small),
          ErrorMessage(message: _errorMessage!),
        ],
        const SizedBox(height: AppSpacing.medium),
        AppButton(
          label: 'Continue',
          expandToFullWidth: true,
          onPressed: _chosenReason == null ? null : () => setState(() => _isConfirming = true),
        ),
      ],
    );
  }

  /// Says in plain words what will happen, so nobody sends a report by accident.
  Widget _confirmStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Send this report?', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpacing.small),
        Text('About: ${widget.personName}'),
        Text('Reason: $_chosenReason'),
        const SizedBox(height: AppSpacing.medium),
        const Text(
          'The FareShare team will read it and look into it. '
          'The person you report will not be told who reported them. '
          'You cannot send a second report about them for this trip.',
        ),
        const SizedBox(height: AppSpacing.large),
        AppButton(
          label: 'Send report',
          kind: AppButtonKind.danger,
          isLoading: _isSending,
          loadingLabel: 'Sending...',
          expandToFullWidth: true,
          onPressed: _sendReport,
        ),
        const SizedBox(height: AppSpacing.small),
        AppButton(
          label: 'Go back',
          kind: AppButtonKind.secondary,
          expandToFullWidth: true,
          onPressed: _isSending ? null : () => setState(() => _isConfirming = false),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.huge, 0, AppSpacing.huge, AppSpacing.huge + keyboardHeight),
      child: SingleChildScrollView(child: _isConfirming ? _confirmStep() : _formStep()),
    );
  }
}
