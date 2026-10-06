import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../data/models/ingredient.dart';
import '../l10n/app_localizations.dart';

/// Search-and-tap picker over the catalogue's ingredients. Returns the
/// chosen ingredient id, or null when dismissed.
///
/// Used by the nutrition profile for excluded ingredients. It lived inside
/// the profile screen as a private class and was extracted when a recipe
/// editor was planned. That editor was dropped on 2026-09-23 (Plus adds to
/// Free and never takes from it; user-created recipes were a misreading),
/// so this is the only caller, but a search box with its own file is still
/// easier to test than one buried in a 900-line screen.
class IngredientPickerDialog extends StatefulWidget {
  final List<Ingredient> ingredients;
  final String languageCode;

  const IngredientPickerDialog({super.key, required this.ingredients, required this.languageCode});

  static Future<String?> show(
    BuildContext context, {
    required List<Ingredient> ingredients,
    required String languageCode,
  }) {
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => IngredientPickerDialog(ingredients: ingredients, languageCode: languageCode),
    );
  }

  @override
  State<IngredientPickerDialog> createState() => _IngredientPickerDialogState();
}

class _IngredientPickerDialogState extends State<IngredientPickerDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final normalized = _query.trim().toLowerCase();
    final results = normalized.isEmpty
        ? widget.ingredients
        : widget.ingredients.where((i) => i.name(widget.languageCode).toLowerCase().contains(normalized)).toList();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.cardRadius)),
      child: SizedBox(
        width: 400,
        height: 500,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                autofocus: true,
                decoration: InputDecoration(hintText: l10n.searchIngredientHint, prefixIcon: const Icon(Icons.search)),
                onChanged: (v) => setState(() => _query = v),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: results.length,
                  itemBuilder: (context, index) {
                    final ingredient = results[index];
                    return ListTile(
                      title: Text(ingredient.name(widget.languageCode)),
                      onTap: () => Navigator.of(context).pop(ingredient.id),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
