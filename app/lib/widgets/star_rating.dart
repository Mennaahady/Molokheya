import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../l10n/app_localizations.dart';

const int _starCount = 5;

/// Read-only row of filled/outline stars for a 1-5 [rating] — used in
/// History rows and the meal-detail cooked section wherever a rating just
/// needs to be shown, not edited.
class StarRating extends StatelessWidget {
  final int rating;
  final double size;
  final Color? color;

  const StarRating(
      {super.key, required this.rating, this.size = 18, this.color});

  @override
  Widget build(BuildContext context) {
    final starColor = color ?? AppTheme.accentGold;
    return Semantics(
      label: AppLocalizations.of(context)?.ratingStarSemanticLabel(rating) ??
          '$rating / $_starCount',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= _starCount; i++)
            Icon(
              i <= rating ? Icons.star : Icons.star_border,
              size: size,
              color: starColor,
            ),
        ],
      ),
    );
  }
}

/// Interactive 1-5 star picker — tapping a star sets the rating immediately
/// via [onRatingSelected]; [initialRating] is null when the meal has never
/// been rated before.
class StarRatingPicker extends StatefulWidget {
  final int? initialRating;
  final ValueChanged<int> onRatingSelected;
  final double size;

  const StarRatingPicker({
    super.key,
    required this.initialRating,
    required this.onRatingSelected,
    this.size = 32,
  });

  @override
  State<StarRatingPicker> createState() => _StarRatingPickerState();
}

class _StarRatingPickerState extends State<StarRatingPicker> {
  late int? _rating = widget.initialRating;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= _starCount; i++)
          IconButton(
            tooltip: AppLocalizations.of(context)?.ratingStarSemanticLabel(i) ??
                '$i / $_starCount',
            icon: Icon(
              _rating != null && i <= _rating! ? Icons.star : Icons.star_border,
              color: AppTheme.accentGold,
            ),
            iconSize: widget.size,
            onPressed: () {
              setState(() => _rating = i);
              widget.onRatingSelected(i);
            },
          ),
      ],
    );
  }
}
