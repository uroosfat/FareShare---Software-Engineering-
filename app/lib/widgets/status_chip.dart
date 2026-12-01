// A small coloured label with an icon, so a status is understood by colour AND symbol (not colour alone).
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// How much of the status colour tints the chip's background. Kept low so the coloured text stays easy to read
/// (palette_contrast_test.dart checks the contrast with this value).
const double statusChipTintAlpha = 0.06;

enum StatusTone { success, waiting, info, danger, neutral }

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, this.tone = StatusTone.neutral});

  final String label;
  final StatusTone tone;

  Color _colorFor(StatusColors colors) {
    switch (tone) {
      case StatusTone.success:
        return colors.success;
      case StatusTone.waiting:
        return colors.waiting;
      case StatusTone.info:
        return colors.info;
      case StatusTone.danger:
        return colors.danger;
      case StatusTone.neutral:
        return colors.muted;
    }
  }

  IconData get _icon {
    switch (tone) {
      case StatusTone.success:
        return Icons.check_circle_outline;
      case StatusTone.waiting:
        return Icons.schedule;
      case StatusTone.info:
        return Icons.info_outline;
      case StatusTone.danger:
        return Icons.error_outline;
      case StatusTone.neutral:
        return Icons.circle_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _colorFor(context.statusColors);
    return Chip(
      avatar: Icon(_icon, size: 16, color: color),
      label: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
      backgroundColor: color.withValues(alpha: statusChipTintAlpha),
      side: BorderSide(color: color.withValues(alpha: 0.35)),
      visualDensity: VisualDensity.compact,
    );
  }
}

/// The chip for a request's status ("pending", "accepted", ...), so every screen words and colours it the same way.
StatusChip requestStatusChip(String status) {
  switch (status) {
    case 'accepted':
      return const StatusChip(label: 'Accepted', tone: StatusTone.success);
    case 'pending':
      return const StatusChip(label: 'Waiting for reply', tone: StatusTone.waiting);
    case 'declined':
      return const StatusChip(label: 'Declined', tone: StatusTone.danger);
    case 'expired':
      return const StatusChip(label: 'No reply in time', tone: StatusTone.neutral);
    default:
      return const StatusChip(label: 'Cancelled', tone: StatusTone.neutral);
  }
}

/// The chip for a trip's status ("open", "confirmed", ...), so the trip's stage reads the same on every screen.
StatusChip tripStatusChip(String status) {
  switch (status) {
    case 'open':
      return const StatusChip(label: 'Open', tone: StatusTone.info);
    case 'confirmed':
      return const StatusChip(label: 'Pickup confirmed', tone: StatusTone.success);
    case 'completed':
      return const StatusChip(label: 'Completed', tone: StatusTone.success);
    case 'cancelled':
      return const StatusChip(label: 'Cancelled', tone: StatusTone.danger);
    default:
      return StatusChip(label: status); // a status added later still shows, in neutral grey
  }
}
