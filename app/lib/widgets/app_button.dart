// The one button the whole app uses. It visibly "presses in" when touched, gives a small vibration,
// and shows a spinner while its action is running, so the user always knows the tap was received.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';


enum AppButtonKind {
  primary, // the main action on a screen
  secondary, // an alternative action
  danger, // costly or irreversible action (cancel a trip, report a user)
}

class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.kind = AppButtonKind.primary,
    this.isLoading = false,
    this.loadingLabel,
    this.expandToFullWidth = false,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonKind kind;

  /// While true the button shows a spinner and ignores taps (stops accidental double sends).
  final bool isLoading;

  /// Text shown while loading, e.g. "Sending..."; falls back to [label].
  final String? loadingLabel;
  final bool expandToFullWidth;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  static const double _pressedScale = 0.96;
  static const Duration _pressAnimation = Duration(milliseconds: 90);

  bool _isFingerDown = false;

  bool get _isEnabled => widget.onPressed != null && !widget.isLoading;

  void _setFingerDown(bool isDown) {
    if (_isEnabled) setState(() => _isFingerDown = isDown);
  }

  void _handleTap() {
    HapticFeedback.lightImpact(); // a tiny buzz so the press is felt as well as seen
    widget.onPressed?.call();
  }

  /// What sits inside the button: a spinner or the icon, then the text.
  Widget _buildContent() {
    final text = widget.isLoading ? (widget.loadingLabel ?? widget.label) : widget.label;
    final Widget? leading = widget.isLoading
        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
        : (widget.icon != null ? Icon(widget.icon, size: 20) : null);
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (leading != null) ...[leading, const SizedBox(width: 8)],
        Flexible(child: Text(text, textAlign: TextAlign.center)),
      ],
    );
  }

  Widget _buildButton() {
    final onTap = _isEnabled ? _handleTap : null;
    final content = _buildContent();
    switch (widget.kind) {
      case AppButtonKind.secondary:
        return OutlinedButton(onPressed: onTap, child: content);
      case AppButtonKind.danger:
        return FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          child: content,
        );
      case AppButtonKind.primary:
        return FilledButton(onPressed: onTap, child: content);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Listener sees the finger going down and up without stealing the tap from the button itself.
    final pressable = Listener(
      onPointerDown: (_) => _setFingerDown(true),
      onPointerUp: (_) => _setFingerDown(false),
      onPointerCancel: (_) => _setFingerDown(false),
      child: AnimatedScale(
        scale: _isFingerDown ? _pressedScale : 1,
        duration: _pressAnimation,
        child: _buildButton(),
      ),
    );
    return widget.expandToFullWidth ? SizedBox(width: double.infinity, child: pressable) : pressable;
  }
}
