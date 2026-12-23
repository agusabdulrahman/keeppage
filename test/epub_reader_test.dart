import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/data/library_controller.dart';
import 'package:pustakadrive/data/models.dart';
import 'package:pustakadrive/pages/epub_reader_page.dart';

Uint8List _sampleEpub() {
  final files = {
    'META-INF/container.xml':
        '<container><rootfiles><rootfile full-path="content.opf"/>'
        '</rootfiles></container>',
    'content.opf':
        '<package><metadata><title>Atomic</title><creator>James Clear'
        '</creator></metadata><manifest>'
        '<item id="a" href="a.xhtml"/><item id="b" href="b.xhtml"/>'
        '</manifest><spine><itemref idref="a"/><itemref idref="b"/>'
        '</spine></package>',
    'a.xhtml':
        '<html><body><h1>Bab Satu</h1><p>Isi bab satu.</p></body></html>',
    'b.xhtml': '<html><body><h1>Bab Dua</h1><p>Isi bab dua.</p></body></html>',
  };
  final archive = Archive();
  for (final e in files.entries) {
    archive.addFile(ArchiveFile.bytes(e.key, utf8.encode(e.value)));
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

Book _book() => Book(
  id: 'b1',
  title: 'Atomic Habits',
  author: '',
  format: 'EPUB',
  category: 'Pengembangan Diri',
  totalPages: 0,
  currentPage: 0,
  lastRead: 'Belum pernah',
  timeLeft: '',
  tags: const [],
  coverColors: const [Colors.teal, Colors.teal, Colors.black],
  accentLabel: 'HABIT',
  driveFileId: 'file1',
  pages: const [],
  isRemote: true,
);

void main() {
  test('EpubPosition parses, prints and gives book percent', () {
    final p = EpubPosition.parse('1:0.5');
    expect(p.chapter, 1);
    expect(p.fraction, 0.5);
    expect(p.percentOf(4), 37.5);
    expect(p.toString(), '1:0.500');
    expect(EpubPosition.parse(null).chapter, 0);
    expect(EpubPosition.parse('rusak').fraction, 0);
  });

  testWidgets('shows chapters, moves between them and saves progress', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final saves = <String>[];
    String? author;
    final book = _book();
    await tester.pumpWidget(
      MaterialApp(
        home: EpubReaderPage(
          controller: LibraryController(),
          book: book,
          loadBytes: () async => _sampleEpub(),
          onProgress: (chapter, chapters, percent, cfi) =>
              saves.add('$chapter/$chapters $cfi'),
          onAuthor: (a) => author = a,
          onReauth: () {},
        ),
      ),
    );
    // The EPUB is parsed in a background isolate: wait in real time.
    for (
      var i = 0;
      i < 50 && find.text('Isi bab satu.').evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    await tester.pump();

    expect(find.text('Isi bab satu.'), findsOneWidget);
    expect(find.text('Bab 1 / 2 · 0%'), findsOneWidget);
    expect(author, 'James Clear');

    await tester.tap(find.byKey(const Key('reader-next')));
    await tester.pumpAndSettle();
    expect(find.text('Isi bab dua.'), findsOneWidget);

    // Progress is saved after a short pause.
    await tester.pump(const Duration(seconds: 2));
    expect(saves.last, startsWith('2/2 1:'));
    expect(book.lastEpubCfi, startsWith('1:'));
  });

  testWidgets('a saved highlight is coloured in the text', (tester) async {
    final controller = LibraryController()
      ..replaceHighlights(const [
        Highlight(
          bookId: 'b1',
          bookTitle: 'Atomic Habits',
          author: '',
          page: 1,
          accent: Colors.blue,
          quote: 'bab satu',
          note: '',
          date: '',
        ),
      ]);
    await tester.pumpWidget(
      MaterialApp(
        home: EpubReaderPage(
          controller: controller,
          book: _book(),
          loadBytes: () async => _sampleEpub(),
          onProgress: (_, _, _, _) {},
          onReauth: () {},
        ),
      ),
    );
    for (
      var i = 0;
      i < 50 && find.text('Isi bab satu.').evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }

    String? coloured() {
      final span = tester.widget<Text>(find.text('Isi bab satu.')).textSpan;
      String? found;
      span?.visitChildren((s) {
        if (s is TextSpan && s.style?.backgroundColor != null) found = s.text;
        return true;
      });
      return found;
    }

    expect(coloured(), 'bab satu');

    // Deleting it (from Catatan) removes the colour.
    controller.replaceHighlights(const []);
    await tester.pump();
    expect(coloured(), isNull);
  });

  testWidgets('opening at a highlight keeps the saved position', (
    tester,
  ) async {
    final saves = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: EpubReaderPage(
          controller: LibraryController(),
          book: _book()..lastEpubCfi = '0:0.000',
          initialPosition: '1:0.000',
          loadBytes: () async => _sampleEpub(),
          onProgress: (_, _, _, cfi) => saves.add(cfi),
          onReauth: () {},
        ),
      ),
    );
    for (
      var i = 0;
      i < 50 && find.text('Isi bab dua.').evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    expect(find.text('Isi bab dua.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(saves, isEmpty);

    expect(find.text('Kembali ke Bab 1'), findsOneWidget);

    // Back to where the user was; saving is normal again.
    await tester.tap(find.byKey(const Key('reader-return')));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Isi bab satu.'), findsOneWidget);
    expect(find.byKey(const Key('reader-return')), findsNothing);
    expect(saves.last, startsWith('0:'));
  });

  testWidgets('selecting text saves a highlight with color and note', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final saved = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: EpubReaderPage(
          controller: LibraryController(),
          book: _book(),
          loadBytes: () async => _sampleEpub(),
          onProgress: (_, _, _, _) {},
          onReauth: () {},
          onHighlight: (quote, choice, chapter, cfi) async =>
              saved.add('$quote|${choice.color}|${choice.note}|$chapter|$cfi'),
        ),
      ),
    );
    for (
      var i = 0;
      i < 50 && find.text('Isi bab satu.').evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('epub-highlight')), findsNothing);

    // Select with a mouse drag across the paragraph, as on web.
    final text = find.text('Isi bab satu.');
    final drag = await tester.startGesture(
      tester.getTopLeft(text) + const Offset(1, 5),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();
    await drag.moveTo(tester.getBottomRight(text) - const Offset(1, 5));
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('epub-highlight')), findsOneWidget);

    // Click the button with the mouse: the selection must survive it.
    await tester.tap(
      find.byKey(const Key('epub-highlight')),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('highlight-color-blue')));
    await tester.enterText(find.byKey(const Key('highlight-note')), 'Ingat');
    await tester.tap(find.byKey(const Key('highlight-save')));
    await tester.pumpAndSettle();

    expect(saved, hasLength(1));
    final parts = saved.single.split('|');
    expect(parts[0], 'Isi bab satu.');
    expect(parts.sublist(1, 4), ['blue', 'Ingat', '1']);
    expect(parts[4], startsWith('0:'));
    expect(find.text('Highlight disimpan'), findsOneWidget);
    // Selection is cleared after saving.
    expect(find.byKey(const Key('epub-highlight')), findsNothing);
  });
}
