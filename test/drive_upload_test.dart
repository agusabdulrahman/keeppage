import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pustakadrive/data/drive_files.dart';
import 'package:pustakadrive/data/drive_upload.dart';

void main() {
  LocalFile file(String name) =>
      (name: name, size: 3, open: () => Stream.value([1, 2, 3]));

  test('creates the folder, then uploads the file into it', () async {
    final seen = <String>[];
    final client = MockClient((req) async {
      seen.add('${req.method} ${req.url.path}');
      if (req.method == 'GET') return http.Response('{"files":[]}', 200);
      if (req.url.path == '/drive/v3/files') {
        return http.Response('{"id":"folder"}', 200);
      }
      if (req.method == 'POST') {
        final meta = jsonDecode(req.body) as Map<String, dynamic>;
        expect(meta['parents'], ['folder']);
        return http.Response(
          '',
          200,
          headers: {'location': 'https://upload.example/session'},
        );
      }
      expect(req.bodyBytes, [1, 2, 3]);
      return http.Response(
        '{"id":"f1","name":"Buku.epub","mimeType":"application/epub+zip"}',
        200,
      );
    });

    final out = await uploadToDrive(
      [file('Buku.epub')],
      'token',
      client: client,
    );

    expect(out.single.id, 'f1');
    expect(out.single.format, 'epub');
    expect(out.single.sizeBytes, 3);
    expect(seen, [
      'GET /drive/v3/files',
      'POST /drive/v3/files',
      'POST /upload/drive/v3/files',
      'PUT /session',
    ]);
  });

  test('an expired token is reported as a Drive auth error', () {
    final client = MockClient((_) async => http.Response('', 401));
    expect(
      uploadToDrive([file('a.pdf')], 'old', client: client),
      throwsA(isA<DriveAuthException>()),
    );
  });
}
