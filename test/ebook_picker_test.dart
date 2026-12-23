import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/data/drive_picker/picker_stub.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('books can be added on Android and iOS only', () {
    for (final platform in TargetPlatform.values) {
      debugDefaultTargetPlatformOverride = platform;
      expect(
        canAddBooks,
        platform == TargetPlatform.android || platform == TargetPlatform.iOS,
        reason: platform.name,
      );
    }
  });

  test('file picker filters PDF and EPUB on both platforms', () {
    // iOS throws without type identifiers; Android ignores them.
    expect(kEbookTypes.uniformTypeIdentifiers, [
      'com.adobe.pdf',
      'org.idpf.epub-container',
    ]);
    expect(kEbookTypes.mimeTypes, ['application/pdf', 'application/epub+zip']);
  });
}
