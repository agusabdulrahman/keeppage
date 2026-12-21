import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:pdfrx/pdfrx.dart';

import 'epub/epub_parser.dart';

/// Width of stored cover thumbnails; the grid shows them at most ~240px.
const int kCoverWidth = 360;

/// Matches the covers bucket limit (see the covers migration).
const int kMaxCoverBytes = 200 * 1024;

/// JPEG under [kMaxCoverBytes]: quality 80, lowered step by step if needed.
Uint8List compressJpeg(img.Image image) {
  var quality = 80;
  var jpeg = img.encodeJpg(image, quality: quality);
  while (jpeg.length >= kMaxCoverBytes && quality > 30) {
    quality -= 10;
    jpeg = img.encodeJpg(image, quality: quality);
  }
  return jpeg;
}

/// What a book file says about itself: used to replace the file-name title
/// and the generated gradient cover.
class BookFileInfo {
  const BookFileInfo({this.title, this.author, this.coverJpeg, this.pages});

  final String? title;
  final String? author;
  final Uint8List? coverJpeg;

  /// Page count (PDF only).
  final int? pages;
}

/// Shrinks any picture (JPEG/PNG/GIF/WebP) to a [kCoverWidth] JPEG.
Uint8List? coverThumbnail(Uint8List picture) {
  final decoded = img.decodeImage(picture);
  if (decoded == null) return null;
  final small = decoded.width > kCoverWidth
      ? img.copyResize(decoded, width: kCoverWidth)
      : decoded;
  return compressJpeg(small);
}

/// JPEG from raw BGRA pixels (a rendered PDF page).
Uint8List bgraToJpeg((Uint8List, int, int) page) {
  final (pixels, width, height) = page;
  final image = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: pixels.buffer,
    numChannels: 4,
    order: img.ChannelOrder.bgra,
  );
  return compressJpeg(image);
}

EpubInfo? _safeEpubInfo(Uint8List bytes) {
  try {
    return readEpubInfo(bytes);
  } on EpubFormatException {
    return null;
  }
}

Future<BookFileInfo> readBookFileInfo(Uint8List bytes, String format) async {
  if (format.toLowerCase() == 'epub') {
    final info = await compute(_safeEpubInfo, bytes);
    if (info == null) return const BookFileInfo();
    final cover = info.cover;
    return BookFileInfo(
      title: info.title,
      author: info.author,
      coverJpeg: cover == null ? null : await compute(coverThumbnail, cover),
    );
  }
  return _pdfInfo(bytes);
}

/// Renders the first PDF page as the cover.
Future<BookFileInfo> _pdfInfo(Uint8List bytes) async {
  final doc = await PdfDocument.openData(bytes, sourceName: 'cover');
  try {
    if (doc.pages.isEmpty) return const BookFileInfo();
    final page = doc.pages.first;
    final height = (kCoverWidth * page.height / page.width).round();
    final image = await page.render(
      width: kCoverWidth,
      height: height,
      fullWidth: kCoverWidth.toDouble(),
      fullHeight: height.toDouble(),
      backgroundColor: 0xffffffff,
    );
    if (image == null) return BookFileInfo(pages: doc.pages.length);
    try {
      final jpeg = await compute(bgraToJpeg, (
        Uint8List.fromList(image.pixels),
        image.width,
        image.height,
      ));
      return BookFileInfo(coverJpeg: jpeg, pages: doc.pages.length);
    } finally {
      image.dispose();
    }
  } finally {
    await doc.dispose();
  }
}
