import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../api/api_client.dart';
import '../app_state.dart';
import '../config.dart';
import '../trip_direction.dart';
import '../widgets/app_button.dart';
import '../widgets/area_picker.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_message.dart';
import '../widgets/trip_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const String _bothCampuses = 'both'; // dropdown value that sends no campus filter

  TripDirection? _direction; // null means any direction
  final _area = TextEditingController(); // the non-campus end; empty means any area
  String _lastSearchedArea = '';
  String _campus = _bothCampuses;
  String _day = 'any'; // any | today | tomorrow | week
  String _slot = 'any'; // any | morning | afternoon | evening
  String _gender = 'any'; // any | female | male
  List<dynamic> _trips = [];
  bool _loading = false;
  String? _error;
  String? _serverCheck;

  @override
  void initState() {
    super.initState();
    _area.addListener(_searchWhenAreaChanges);
    _search();
  }

  @override
  void dispose() {
    _area.removeListener(_searchWhenAreaChanges);
    _area.dispose();
    super.dispose();
  }

  /// Picking or clearing an area searches straight away, like the dropdowns do.
  void _searchWhenAreaChanges() {
    if (_area.text == _lastSearchedArea) return;
    _lastSearchedArea = _area.text;
    _search();
  }

  /// The route filters sent to the server: campus at either end, direction, and the non-campus area.
  Map<String, String> get _routeQuery => {
        if (_campus != _bothCampuses) 'campus': _campus,
        'direction': ?_direction?.apiValue,
        if (_area.text.trim().isNotEmpty && _direction != TripDirection.betweenCampuses) 'area': _area.text.trim(),
      };

  String get _areaLabel => switch (_direction) {
        TripDirection.toCampus => 'Pickup area',
        TripDirection.fromCampus => 'Drop-off area',
        _ => 'Area',
      };

  void _setDirection(TripDirection? direction) {
    setState(() => _direction = direction);
    _search();
  }

  /// Resets only the route filters this screen owns; Day and Time keep what the user chose.
  void _clearRouteFilters() {
    setState(() {
      _direction = null;
      _campus = _bothCampuses;
    });
    if (_area.text.isEmpty) {
      _search();
    } else {
      _area.clear(); // the listener runs the search
    }
  }

  Future<void> _search() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final query = <String, String>{..._routeQuery};
      if (_day == 'today') {
        query['after'] = now.toUtc().toIso8601String();
        query['before'] = today.add(const Duration(days: 1)).toUtc().toIso8601String();
      } else if (_day == 'tomorrow') {
        query['after'] = today.add(const Duration(days: 1)).toUtc().toIso8601String();
        query['before'] = today.add(const Duration(days: 2)).toUtc().toIso8601String();
      } else if (_day == 'week') {
        query['after'] = now.toUtc().toIso8601String();
        query['before'] = today.add(const Duration(days: 8)).toUtc().toIso8601String();
      }
      if (_gender != 'any') query['gender'] = _gender;
      final res = await api.get('/trips', query: query) as List<dynamic>;
      // time of day is filtered here, on the phone's local time
      final shown = res.where((t) {
        if (_slot == 'any') return true;
        final h = DateTime.parse((t as Map)['departure_time'] as String).toLocal().hour;
        if (_slot == 'morning') return h >= 5 && h < 12;
        if (_slot == 'afternoon') return h >= 12 && h < 17;
        return h >= 17 || h < 5;
      }).toList();
      if (mounted) setState(() => _trips = shown);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _checkServer() async {
    setState(() => _serverCheck = 'Checking...');
    try {
      final res = await api.get('/health/db') as Map;
      if (!mounted) return;
      setState(() => _serverCheck =
          'Server: OK. Database ${res['database']}. ${res['users']} users, ${res['trips']} trips.');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _serverCheck = 'Failed: ${e.message}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final locked = _trips.any((t) => (t as Map)['locked'] == true);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final changed = await context.push<bool>('/post-trip');
          if (changed == true) _search();
        },
        icon: const Icon(Icons.add),
        label: const Text('Post trip'),
      ),
      body: RefreshIndicator(
        onRefresh: _search,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 90),
          children: [
            Text('Find a trip', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 14),
            SegmentedButton<TripDirection?>(
              showSelectedIcon: false,
              segments: [
                const ButtonSegment(value: null, label: Text('Any')),
                for (final direction in TripDirection.values)
                  ButtonSegment(value: direction, label: Text(directionLabel(direction))),
              ],
              selected: {_direction},
              onSelectionChanged: (chosen) => _setDirection(chosen.first),
            ),
            const SizedBox(height: 10),
            if (_direction != TripDirection.betweenCampuses) ...[
              Row(children: [
                Expanded(child: AreaPicker(label: _areaLabel, controller: _area)),
                if (_area.text.isNotEmpty)
                  IconButton(tooltip: 'Any area', icon: const Icon(Icons.clear), onPressed: _area.clear),
              ]),
              const SizedBox(height: 10),
            ],
            DropdownButtonFormField<String>(
              key: ValueKey('campus-$_campus'), // rebuild when "Clear filters" resets it
              initialValue: _campus,
              decoration: const InputDecoration(labelText: 'Campus', prefixIcon: Icon(Icons.school_outlined)),
              items: [
                const DropdownMenuItem(value: _bothCampuses, child: Text('Both campuses')),
                for (final c in campuses) DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) {
                if (v == null) return;
                setState(() => _campus = v);
                _search();
              },
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _day,
                  decoration: const InputDecoration(labelText: 'Day', prefixIcon: Icon(Icons.event_outlined)),
                  items: const [
                    DropdownMenuItem(value: 'any', child: Text('Any day')),
                    DropdownMenuItem(value: 'today', child: Text('Today')),
                    DropdownMenuItem(value: 'tomorrow', child: Text('Tomorrow')),
                    DropdownMenuItem(value: 'week', child: Text('Next 7 days')),
                  ],
                  onChanged: (v) {
                    setState(() => _day = v ?? 'any');
                    _search();
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _slot,
                  decoration: const InputDecoration(labelText: 'Time', prefixIcon: Icon(Icons.schedule)),
                  items: const [
                    DropdownMenuItem(value: 'any', child: Text('Any time')),
                    DropdownMenuItem(value: 'morning', child: Text('Morning')),
                    DropdownMenuItem(value: 'afternoon', child: Text('Afternoon')),
                    DropdownMenuItem(value: 'evening', child: Text('Evening')),
                  ],
                  onChanged: (v) {
                    setState(() => _slot = v ?? 'any');
                    _search();
                  },
                ),
              ),
            ]),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _gender,
              decoration: const InputDecoration(labelText: 'Who can join', prefixIcon: Icon(Icons.people_outline)),
              items: const [
                DropdownMenuItem(value: 'any', child: Text('All trips')),
                DropdownMenuItem(value: 'female', child: Text('Women only trips')),
                DropdownMenuItem(value: 'male', child: Text('Men only trips')),
              ],
              onChanged: (v) {
                setState(() => _gender = v ?? 'any');
                _search();
              },
            ),
            const SizedBox(height: 10),
            AppButton(
              label: 'Search trips',
              icon: Icons.search,
              loadingLabel: 'Searching...',
              isLoading: _loading,
              onPressed: _search,
              expandToFullWidth: true,
            ),
            const SizedBox(height: 16),
            if (_error != null) ErrorMessage(message: _error!, onRetry: _search),
            if (locked)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('You have a pending or accepted request. You can request one trip at a time, '
                      'so the other trips are locked until it is answered or cancelled.'),
                ),
              ),
            if (!_loading && _error == null && _trips.isEmpty)
              EmptyState(
                icon: Icons.search_off,
                message: 'No trips match your filters.',
                hint: 'Try Any direction, Both campuses or another area, or post your own trip.',
                actionLabel: 'Clear route filters',
                onAction: _clearRouteFilters,
              ),
            for (final t in _trips)
              TripCard(
                trip: t as Map<String, dynamic>,
                tags: [
                  if ((t['my_request'] as Map?) != null) _requestTag((t['my_request'] as Map)['status'] as String),
                ],
                onTap: () async {
                  await context.push('/trip/${t['trip_id']}');
                  if (mounted) _search();
                },
              ),
            const SizedBox(height: 24),
            const Divider(),
            TextButton(onPressed: _checkServer, child: const Text('Check server connection')),
            if (_serverCheck != null) Text(_serverCheck!, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

String _requestTag(String status) {
  switch (status) {
    case 'pending':
      return 'Requested';
    case 'accepted':
      return 'Joined';
    case 'declined':
      return 'Declined';
    case 'expired':
      return 'Expired';
    default:
      return 'Cancelled';
  }
}
