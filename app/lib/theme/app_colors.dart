// Every colour the app uses, in one place.
// The final colour scheme is decided after the features are done: changing the values below
// is the only edit needed, because no screen or widget writes a colour of its own.
import 'package:flutter/material.dart';

class AppColors {
  AppColors._(); // only static values; nobody creates an AppColors

  /// The main brand colour; Material builds the rest of the palette from it.
  static const Color brand = Color(0xFF3C4043);

  // Colours that carry meaning in status chips and the progress bar.
  static const Color success = Color(0xFF2E7D32); // done, accepted, completed
  static const Color waiting = Color(0xFFB26A00); // pending, needs action soon
  static const Color info = Color(0xFF1565C0); // neutral news, "now"
  static const Color danger = Color(0xFFC62828); // declined, cancelled, errors
  static const Color muted = Color(0xFF6B7075); // not yet reached, disabled
  static const Color star = Color(0xFFF2A900); // rating stars
}
