// A small "?" button placed right next to the thing it explains. Tapping it opens a short, task-based tip.
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class HelpHint extends StatelessWidget {
  const HelpHint({super.key, required this.title, required this.text});

  /// A few words naming the thing explained, e.g. "Why a pickup point?"
  final String title;

  /// One or two short sentences telling the user what to do.
  final String text;

  void _showTip(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.huge, 0, AppSpacing.huge, AppSpacing.huge),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.small),
            Text(text),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: title,
      icon: const Icon(Icons.help_outline, size: 20),
      visualDensity: VisualDensity.compact,
      onPressed: () => _showTip(context),
    );
  }
}
