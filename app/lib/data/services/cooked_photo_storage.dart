import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/cooked_meal_entry.dart';

/// Whether the app offers to attach a photo to a cooked meal.
///
/// False because Firebase Storage has never been provisioned on the
/// `molokheyaapp` project: there is no bucket, so every upload fails and the
/// user is shown a generic "upload failed" that reads like their fault. The
/// feature itself is finished and tested; only the bucket is missing, and
/// creating it is a console action with a permanent region choice that only
/// the project owner can make.
///
/// Offering something that cannot work is worse than not offering it, so the
/// prompt is withheld until it can. Logging a cook and rating it are
/// untouched, which is everything that dialog did before photos existed.
///
/// To turn it on: create the bucket, then flip this to true and run
/// `npx firebase-tools deploy --only storage` in the same pass. A fresh
/// bucket starts permissive and `storage.rules` is default-deny, so the two
/// belong together. Nothing else needs changing; no data has been written
/// that this hides, because none can exist yet.
///
/// THIS FLAG AND THE STORE DECLARATIONS MOVE TOGETHER. As of 2026-09-22 they
/// agree on "off": `PrivacyInfo.xcprivacy` no longer declares PhotosorVideos,
/// the App Privacy table in docs/APP_STORE_LISTING.md has no photo row, and
/// the review notes no longer tell the reviewer the app does photos.
///
/// So flipping this to true alone ships photo collection Apple was never told
/// about, which is the expensive direction. Restore all three in the same
/// commit, along with `landing/privacy.html`, which currently describes no
/// photo collection. Going the other way is expensive too: a reviewer looking
/// for a button that is not there files "does not function as described".
/// See the decisions section of docs/IOS_LAUNCH.md.
const bool kCookedPhotosEnabled = false;

/// The only thing in this app that touches Firebase Storage.
///
/// Reads go through [Reference.getData] rather than [Reference.getDownloadURL]
/// on purpose. A download URL is a long-lived, tokenised link that anyone
/// holding it can fetch without signing in, so minting one for a private
/// kitchen photo would create a shareable handle to something the product has
/// promised is not shareable. `getData` carries the user's auth instead, which
/// means the Storage rules are evaluated on every single read and the photo is
/// exactly as private as the document that points at it.
///
/// The cost of that choice is no HTTP caching, which [_recentlyRead] covers
/// for the case that actually matters: scrolling History up and down.
class CookedPhotoStorage {
  final FirebaseStorage _storage;

  CookedPhotoStorage(this._storage);

  /// Comfortably above anything [CookedPhotoProcessor] can produce and equal
  /// to the Storage rule's own ceiling, so a photo that somehow got past both
  /// fails loudly here instead of streaming an unbounded body into memory.
  static const int _maxDownloadBytes = 2 * 1024 * 1024;

  /// A small most-recently-used cache of decoded photo bytes. History builds
  /// its rows lazily, so scrolling back up would otherwise re-download every
  /// photo that scrolled off, and Storage egress is billed. Capped rather
  /// than unbounded because the list grows for the life of the account: at a
  /// few hundred KB a photo, sixteen entries is a handful of megabytes.
  static const int _cacheCapacity = 16;
  final Map<String, Uint8List> _recentlyRead = <String, Uint8List>{};

  Reference _refFor(String path) => _storage.ref(path);

  /// Uploads the already-processed bytes. Deliberately takes bytes and not a
  /// file: everything that reaches Storage has been through
  /// [CookedPhotoProcessor] first, and there is no overload that would let a
  /// camera original slip past it.
  ///
  /// The content type is set explicitly because the Storage rule checks it,
  /// and `private` caching because these are not shared objects.
  Future<String> upload(String uid, String entryId, Uint8List bytes) async {
    final path = CookedMealEntry.photoPathFor(uid, entryId);
    await _refFor(path).putData(
      bytes,
      SettableMetadata(contentType: 'image/jpeg', cacheControl: 'private, max-age=31536000'),
    );
    _remember(path, bytes);
    return path;
  }

  /// Null when the object is gone rather than throwing, because a dangling
  /// pointer is a normal thing to meet: an upload can be interrupted after
  /// the document was written, and a photo deleted on one device is still
  /// referenced by a stale document on another until the stream catches up.
  /// Callers render the no-photo state for null and carry on.
  Future<Uint8List?> read(String path) async {
    final cached = _recentlyRead.remove(path);
    if (cached != null) {
      _recentlyRead[path] = cached; // reinserting moves it to most-recent
      return cached;
    }
    try {
      final bytes = await _refFor(path).getData(_maxDownloadBytes);
      if (bytes != null) _remember(path, bytes);
      return bytes;
    } on FirebaseException catch (error) {
      if (error.code == 'object-not-found') return null;
      rethrow;
    }
  }

  /// Swallows a missing object, because "there is no photo at this path" is
  /// the state the caller wanted anyway. Anything else is rethrown so a
  /// genuine failure doesn't silently leave a billable orphan behind.
  Future<void> delete(String path) async {
    _recentlyRead.remove(path);
    try {
      await _refFor(path).delete();
    } on FirebaseException catch (error) {
      if (error.code == 'object-not-found') return;
      rethrow;
    }
  }

  void _remember(String path, Uint8List bytes) {
    _recentlyRead.remove(path);
    _recentlyRead[path] = bytes;
    while (_recentlyRead.length > _cacheCapacity) {
      _recentlyRead.remove(_recentlyRead.keys.first);
    }
  }
}

final cookedPhotoStorageProvider = Provider<CookedPhotoStorage>(
  (ref) => CookedPhotoStorage(FirebaseStorage.instance),
);

/// The bytes for one photo, keyed by object path.
///
/// Not auto-disposed: [CookedPhotoStorage] already bounds what it holds, and
/// letting the provider drop its value on every scroll would defeat that
/// cache and re-download the photo. A null value means the object is gone,
/// which rows render as no photo rather than as an error.
final cookedPhotoProvider = FutureProvider.family<Uint8List?, String>(
  (ref, path) => ref.watch(cookedPhotoStorageProvider).read(path),
);
