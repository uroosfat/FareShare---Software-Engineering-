// Five tappable stars. Used to give a rating (tap) and to show one (read only).
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

const int maxStars = 5;

class StarRating extends StatelessWidget {
  const StarRating({super.key, required this.stars, this.onChanged, this.starSize = 36});

  /// How many stars are filled; 0 means not rated yet.
  final int stars;

  /// Called with 1 to 5 when a star is tapped. Null makes the stars read only.
  final ValueChanged<int>? onChanged;
  final double starSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var starNumber = 1; starNumber <= maxStars; starNumber++)
          IconButton(
            tooltip: starNumber == 1 ? '1 star' : '$starNumber stars',
            iconSize: starSize,
            visualDensity: VisualDensity.compact,
            color: context.statusColors.star,
            icon: Icon(starNumber <= stars ? Icons.star : Icons.star_border),
            onPressed: onChanged == null ? null : () => onChanged!(starNumber),
          ),
      ],
    );
  }
}
