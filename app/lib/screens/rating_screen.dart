// US19: rate the people you travelled with. Every person is optional ("Rate later" skips them all).
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../api/api_client.dart';
import '../app_state.dart';
import '../rating_text.dart';
import '../theme/app_theme.dart';
import '../utils.dart';
import '../widgets/app_button.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_message.dart';
import '../widgets/help_hint.dart';
import '../widgets/star_rating.dart';

class RatingScreen extends StatefulWidget {
  const RatingScreen({super.key, required this.tripId});

  final int tripId;

  @override
  State<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends State<RatingScreen> {
  List<Map<String, dynamic>> _peopleToRate = [];
  final Map<int, int> _starsChosen = {}; // user id -> stars the user tapped (1 to 5)
  bool _isLoading = true;
  bool _isSending = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadPeople();
  }

  /// Asks the server who the signed-in user can still rate on this trip.
  Future<void> _loadPeople() async {
    try {
      final people = await api.get('/trips/${widget.tripId}/ratings/pending') as List;
      if (!mounted) return;
      setState(() {
        _peopleToRate = people.map((person) => Map<String, dynamic>.from(person as Map)).toList();
        _errorMessage = null;
      });
    } on ApiException catch (problem) {
      if (mounted) setState(() => _errorMessage = problem.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Sends one rating per person who got stars. If one fails, the list is reloaded so the screen shows what is left.
  Future<void> _sendRatings() async {
    setState(() {
      _isSending = true;
      _errorMessage = null;
    });
    try {
      for (final entry in _starsChosen.entries) {
        await api.post('/trips/${widget.tripId}/ratings', {'rated_user_id': entry.key, 'stars': entry.value});
      }
      if (!mounted) return;
      snack(context, 'Thanks, your ratings were sent');
      context.pop(true);
    } on ApiException catch (problem) {
      _starsChosen.clear();
      await _loadPeople();
      if (mounted) setState(() => _errorMessage = problem.message);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sendLabel = _starsChosen.isEmpty ? 'Send ratings' : 'Send ${_starsChosen.length} rating(s)';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rate your trip'),
        actions: const [
          HelpHint(
            title: 'About ratings',
            text: 'Only people who travelled with you can rate you, and you can rate each person once per trip. '
                'Ratings appear on profiles as an average.',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.large),
        children: [
          if (_isLoading) const LinearProgressIndicator(),
          if (_errorMessage != null) ErrorMessage(message: _errorMessage!, onRetry: _loadPeople),
          if (!_isLoading && _peopleToRate.isEmpty && _errorMessage == null)
            const SizedBox(
              height: 260,
              child: EmptyState(
                message: 'There is nobody left to rate.',
                hint: 'People appear here once they confirm they travelled.',
                icon: Icons.star_outline,
              ),
            ),
          if (_peopleToRate.isNotEmpty) ...[
            Text('How was travelling with them?', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.tight),
            const Text('Tap the stars. You can skip anyone.'),
            const SizedBox(height: AppSpacing.medium),
          ],
          for (final person in _peopleToRate)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.medium),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${person['full_name']}', style: Theme.of(context).textTheme.titleMedium),
                    Text(ratingText(person), style: Theme.of(context).textTheme.bodySmall),
                    StarRating(
                      stars: _starsChosen[person['user_id']] ?? 0,
                      onChanged: (stars) => setState(() => _starsChosen[person['user_id'] as int] = stars),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.large),
          if (_peopleToRate.isNotEmpty)
            AppButton(
              label: sendLabel,
              icon: Icons.send,
              isLoading: _isSending,
              loadingLabel: 'Sending...',
              expandToFullWidth: true,
              onPressed: _starsChosen.isEmpty ? null : _sendRatings,
            ),
          const SizedBox(height: AppSpacing.small),
          AppButton(
            label: _peopleToRate.isEmpty ? 'Back' : 'Rate later',
            kind: AppButtonKind.secondary,
            expandToFullWidth: true,
            onPressed: _isSending ? null : () => context.pop(false),
          ),
        ],
      ),
    );
  }
}
