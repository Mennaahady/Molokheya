import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Thrown when the picked file isn't an image this build can decode (a HEIC
/// that slipped past the picker's conversion, a truncated download, a file
/// renamed to .jpg). Callers treat it as "photo skipped", never as "the cook
/// wasn't logged".
class UndecodablePhotoException implements Exception {
  const UndecodablePhotoException();

  @override
  String toString() => 'UndecodablePhotoException: the picked file is not a decodable image';
}

/// Turns a camera or gallery original into the only thing this app is ever
/// allowed to upload: a re-encoded JPEG with no metadata and a small budget.
///
/// Two independent reasons this is a decode-to-pixels-and-re-encode rather
/// than a native compressor with a "strip metadata" flag:
///
/// 1. **Privacy.** These are pictures taken inside people's homes, and phone
///    photos carry GPS. Uploading a kitchen photo with a home location on it
///    would be a serious failure, so the guarantee has to be structural, not
///    a flag on a plugin we'd be trusting. Nothing but decoded pixels and the
///    colour profile crosses from input to output, and [img.encodeJpg] omits
///    the APP1 EXIF segment entirely when `exif.isEmpty`, so the output has
///    no EXIF block at all rather than an emptied one. This encoder never
///    writes XMP either, so XMP-borne location can't survive the round trip
///    the way it can through a metadata-preserving compressor.
///
///    The one thing deliberately kept is the ICC colour profile (APP2). It
///    describes colour primaries and nothing else: no location, no device
///    serial, no timestamps. Dropping it would make a wide-gamut phone photo
///    render as sRGB and come out visibly flat, which is a real cost on a
///    picture of food and buys no privacy.
/// 2. **Data cost.** Android is 88% of the Egyptian market, much of it
///    mid-range on metered mobile data, and Storage egress is billed on the
///    way back out. A camera original is several MB; [maxLongEdge] plus the
///    quality ladder lands it in the low hundreds of KB.
///
/// Orientation is baked before the strip, because dropping EXIF also drops
/// the orientation tag: without [img.bakeOrientation] every portrait photo
/// from a phone held normally would upload sideways.
class CookedPhotoProcessor {
  /// Long edge in pixels. 1280 is comfortably above what a phone-width list
  /// row or a full-screen viewer needs on a 3x display, and far below what a
  /// modern camera produces.
  static const int maxLongEdge = 1280;

  /// What the quality ladder aims for. Not a hard cap: a busy, high-detail
  /// photo may land above it at the lowest quality we're willing to ship, and
  /// a visibly mushy photo is worse than a slightly larger one.
  static const int targetBytes = 400 * 1024;

  /// The ceiling [storage.rules] enforces server-side. Kept here so the
  /// client fails with a clear message instead of an opaque permission
  /// denial, but the rule is the actual enforcement: a client is not trusted.
  static const int maxUploadBytes = 2 * 1024 * 1024;

  /// Tried in order, first one under [targetBytes] wins. yuv420 chroma
  /// subsampling is the normal choice for photographs and roughly halves the
  /// output against the library's yuv444 default.
  static const List<int> _qualityLadder = [85, 75, 65, 55];

  /// Pure and isolate-safe: no Flutter bindings, no I/O, no statics mutated.
  /// Call it through [processCookedPhoto] on the UI side.
  static Uint8List process(Uint8List input) {
    final decoded = img.decodeImage(input);
    if (decoded == null) throw const UndecodablePhotoException();

    final upright = img.bakeOrientation(decoded);
    final resized = _fitToLongEdge(upright);

    // After every transform, because copyResize and bakeOrientation both
    // carry the source's EXIF across to their result. iccProfile is left
    // alone on purpose, see the class doc.
    resized.exif = img.ExifData();

    var encoded = img.encodeJpg(resized, quality: _qualityLadder.first, chroma: img.JpegChroma.yuv420);
    for (final quality in _qualityLadder.skip(1)) {
      if (encoded.lengthInBytes <= targetBytes) break;
      encoded = img.encodeJpg(resized, quality: quality, chroma: img.JpegChroma.yuv420);
    }
    return encoded;
  }

  /// Downscales so neither side exceeds [maxLongEdge], preserving aspect.
  /// An already-small photo is passed through untouched rather than upscaled.
  static img.Image _fitToLongEdge(img.Image image) {
    final longEdge = image.width > image.height ? image.width : image.height;
    if (longEdge <= maxLongEdge) return image;
    return image.width >= image.height
        ? img.copyResize(image, width: maxLongEdge, interpolation: img.Interpolation.average)
        : img.copyResize(image, height: maxLongEdge, interpolation: img.Interpolation.average);
  }
}

/// [CookedPhotoProcessor.process] off the UI thread. A 12MP decode in pure
/// Dart is hundreds of milliseconds on a mid-range Android, which is a
/// visible freeze on the main isolate. On web `compute` runs inline, so the
/// pause is real there, which is why the UI shows a spinner either way.
Future<Uint8List> processCookedPhoto(Uint8List input) =>
    compute(CookedPhotoProcessor.process, input);
