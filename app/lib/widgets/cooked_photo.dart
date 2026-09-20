import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/services/cooked_photo_storage.dart';
import '../l10n/app_localizations.dart';

/// One user's photo of one cooked meal, fetched by Storage object path.
///
/// [fallback] is what shows while the bytes are in flight and if the object
/// turns out to be gone (an upload cut off after the document was written, a
/// photo deleted on another device). Callers pass whatever they already show
/// for an entry with no photo, so a missing photo degrades into the ordinary
/// no-photo row rather than into an error.
///
/// Note what this deliberately isn't: there is no drawn or generated stand-in
/// for a dish without a photo. Three attempts at that have been made and
/// abandoned in this project, the last on 2026-09-20, for reading as AI and
/// as human-irrelevant. Type, the category colour and empty space only.
class CookedPhoto extends ConsumerWidget {
  final String path;
  final double size;
  final Widget fallback;
  final BorderRadius borderRadius;

  const CookedPhoto({
    super.key,
    required this.path,
    required this.size,
    required this.fallback,
    this.borderRadius = const BorderRadius.all(Radius.circular(10)),
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final bytes = ref.watch(cookedPhotoProvider(path));

    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        width: size,
        height: size,
        child: bytes.when(
          loading: () => fallback,
          error: (error, stackTrace) => fallback,
          data: (data) => data == null
              ? fallback
              : Semantics(
                  label: l10n.cookedPhotoSemanticLabel,
                  image: true,
                  child: Image.memory(data, fit: BoxFit.cover, gaplessPlayback: true),
                ),
        ),
      ),
    );
  }
}

/// Tap-to-enlarge for a photo already on screen. Plain and modal on purpose:
/// this is a private cooking diary, so there is nothing to share, react to or
/// caption here, and an action bar would only imply otherwise.
class CookedPhotoViewer extends ConsumerWidget {
  final String path;

  const CookedPhotoViewer({super.key, required this.path});

  static Future<void> show(BuildContext context, String path) => showDialog<void>(
        context: context,
        builder: (_) => CookedPhotoViewer(path: path),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final bytes = ref.watch(cookedPhotoProvider(path));

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 200),
            child: bytes.when(
              loading: () => const Padding(padding: EdgeInsets.all(48), child: CircularProgressIndicator()),
              error: (error, stackTrace) => Padding(
                padding: const EdgeInsets.all(32),
                child: Text(l10n.photoUnreadableMessage, textAlign: TextAlign.center),
              ),
              data: (data) => data == null
                  ? Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(l10n.photoUnreadableMessage, textAlign: TextAlign.center),
                    )
                  : Semantics(
                      label: l10n.cookedPhotoSemanticLabel,
                      image: true,
                      child: Image.memory(data, fit: BoxFit.contain),
                    ),
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: Material(
              color: Colors.black38,
              shape: const CircleBorder(),
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The camera-or-gallery choice, as a sheet rather than a dialog so the two
/// options sit under the thumb on a phone.
///
/// Returns null when the sheet is dismissed, which is a normal outcome: the
/// photo is optional everywhere it is offered.
Future<CookedPhotoSource?> showCookedPhotoSourceSheet(BuildContext context) {
  final l10n = AppLocalizations.of(context)!;

  return showModalBottomSheet<CookedPhotoSource>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(l10n.takePhotoCta),
            onTap: () => Navigator.of(sheetContext).pop(CookedPhotoSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(l10n.choosePhotoCta),
            onTap: () => Navigator.of(sheetContext).pop(CookedPhotoSource.gallery),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Text(
              l10n.photoPrivateNote,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    ),
  );
}

enum CookedPhotoSource { camera, gallery }
