// A field that opens a searchable list of places, so the user picks from a list instead of remembering spellings.
// A place that is not in the list can still be used (the trip may start somewhere new).
import 'package:flutter/material.dart';

import '../constants/places.dart';
import '../theme/app_theme.dart';

class AreaPicker extends StatelessWidget {
  const AreaPicker({
    super.key,
    required this.label,
    required this.controller,
    this.places = karachiAreas,
    this.helperText,
  });

  final String label;

  /// Holds the chosen place; read it with controller.text.
  final TextEditingController controller;

  /// The places to offer; defaults to the Karachi neighbourhoods.
  final List<String> places;
  final String? helperText;

  Future<void> _openList(BuildContext context) async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true, // lets the sheet rise above the keyboard
      showDragHandle: true,
      builder: (_) => _PlaceListSheet(title: label, places: places, currentValue: controller.text),
    );
    if (chosen != null) controller.text = chosen;
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      readOnly: true, // typing happens inside the sheet; the field itself only shows the choice
      onTap: () => _openList(context),
      decoration: InputDecoration(
        labelText: label,
        helperText: helperText,
        prefixIcon: const Icon(Icons.place_outlined),
        suffixIcon: const Icon(Icons.arrow_drop_down),
      ),
    );
  }
}

/// The sheet itself: a search box on top and the matching places below.
class _PlaceListSheet extends StatefulWidget {
  const _PlaceListSheet({required this.title, required this.places, required this.currentValue});

  final String title;
  final List<String> places;
  final String currentValue;

  @override
  State<_PlaceListSheet> createState() => _PlaceListSheetState();
}

class _PlaceListSheetState extends State<_PlaceListSheet> {
  static const double _sheetHeightShare = 0.6; // how much of the screen the sheet fills

  String _typed = '';

  /// Places that contain what the user typed (ignoring capital letters). Empty text shows them all.
  List<String> get _matches {
    final needle = _typed.trim().toLowerCase();
    return widget.places.where((place) => place.toLowerCase().contains(needle)).toList();
  }

  /// True when the typed text is not exactly one of the places, so we offer to use it as it is.
  bool get _canUseTypedText {
    final typed = _typed.trim();
    return typed.isNotEmpty && !widget.places.any((place) => place.toLowerCase() == typed.toLowerCase());
  }

  @override
  Widget build(BuildContext context) {
    final matches = _matches;
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboardHeight),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * _sheetHeightShare,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.large),
              child: TextField(
                autofocus: true,
                onChanged: (text) => setState(() => _typed = text),
                decoration: InputDecoration(
                  labelText: 'Search ${widget.title.toLowerCase()}',
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  if (_canUseTypedText)
                    ListTile(
                      leading: const Icon(Icons.add_location_alt_outlined),
                      title: Text('Use "${_typed.trim()}"'),
                      subtitle: const Text('Not in the list'),
                      onTap: () => Navigator.pop(context, _typed.trim()),
                    ),
                  for (final place in matches)
                    ListTile(
                      leading: Icon(isCampus(place) ? Icons.school_outlined : Icons.place_outlined),
                      title: Text(place),
                      trailing: place == widget.currentValue ? const Icon(Icons.check) : null,
                      onTap: () => Navigator.pop(context, place),
                    ),
                  if (matches.isEmpty && !_canUseTypedText)
                    const Padding(padding: EdgeInsets.all(AppSpacing.huge), child: Text('No places yet. Start typing.')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
