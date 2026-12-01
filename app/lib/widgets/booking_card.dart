// US14: the booking details of an InDrive group trip: a short note (how to join the ride) and the total fare,
// with each person's share. The manager edits it until the trip is completed; accepted riders only read it.
// FareShare records the split but never takes a payment.
import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';
import '../utils.dart';
import 'app_button.dart';
import 'error_message.dart';
import 'help_hint.dart';

/// Keep in step with MAX_NOTE_LENGTH in backend/app/booking_rules.py.
const int maxBookingNoteLength = 200;

/// The trip stages in which the manager may still change the booking (the server enforces the same rule).
const List<String> _editableTripStatuses = ['open', 'confirmed'];

/// "Rs 450", rounded to whole rupees because the split is only approximate.
String rupees(num amount) => 'Rs ${amount.toStringAsFixed(0)}';

class BookingCard extends StatefulWidget {
  const BookingCard({super.key, required this.trip, required this.onSaved});

  /// The trip as sent by the server; its 'booking' entry is what this card shows.
  final Map<String, dynamic> trip;

  /// Called after the manager saved, so the screen reloads the trip.
  final Future<void> Function() onSaved;

  @override
  State<BookingCard> createState() => _BookingCardState();
}

class _BookingCardState extends State<BookingCard> {
  late final TextEditingController _noteController;
  late final TextEditingController _fareController;
  bool _isSaving = false;
  String? _errorMessage;

  Map get _booking => widget.trip['booking'] as Map;
  bool get _isManager => (widget.trip['manager'] as Map)['user_id'] == auth.user?['user_id'];
  bool get _canEdit => _isManager && _editableTripStatuses.contains(widget.trip['status']);
  int get _peopleCount => _booking['people_count'] as int;

  @override
  void initState() {
    super.initState();
    final totalFare = _booking['total_fare'] as num?;
    _noteController = TextEditingController(text: _booking['note'] as String? ?? '');
    _fareController = TextEditingController(text: totalFare == null ? '' : totalFare.toStringAsFixed(0));
  }

  @override
  void dispose() {
    _noteController.dispose();
    _fareController.dispose();
    super.dispose();
  }

  /// The fare typed in the box: null when empty or not a number.
  double? get _typedFare => double.tryParse(_fareController.text.trim());

  Future<void> _save() async {
    final fareText = _fareController.text.trim();
    if (fareText.isNotEmpty && _typedFare == null) {
      setState(() => _errorMessage = 'Enter the fare as a number, for example 1800.');
      return;
    }
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await api.put('/trips/${widget.trip['trip_id']}/booking', {
        'booking_note': _noteController.text,
        'total_fare': _typedFare,
      });
      await widget.onSaved();
      if (mounted) snack(context, 'Booking details saved');
    } on ApiException catch (problem) {
      if (mounted) setState(() => _errorMessage = problem.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// "Each person pays about Rs 450". The share comes from the caller: from the server for readers,
  /// worked out live from the typed fare for the manager.
  Widget _shareLine({required double? totalFare, required double? sharePerPerson}) {
    if (totalFare == null || sharePerPerson == null) return const Text('No fare has been entered yet.');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Each person pays about ${rupees(sharePerPerson)}', style: Theme.of(context).textTheme.titleMedium),
        Text('${rupees(totalFare)} shared between $_peopleCount ${_peopleCount == 1 ? 'person' : 'people'}',
            style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  Widget _managerForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _noteController,
          maxLength: maxBookingNoteLength, // shows the "0/200" counter
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Booking note',
            hintText: 'e.g. Book InDrive from the main gate, 4 seats',
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        TextField(
          controller: _fareController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() {}), // keeps the share line below in step with the typing
          decoration: const InputDecoration(labelText: 'Total fare', prefixText: 'Rs '),
        ),
        const SizedBox(height: AppSpacing.small),
        _shareLine(totalFare: _typedFare, sharePerPerson: _typedFare == null ? null : _typedFare! / _peopleCount),
        if (_errorMessage != null) ...[
          const SizedBox(height: AppSpacing.small),
          ErrorMessage(message: _errorMessage!),
        ],
        const SizedBox(height: AppSpacing.medium),
        AppButton(
          label: 'Save booking details',
          isLoading: _isSaving,
          loadingLabel: 'Saving...',
          expandToFullWidth: true,
          onPressed: _save,
        ),
      ],
    );
  }

  Widget _readOnlyView() {
    final note = _booking['note'] as String?;
    final totalFare = _booking['total_fare'] as num?;
    if (note == null && totalFare == null) {
      return Text(_isManager
          ? 'Booking details can no longer be changed for this trip.'
          : 'The manager has not shared booking details yet.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (note != null) Text(note),
        if (note != null) const SizedBox(height: AppSpacing.small),
        _shareLine(totalFare: totalFare?.toDouble(), sharePerPerson: (_booking['fare_share_per_person'] as num?)?.toDouble()),
        if (_isManager) ...[
          const SizedBox(height: AppSpacing.small),
          Text('Booking details can no longer be changed for this trip.', style: Theme.of(context).textTheme.bodySmall),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.large),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text('Booking details', style: Theme.of(context).textTheme.titleMedium)),
              const HelpHint(
                title: 'About the fare split',
                text: 'FareShare only shows each person\'s share. It does not take any payment: '
                    'pay your share to the manager or the driver, however you agreed.',
              ),
            ]),
            const SizedBox(height: AppSpacing.small),
            if (_canEdit) _managerForm() else _readOnlyView(),
          ],
        ),
      ),
    );
  }
}
