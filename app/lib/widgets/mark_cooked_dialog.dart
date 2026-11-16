import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../core/images/cooked_photo_processor.dart';
import '../core/review/review_prompt.dart';
import '../data/repositories/cooked_meal_repository.dart';
import '../data/repositories/plan_repository.dart';
import '../data/services/cooked_photo_storage.dart';
import '../l10n/app_localizations.dart';
import 'cooked_photo.dart';
import 'star_rating.dart';

/// Shown right after logging a "cooked" entry (see meal_card.dart,
/// planned_meal_card.dart and cooked_section.dart) — rating is optional, so
/// "Skip" is just as valid a dismissal as picking a star and saving.
///
/// The photo is offered here, and only here, because this is the one moment
/// all three logging paths already funnel through, and because it is the
/// moment the food is actually in front of the person. It is offered the same
/// way the rating is: on top of an entry that has already been written, never
/// as something to get past. A photo that fails to upload costs the user the
/// photo and nothing else.
class MarkCookedDialog extends ConsumerStatefulWidget {
  final String entryId;

  const MarkCookedDialog({super.key, required this.entryId});

  static Future<void> show(BuildContext context, String entryId) async {
    // Read before the await: the context may be gone when the dialog closes.
    final container = ProviderScope.containerOf(context, listen: false);
    await showDialog<void>(
      context: context,
      builder: (_) => MarkCookedDialog(entryId: entryId),
    );
    // A meal cooked is the best moment to ask for a rating (see ReviewPrompt).
    container.read(reviewPromptProvider).noteCooked();
  }

  @override
  ConsumerState<MarkCookedDialog> createState() => _MarkCookedDialogState();
}

class _MarkCookedDialogState extends ConsumerState<MarkCookedDialog> {
  int? _selected;

  /// Set once the bytes are in the bucket and the document points at them.
  /// Until then there is nothing to show, because the only preview worth
  /// showing is the thing that was actually stored.
  String? _photoPath;
  bool _uploading = false;
  String? _photoError;

  Future<void> _pickPhoto() async {
    final l10n = AppLocalizations.of(context)!;
    final source = await showCookedPhotoSourceSheet(context);
    if (source == null || !mounted) return;

    final XFile? picked;
    try {
      picked = await ImagePicker().pickImage(
        source: source == CookedPhotoSource.camera ? ImageSource.camera : ImageSource.gallery,
        // No maxWidth/maxHeight: the plugin's own resize path has a history of
        // rotating photos wrongly, and CookedPhotoProcessor has to bake
        // orientation itself anyway before it drops the EXIF that describes
        // it. One place decides how a photo is transformed, and it is ours.
        //
        // requestFullMetadata: false asks iOS for the image without its
        // metadata, so on that platform the GPS is gone before it ever
        // reaches us and the picker needs less of the photo library. The
        // stripping in the processor is what actually guarantees it, on
        // every platform; this just narrows the window.
        requestFullMetadata: false,
      );
    } catch (error) {
      // A denied camera or library permission surfaces as a PlatformException.
      // Nothing is broken and nothing is lost, so say what happened and leave
      // the "Add a photo" button exactly where it was.
      if (mounted) setState(() => _photoError = l10n.photoUploadFailedMessage);
      return;
    }
    if (picked == null || !mounted) return;

    setState(() {
      _uploading = true;
      _photoError = null;
    });

    try {
      final bytes = await picked.readAsBytes();
      final uid = ref.read(currentUidProvider);
      final path = await ref.read(cookedMealRepositoryProvider).attachPhoto(uid, widget.entryId, bytes);
      // Deliberately not guarded before the await above: if the dialog was
      // dismissed mid-upload the photo should still land on the entry, so the
      // work is left to finish and only the setState is skipped.
      if (!mounted) return;
      setState(() {
        _photoPath = path;
        _uploading = false;
      });
    } on UndecodablePhotoException {
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _photoError = l10n.photoUnreadableMessage;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _photoError = l10n.photoUploadFailedMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      scrollable: true,
      title: Text(l10n.rateMealTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.rateMealPrompt),
          const SizedBox(height: 8),
          StarRatingPicker(
            initialRating: _selected,
            onRatingSelected: (rating) => setState(() => _selected = rating),
          ),
          // The divider goes with it, or an empty rule sits under the stars
          // pointing at nothing.
          if (kCookedPhotosEnabled) ...[
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 12),
            _buildPhotoRow(context, l10n, theme),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.skipRatingCta),
        ),
        FilledButton(
          onPressed: _selected == null
              ? null
              : () {
                  final uid = ref.read(currentUidProvider);
                  ref.read(cookedMealRepositoryProvider).setRating(uid, widget.entryId, _selected!);
                  Navigator.of(context).pop();
                },
          child: Text(l10n.saveRatingCta),
        ),
      ],
    );
  }

  Widget _buildPhotoRow(BuildContext context, AppLocalizations l10n, ThemeData theme) {
    if (_uploading) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 12),
          Flexible(child: Text(l10n.photoUploadingLabel, style: theme.textTheme.bodyMedium)),
        ],
      );
    }

    final path = _photoPath;
    if (path != null) {
      return Row(
        children: [
          InkWell(
            onTap: () => CookedPhotoViewer.show(context, path),
            child: CookedPhoto(
              path: path,
              size: 56,
              fallback: ColoredBox(color: theme.colorScheme.surfaceContainerHighest),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.photoPrivateNote,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                TextButton(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 32)),
                  onPressed: _pickPhoto,
                  child: Text(l10n.changePhotoCta),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.photo_camera_outlined),
          label: Text(l10n.addPhotoCta),
          onPressed: _pickPhoto,
        ),
        if (_photoError != null) ...[
          const SizedBox(height: 8),
          Text(
            _photoError!,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}
