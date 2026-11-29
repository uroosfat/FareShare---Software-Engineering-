// What a list shows when it has nothing in it: says why, and offers the next step.
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_button.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.message,
    this.hint,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  });

  /// What is empty, e.g. "No trips match your filters."
  final String message;

  /// What the user can do about it, e.g. "Try a wider time range."
  final String? hint;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.huge),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: AppSpacing.medium),
            Text(message, style: textTheme.titleMedium, textAlign: TextAlign.center),
            if (hint != null) ...[
              const SizedBox(height: AppSpacing.tight),
              Text(hint!, style: textTheme.bodyMedium, textAlign: TextAlign.center),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.large),
              AppButton(label: actionLabel!, onPressed: onAction, kind: AppButtonKind.secondary),
            ],
          ],
        ),
      ),
    );
  }
}
