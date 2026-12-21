import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pustakadrive/data/covers.dart';

void main() {
  test('shrinks a large picture to a cover-width JPEG', () {
    final big = img.encodePng(img.Image(width: 1200, height: 1800));
    final jpeg = coverThumbnail(big)!;
    final out = img.decodeJpg(jpeg)!;
    expect(out.width, kCoverWidth);
    expect(out.height, 540);
  });

  test('keeps covers under the 200 KB bucket limit', () {
    // Random noise compresses badly: the worst case for JPEG size.
    final noisy = img.Image(width: kCoverWidth, height: 540);
    var seed = 7;
    for (final p in noisy) {
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      p.setRgb(seed & 255, (seed >> 8) & 255, (seed >> 16) & 255);
    }
    expect(compressJpeg(noisy).length, lessThan(kMaxCoverBytes));
  });

  test('returns null for bytes that are not a picture', () {
    expect(coverThumbnail(Uint8List.fromList([1, 2, 3])), isNull);
  });

  test('encodes rendered BGRA pixels with the right colors', () {
    // One blue pixel in BGRA order.
    final jpeg = bgraToJpeg((Uint8List.fromList([255, 0, 0, 255]), 1, 1));
    final px = img.decodeJpg(jpeg)!.getPixel(0, 0);
    expect(px.b, greaterThan(200));
    expect(px.r, lessThan(60));
  });
}
