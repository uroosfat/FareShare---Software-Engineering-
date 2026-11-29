// A visible, plain-words error with an optional "Try again" button. Replaces the bare red text used before.
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_button.dart';

class ErrorMessage extends StatelessWidget {
  const ErrorMessage({super.key, required this.message, this.onRetry});

  /// Already in plain words (see api/friendly_error.dart).
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.medium),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, color: colors.onErrorContainer),
          const SizedBox(width: AppSpacing.small),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message, style: TextStyle(color: colors.onErrorContainer)),
                if (onRetry != null) ...[
                  const SizedBox(height: AppSpacing.small),
                  AppButton(label: 'Try again', icon: Icons.refresh, kind: AppButtonKind.secondary, onPressed: onRetry),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
