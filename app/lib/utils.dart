import 'package:flutter/material.dart';

import 'pakistan_time.dart';

/// A server time as text in Pakistan time, e.g. "Tue 1 Dec, 8:00 AM". The work is done in pakistan_time.dart.
String formatTime(String iso) => formatPakistanTime(iso);

String capitalize(String s) => s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String yes,
  String no = 'Cancel',
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(no)),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(yes)),
      ],
    ),
  );
  return r == true;
}

void snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Widget errorText(BuildContext context, String message) =>
    Text(message, style: TextStyle(color: Theme.of(context).colorScheme.error));
