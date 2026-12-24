import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pustakadrive/data/drive_files.dart';
import 'package:pustakadrive/data/library_controller.dart';
import 'package:pustakadrive/pages/epub_reader_page.dart';
import 'package:pustakadrive/pages/pdf_reader_page.dart';

void main() {
  test('a download that stops moving times out', () async {
    final stalled = StreamController<List<int>>();
    addTearDown(stalled.close);
    final client = MockClient.streaming(
      (_, _) async => http.StreamedResponse(stalled.stream, 200),
    );

    await expectLater(
      downloadDriveFile(
        'f1',
        'tok',
        client: client,
        stallTimeout: const Duration(milliseconds: 20),
      ),
      throwsA(isA<TimeoutException>()),
    );
  });

  for (final format in ['PDF', 'EPUB']) {
    testWidgets('$format reader explains a lost connection and retries', (
      tester,
    ) async {
      var loads = 0;
      Future<Uint8List> loadBytes() {
        loads++;
        if (loads == 1) {
          return Future.error(
            http.ClientException(
              'SocketException: Bad file descriptor',
              Uri.https('www.googleapis.com', '/drive/v3/files/x'),
            ),
          );
        }
        // The retry hangs, as on a very slow connection.
        return Completer<Uint8List>().future;
      }

      final controller = LibraryController();
      final book = controller.books.first;
      final Widget reader = format == 'PDF'
          ? PdfReaderPage(
              controller: controller,
              book: book,
              loadBytes: loadBytes,
              onProgress: (_, _) {},
              onReauth: () {},
            )
          : EpubReaderPage(
              controller: controller,
              book: book,
              loadBytes: loadBytes,
              onProgress: (_, _, _, _) {},
              onReauth: () {},
            );
      await tester.pumpWidget(MaterialApp(home: reader));
      await tester.pump();

      expect(find.text('Tidak bisa terhubung'), findsOneWidget);
      expect(find.textContaining('googleapis'), findsNothing);
      expect(find.textContaining('Exception'), findsNothing);

      await tester.tap(find.byKey(const Key('reader-retry')));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(loads, 2);

      expect(find.byKey(const Key('reader-slow')), findsNothing);
      await tester.pump(const Duration(seconds: 8));
      expect(find.byKey(const Key('reader-slow')), findsOneWidget);
    });
  }
}
