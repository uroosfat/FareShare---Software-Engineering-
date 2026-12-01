import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../api/api_client.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';
import '../config.dart';
import '../pakistan_time.dart';
import '../trip_direction.dart';
import '../utils.dart';
import '../widgets/app_button.dart';
import '../widgets/area_picker.dart';
import '../widgets/error_message.dart';
import '../widgets/help_hint.dart';

/// Post a new trip, or edit one when [trip] is given (the manager's own trip).
class PostTripScreen extends StatefulWidget {
  const PostTripScreen({super.key, this.trip});

  final Map<String, dynamic>? trip;

  @override
  State<PostTripScreen> createState() => _PostTripScreenState();
}

class _PostTripScreenState extends State<PostTripScreen> {
  // The route is kept as a direction plus its parts, so flipping the direction never loses what was chosen.
  TripDirection _direction = TripDirection.toCampus;
  final _area = TextEditingController(); // the non-campus end (to and from campus trips)
  String _campus = campuses.first; // the campus end; the pickup campus when travelling between campuses
  String _dropOffCampus = campuses.last; // used only when travelling between campuses
  final _cost = TextEditingController(text: '200');
  DateTime? _date;
  TimeOfDay? _time;
  int _seats = 3;
  String _who = 'any';
  String _ride = 'own_car';
  int? _vehicleId;
  List<Map<String, dynamic>> _vehicles = [];
  bool _saving = false;
  String? _error;

  bool get _editing => widget.trip != null;
  String get _myGender => (auth.user?['gender'] as String?) ?? 'female';

  @override
  void initState() {
    super.initState();
    final t = widget.trip;
    if (t != null) {
      _fillRouteFrom(t);
      final dep = parsePakistanTime(t['departure_time'] as String); // fields read as Pakistan time
      _date = DateTime(dep.year, dep.month, dep.day);
      _time = TimeOfDay(hour: dep.hour, minute: dep.minute);
      _seats = (t['available_seats'] as int) + ((t['accepted_riders'] as int?) ?? 0);
      _cost.text = (t['cost_per_person'] as num).toStringAsFixed(0);
      _who = t['gender_filter'] as String;
      _ride = t['ride_type'] as String;
      _vehicleId = (t['vehicle'] as Map?)?['vehicle_id'] as int?;
    }
    _loadData();
  }

  /// Puts an existing trip's two ends back into the right fields for its direction.
  void _fillRouteFrom(Map<String, dynamic> trip) {
    final originArea = trip['origin_area'] as String;
    final destinationArea = trip['destination_area'] as String;
    _direction = directionOfTrip(trip);
    switch (_direction) {
      case TripDirection.toCampus:
        _area.text = originArea;
        _campus = destinationArea;
      case TripDirection.fromCampus:
        _campus = originArea;
        _area.text = destinationArea;
      case TripDirection.betweenCampuses:
        _campus = originArea;
        _dropOffCampus = destinationArea;
    }
  }

  /// The pickup and drop-off to send to the server, in the order the chosen direction needs.
  ({String origin, String destination}) get _routeEnds {
    final area = _area.text.trim();
    return switch (_direction) {
      TripDirection.toCampus => (origin: area, destination: _campus),
      TripDirection.fromCampus => (origin: _campus, destination: area),
      TripDirection.betweenCampuses => (origin: _campus, destination: _dropOffCampus),
    };
  }

  void _changeDirection(TripDirection direction) {
    setState(() {
      _direction = direction;
      // start a between-campuses trip on two different campuses, the only valid choice
      if (direction == TripDirection.betweenCampuses && _dropOffCampus == _campus) {
        _dropOffCampus = campuses.firstWhere((campus) => campus != _campus);
      }
    });
  }

  @override
  void dispose() {
    _area.dispose();
    _cost.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      if (auth.user == null) await auth.refreshUser();
      final res = await api.get('/vehicles') as List;
      if (!mounted) return;
      setState(() {
        _vehicles = res.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        if (_vehicleId == null && _vehicles.isNotEmpty) _vehicleId = _vehicles.first['vehicle_id'] as int;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  int get _maxSeats {
    if (_ride == 'own_car' && _vehicleId != null) {
      for (final v in _vehicles) {
        if (v['vehicle_id'] == _vehicleId) return v['total_seats'] as int;
      }
    }
    return 4;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: _time ?? const TimeOfDay(hour: 8, minute: 0));
    if (t != null) setState(() => _time = t);
  }

  Future<void> _save() async {
    if (_direction != TripDirection.betweenCampuses && _area.text.trim().isEmpty) {
      setState(() => _error = 'Choose the ${_areaLabel.toLowerCase()} from the list.');
      return;
    }
    if (_date == null || _time == null) {
      setState(() => _error = 'Choose the date and time.');
      return;
    }
    if (_ride == 'own_car' && _vehicleId == null) {
      setState(() => _error = 'Add a vehicle first, or choose InDrive group.');
      return;
    }
    final cost = double.tryParse(_cost.text.trim());
    if (cost == null || cost < 0) {
      setState(() => _error = 'Enter a valid cost per person.');
      return;
    }
    final departureTime = pakistanToUtc(_date!.year, _date!.month, _date!.day, _time!.hour, _time!.minute);
    final route = _routeEnds;
    final body = {
      'origin_area': route.origin,
      'destination_area': route.destination,
      'departure_time': departureTime.toIso8601String(),
      'seats': _seats > _maxSeats ? _maxSeats : _seats,
      'cost_per_person': cost,
      'gender_filter': _who,
      'ride_type': _ride,
      'vehicle_id': _ride == 'own_car' ? _vehicleId : null,
    };
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (_editing) {
        await api.put('/trips/${widget.trip!['trip_id']}', body);
      } else {
        await api.post('/trips', body);
      }
      if (mounted) context.pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _cancelTrip() async {
    final ok = await confirmDialog(
      context,
      title: 'Cancel this trip?',
      message: 'The trip is removed from Home and your riders are notified.',
      yes: 'Cancel trip',
      no: 'Keep trip',
    );
    if (!ok) return;
    try {
      await api.post('/trips/${widget.trip!['trip_id']}/cancel');
      if (mounted) context.pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  String get _areaLabel => _direction == TripDirection.toCampus ? 'Pickup area' : 'Drop-off area';

  Widget _campusDropdown({required String label, required String value, required ValueChanged<String> onChanged}) {
    return DropdownButtonFormField<String>(
      key: ValueKey('$label-$value'), // rebuild when the value is set in code (e.g. after flipping direction)
      initialValue: value,
      decoration: InputDecoration(labelText: label, prefixIcon: const Icon(Icons.school_outlined)),
      items: [for (final campus in campuses) DropdownMenuItem(value: campus, child: Text(campus))],
      onChanged: (chosen) => setState(() => onChanged(chosen ?? value)),
    );
  }

  /// The direction control with its help tip, then the pickup and drop-off fields in travel order.
  List<Widget> _routeFields() {
    final areaField = AreaPicker(label: _areaLabel, controller: _area);
    final campusField = _campusDropdown(
      label: _direction == TripDirection.toCampus ? 'Drop-off campus' : 'Pickup campus',
      value: _campus,
      onChanged: (campus) => _campus = campus,
    );
    final fieldsInTravelOrder = switch (_direction) {
      TripDirection.toCampus => [areaField, campusField],
      TripDirection.fromCampus => [campusField, areaField],
      TripDirection.betweenCampuses => [
          campusField,
          _campusDropdown(
            label: 'Drop-off campus',
            value: _dropOffCampus,
            onChanged: (campus) => _dropOffCampus = campus,
          ),
        ],
    };
    return [
      const Row(children: [
        Text('Direction'),
        HelpHint(
          title: 'Which way is the trip?',
          text: 'To campus means you pick riders up in an area and drive to IBA. From campus is the trip home. '
              'Between campuses is a ride from one IBA campus to the other.',
        ),
      ]),
      SegmentedButton<TripDirection>(
        showSelectedIcon: false,
        segments: [
          for (final direction in TripDirection.values)
            ButtonSegment(value: direction, label: Text(directionLabel(direction))),
        ],
        selected: {_direction},
        onSelectionChanged: (chosen) => _changeDirection(chosen.first),
      ),
      const SizedBox(height: AppSpacing.medium),
      fieldsInTravelOrder[0],
      const SizedBox(height: AppSpacing.medium),
      fieldsInTravelOrder[1],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final seats = _seats > _maxSeats ? _maxSeats : _seats;
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit trip' : 'Post a trip')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.huge),
        children: [
          ..._routeFields(),
          const SizedBox(height: AppSpacing.medium),
          Row(children: [
            Expanded(
              child: AppButton(
                label: _date == null ? 'Date' : '${_date!.day}/${_date!.month}/${_date!.year}',
                icon: Icons.calendar_today,
                kind: AppButtonKind.secondary,
                onPressed: _pickDate,
                expandToFullWidth: true,
              ),
            ),
            const SizedBox(width: AppSpacing.medium),
            Expanded(
              child: AppButton(
                label: _time == null ? 'Time' : _time!.format(context),
                icon: Icons.access_time,
                kind: AppButtonKind.secondary,
                onPressed: _pickTime,
                expandToFullWidth: true,
              ),
            ),
          ]),
          const SizedBox(height: AppSpacing.medium),
          Row(children: [
            const Text('Seats'),
            const SizedBox(width: AppSpacing.medium),
            IconButton.outlined(
              onPressed: seats > 1 ? () => setState(() => _seats = seats - 1) : null,
              icon: const Icon(Icons.remove),
            ),
            Padding(padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium), child: Text('$seats')),
            IconButton.outlined(
              onPressed: seats < _maxSeats ? () => setState(() => _seats = seats + 1) : null,
              icon: const Icon(Icons.add),
            ),
            const SizedBox(width: AppSpacing.huge),
            Expanded(
              child: TextField(
                controller: _cost,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Cost per person (Rs)'),
              ),
            ),
          ]),
          const SizedBox(height: AppSpacing.large),
          const Text('Who can join'),
          const SizedBox(height: AppSpacing.small),
          SegmentedButton<String>(
            segments: [
              const ButtonSegment(value: 'any', label: Text('Anyone')),
              ButtonSegment(value: 'female', label: const Text('Female only'), enabled: _myGender == 'female'),
              ButtonSegment(value: 'male', label: const Text('Male only'), enabled: _myGender == 'male'),
            ],
            selected: {_who},
            onSelectionChanged: (s) => setState(() => _who = s.first),
          ),
          const SizedBox(height: AppSpacing.tight),
          Text('You can only post trips for your own gender, or for anyone.',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: AppSpacing.large),
          const Text('Ride type'),
          const SizedBox(height: AppSpacing.small),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'own_car', label: Text('Own car')),
              ButtonSegment(value: 'indrive_group', label: Text('InDrive group')),
            ],
            selected: {_ride},
            onSelectionChanged: (s) => setState(() => _ride = s.first),
          ),
          const SizedBox(height: AppSpacing.medium),
          if (_ride == 'own_car')
            if (_vehicles.isEmpty)
              Card(
                child: ListTile(
                  title: const Text('No vehicles yet'),
                  subtitle: const Text('Add a car to offer rides as the trip manager.'),
                  trailing: TextButton(
                    onPressed: () async {
                      await context.push<bool>('/vehicle-form');
                      _loadData();
                    },
                    child: const Text('Add vehicle'),
                  ),
                ),
              )
            else
              DropdownButtonFormField<int>(
                key: ValueKey('veh-$_vehicleId-${_vehicles.length}'),
                initialValue: _vehicleId,
                decoration: const InputDecoration(labelText: 'Vehicle'),
                items: [
                  for (final v in _vehicles)
                    DropdownMenuItem(
                      value: v['vehicle_id'] as int,
                      child: Text('${v['make']} ${v['model']}, ${v['color']} (${v['total_seats']} seats)'),
                    ),
                ],
                onChanged: (v) => setState(() => _vehicleId = v),
              )
          else
            const Text('No vehicle needed. The group books the InDrive together and splits the fare.'),
          if (_error != null) ...[const SizedBox(height: AppSpacing.medium), ErrorMessage(message: _error!)],
          const SizedBox(height: AppSpacing.huge),
          AppButton(
            label: _editing ? 'Save changes' : 'Post trip',
            loadingLabel: 'Saving...',
            isLoading: _saving,
            onPressed: _save,
            expandToFullWidth: true,
          ),
          if (_editing) ...[
            const SizedBox(height: AppSpacing.medium),
            AppButton(
              label: 'Cancel this trip',
              kind: AppButtonKind.danger,
              onPressed: _cancelTrip,
              expandToFullWidth: true,
            ),
          ],
        ],
      ),
    );
  }
}
