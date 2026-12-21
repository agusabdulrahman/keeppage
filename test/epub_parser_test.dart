import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/data/epub/epub_parser.dart';

Uint8List _epub(Map<String, String> files) {
  final archive = Archive();
  for (final e in files.entries) {
    archive.addFile(ArchiveFile.bytes(e.key, utf8.encode(e.value)));
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

const _container = '''<?xml version="1.0"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
  <rootfiles>
    <rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/>
  </rootfiles>
</container>''';

const _opf = '''<?xml version="1.0"?>
<package xmlns="http://www.idpf.org/2007/opf" version="3.0">
  <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
    <dc:title>Filosofi Teras</dc:title>
    <dc:creator>Henry Manampiring</dc:creator>
  </metadata>
  <manifest>
    <item id="cover" href="cover.xhtml" media-type="application/xhtml+xml"/>
    <item id="c1" href="text/bab%201.xhtml" media-type="application/xhtml+xml"/>
    <item id="c2" href="text/bab2.xhtml" media-type="application/xhtml+xml"/>
  </manifest>
  <spine>
    <itemref idref="cover"/>
    <itemref idref="c1"/>
    <itemref idref="c2"/>
  </spine>
</package>''';

void main() {
  test('reads metadata and chapters in spine order', () {
    final book = parseEpub(
      _epub({
        'META-INF/container.xml': _container,
        'OEBPS/content.opf': _opf,
        'OEBPS/cover.xhtml': '<html><body><img src="c.jpg"/></body></html>',
        'OEBPS/text/bab 1.xhtml':
            '<html><body><h1>Bab 1 — Dikotomi Kendali</h1>'
            '<p>Prinsip   paling\n fundamental.</p>'
            '<blockquote><p>Kutipan.</p></blockquote></body></html>',
        'OEBPS/text/bab2.xhtml':
            '<html><body><div>Teks tanpa paragraf.</div></body></html>',
      }),
    );

    expect(book.title, 'Filosofi Teras');
    expect(book.author, 'Henry Manampiring');
    // The cover (image only) is skipped.
    expect(book.chapters, hasLength(2));
    final ch1 = book.chapters[0];
    expect(ch1.title, 'Bab 1 — Dikotomi Kendali');
    expect(ch1.blocks.map((b) => b.type), [
      EpubBlockType.heading,
      EpubBlockType.paragraph,
      EpubBlockType.quote,
    ]);
    expect(ch1.blocks[1].text, 'Prinsip paling fundamental.');
    expect(book.chapters[1].title, 'Bab 2');
    expect(book.chapters[1].blocks.single.text, 'Teks tanpa paragraf.');
  });

  test('finds the cover image (EPUB 3 property and EPUB 2 meta)', () {
    final png = [0x89, 0x50, 0x4E, 0x47, 1, 2, 3];
    Uint8List withCover(String opf) {
      final archive = Archive()
        ..addFile(
          ArchiveFile.bytes('META-INF/container.xml', utf8.encode(_container)),
        )
        ..addFile(ArchiveFile.bytes('OEBPS/content.opf', utf8.encode(opf)))
        ..addFile(ArchiveFile.bytes('OEBPS/img/front.png', png));
      return Uint8List.fromList(ZipEncoder().encode(archive));
    }

    final epub3 = readEpubInfo(
      withCover(
        '<package><metadata><title>T</title><creator>A</creator></metadata>'
        '<manifest><item id="x" href="img/front.png" media-type="image/png" '
        'properties="cover-image"/></manifest></package>',
      ),
    );
    expect(epub3.cover, png);
    expect(epub3.title, 'T');
    expect(epub3.author, 'A');

    final epub2 = readEpubInfo(
      withCover(
        '<package><metadata><meta name="cover" content="pic"/></metadata>'
        '<manifest><item id="pic" href="img/front.png" '
        'media-type="image/png"/></manifest></package>',
      ),
    );
    expect(epub2.cover, png);

    final none = readEpubInfo(
      withCover('<package><metadata/><manifest/></package>'),
    );
    expect(none.cover, isNull);
  });

  test('rejects files that are not EPUB', () {
    expect(
      () => parseEpub(Uint8List.fromList([1, 2, 3])),
      throwsA(isA<EpubFormatException>()),
    );
    expect(
      () => parseEpub(_epub({'hello.txt': 'hi'})),
      throwsA(isA<EpubFormatException>()),
    );
  });
}
