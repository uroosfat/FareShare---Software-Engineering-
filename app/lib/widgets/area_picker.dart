// A text field that suggests places as the user types, so they pick from a list instead of remembering spellings.
// Typing a place that is not in the list is still allowed (the trip may start somewhere new).
import 'package:flutter/material.dart';

import '../constants/places.dart';

class AreaPicker extends StatefulWidget {
  const AreaPicker({
    super.key,
    required this.label,
    required this.controller,
    this.places = karachiAreas,
    this.helperText,
  });

  final String label;

  /// Holds the chosen or typed place; read it with controller.text.
  final TextEditingController controller;

  /// The suggestions to offer; defaults to the Karachi neighbourhoods.
  final List<String> places;
  final String? helperText;

  @override
  State<AreaPicker> createState() => _AreaPickerState();
}

class _AreaPickerState extends State<AreaPicker> {
  // RawAutocomplete needs the focus node to be created once and kept, not rebuilt on every build.
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  /// Places that contain what the user has typed so far (ignoring capital letters). Empty text shows them all.
  Iterable<String> _suggestionsFor(String typed) {
    final needle = typed.trim().toLowerCase();
    return widget.places.where((place) => place.toLowerCase().contains(needle));
  }

  @override
  Widget build(BuildContext context) {
    return RawAutocomplete<String>(
      textEditingController: widget.controller,
      focusNode: _focusNode,
      optionsBuilder: (value) => _suggestionsFor(value.text),
      fieldViewBuilder: (context, textController, focusNode, onSubmitted) => TextField(
        controller: textController,
        focusNode: focusNode,
        decoration: InputDecoration(
          labelText: widget.label,
          helperText: widget.helperText,
          prefixIcon: const Icon(Icons.place_outlined),
          suffixIcon: const Icon(Icons.arrow_drop_down),
        ),
      ),
      optionsViewBuilder: (context, onSelected, options) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          elevation: 4,
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240, maxWidth: 360),
            child: ListView(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              children: [
                for (final place in options)
                  ListTile(
                    dense: true,
                    leading: Icon(isCampus(place) ? Icons.school_outlined : Icons.place_outlined),
                    title: Text(place),
                    onTap: () => onSelected(place),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
