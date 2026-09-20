import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:molokheya/core/images/cooked_photo_processor.dart';

/// The APP1 marker payload every EXIF block starts with. A JPEG that carries
/// metadata contains these six bytes; one that doesn't, doesn't. Searching
/// the raw output for it is deliberately independent of the image library's
/// own parser: if the library ever started writing a block we believed was
/// empty, a parser-based assertion would happily agree with itself, and this
/// one wouldn't.
final _exifSignature = Uint8List.fromList('Exif\x00\x00'.codeUnits);

bool _containsExifSegment(Uint8List bytes) {
  outer:
  for (var i = 0; i <= bytes.length - _exifSignature.length; i++) {
    for (var j = 0; j < _exifSignature.length; j++) {
      if (bytes[i + j] != _exifSignature[j]) continue outer;
    }
    return true;
  }
  return false;
}

/// GPS coordinates are stored as three rationals (degrees, minutes,
/// seconds), but the `image` package doesn't export the `Rational` type its
/// list constructor takes, so the components are borrowed off single-value
/// rationals. Contorted, but it produces a genuine three-component GPS tag
/// rather than a plausible-looking one-component stand-in.
img.IfdValueRational _dms(int degrees, int minutes, int seconds) {
  final value = img.IfdValueRational(degrees, 1);
  value.value.add(img.IfdValueRational(minutes, 1).value.first);
  value.value.add(img.IfdValueRational(seconds, 1).value.first);
  return value;
}

/// A JPEG that carries what a phone camera actually attaches: GPS latitude
/// and longitude (these put the photo in Cairo), the make and model, and an
/// orientation tag. Built rather than checked in so the test states its own
/// fixture, and asserted to be genuinely EXIF-bearing below before anything
/// is concluded from its absence afterwards.
Uint8List _photoWithGpsExif({
  int orientation = 1,
  int width = 2400,
  int height = 1800,
  bool withIccProfile = false,
}) {
  final image = img.Image(width: width, height: height);
  // Something with real detail, so the quality ladder has actual work to do
  // rather than compressing a flat fill down to nothing.
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      image.setPixelRgb(x, y, (x * 7 + y * 3) % 256, (x * 13) % 256, (y * 11 + x) % 256);
    }
  }

  image.exif.imageIfd['Make'] = 'Molokheya';
  image.exif.imageIfd['Model'] = 'Test Handset';
  image.exif.imageIfd.orientation = orientation;

  final gps = image.exif.gpsIfd;
  gps[0x0001] = img.IfdValueAscii('N');
  gps[0x0002] = _dms(30, 2, 0);
  gps[0x0003] = img.IfdValueAscii('E');
  gps[0x0004] = _dms(31, 14, 0);

  if (withIccProfile) {
    image.iccProfile = img.IccProfile(
      'displayP3',
      img.IccProfileCompression.none,
      Uint8List.fromList(List<int>.generate(256, (i) => i)),
    );
  }

  return img.encodeJpg(image, quality: 92);
}

void main() {
  group('the fixture itself', () {
    test('really does carry GPS, so the stripping assertions mean something', () {
      final original = _photoWithGpsExif();

      expect(_containsExifSegment(original), isTrue, reason: 'fixture should have an APP1 EXIF segment');

      final reparsed = img.decodeJpg(original)!;
      expect(reparsed.exif.isEmpty, isFalse);
      expect(reparsed.exif.gpsIfd.isEmpty, isFalse);
      expect(reparsed.exif.gpsIfd[0x0002], isNotNull, reason: 'fixture should have GPSLatitude');
      expect(reparsed.exif.gpsIfd[0x0004], isNotNull, reason: 'fixture should have GPSLongitude');
    });
  });

  group('metadata stripping', () {
    test('the processed photo has no EXIF segment at all', () {
      final processed = CookedPhotoProcessor.process(_photoWithGpsExif());

      expect(_containsExifSegment(processed), isFalse,
          reason: 'an uploaded kitchen photo must not carry a metadata block');
    });

    test('the processed photo parses back with no GPS and no camera identity', () {
      final processed = CookedPhotoProcessor.process(_photoWithGpsExif());
      final reparsed = img.decodeJpg(processed)!;

      expect(reparsed.exif.isEmpty, isTrue);
      expect(reparsed.exif.gpsIfd.isEmpty, isTrue);
      expect(reparsed.exif.gpsIfd[0x0002], isNull);
      expect(reparsed.exif.gpsIfd[0x0004], isNull);
      expect(reparsed.exif.imageIfd['Make'], isNull);
      expect(reparsed.exif.imageIfd['Model'], isNull);
    });
  });

  group('the colour profile', () {
    test('is kept, which is a decision and not an oversight', () {
      // ICC (APP2) carries colour primaries and a profile description, never
      // location or device identity, so keeping it costs no privacy. Dropping
      // it would render a wide-gamut phone photo as sRGB and leave food
      // looking washed out. If this ever starts failing, someone has changed
      // that trade rather than found a leak.
      final original = _photoWithGpsExif(width: 1600, height: 1200, withIccProfile: true);
      expect(img.decodeJpg(original)!.iccProfile, isNotNull, reason: 'fixture should carry an ICC profile');

      final processed = CookedPhotoProcessor.process(original);

      expect(img.decodeJpg(processed)!.iccProfile, isNotNull);
    });
  });

  group('orientation', () {
    test('is baked into the pixels before the tag is dropped', () {
      // Orientation 6 means "rotate 90 degrees to display upright", so a
      // landscape 2400x1800 original is really a portrait photo. Dropping
      // the tag without baking would upload it lying on its side.
      final processed = CookedPhotoProcessor.process(
        _photoWithGpsExif(orientation: 6, width: 2400, height: 1800),
      );
      final decoded = img.decodeJpg(processed)!;

      expect(decoded.height, greaterThan(decoded.width),
          reason: 'a photo tagged orientation 6 should come out portrait');
    });

    test('leaves an already-upright photo alone', () {
      final processed = CookedPhotoProcessor.process(
        _photoWithGpsExif(orientation: 1, width: 2400, height: 1800),
      );
      final decoded = img.decodeJpg(processed)!;

      expect(decoded.width, greaterThan(decoded.height));
    });
  });

  group('size budget', () {
    test('caps the long edge and keeps the aspect ratio', () {
      final decoded = img.decodeJpg(CookedPhotoProcessor.process(_photoWithGpsExif(width: 4000, height: 3000)))!;

      expect(decoded.width, CookedPhotoProcessor.maxLongEdge);
      expect(decoded.height, 960); // 4000x3000 is 4:3, so 1280 wide is 960 tall
    });

    test('caps the long edge on a portrait photo too', () {
      final decoded = img.decodeJpg(CookedPhotoProcessor.process(_photoWithGpsExif(width: 3000, height: 4000)))!;

      expect(decoded.height, CookedPhotoProcessor.maxLongEdge);
      expect(decoded.width, 960);
    });

    test('does not upscale a photo that is already small', () {
      final decoded = img.decodeJpg(CookedPhotoProcessor.process(_photoWithGpsExif(width: 640, height: 480)))!;

      expect(decoded.width, 640);
      expect(decoded.height, 480);
    });

    test('lands well under what the Storage rule will accept', () {
      final processed = CookedPhotoProcessor.process(_photoWithGpsExif(width: 4000, height: 3000));

      expect(processed.lengthInBytes, lessThan(CookedPhotoProcessor.maxUploadBytes));
    });
  });

  test('a file that is not an image is rejected rather than uploaded', () {
    final notAnImage = Uint8List.fromList('this is not a photograph'.codeUnits);

    expect(() => CookedPhotoProcessor.process(notAnImage), throwsA(isA<UndecodablePhotoException>()));
  });
}
