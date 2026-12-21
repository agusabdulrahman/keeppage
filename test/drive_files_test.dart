import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pustakadrive/data/drive_files.dart';

void main() {
  test('downloads file bytes with the bearer token', () async {
    late http.Request seen;
    final client = MockClient((req) async {
      seen = req;
      return http.Response.bytes([1, 2, 3], 200);
    });

    final bytes = await downloadDriveFile('f1', 'tok', client: client);

    expect(bytes, [1, 2, 3]);
    expect(seen.url.path, '/drive/v3/files/f1');
    expect(seen.url.queryParameters['alt'], 'media');
    expect(seen.headers['Authorization'], 'Bearer tok');
  });

  test('401 means the Drive token expired', () {
    final client = MockClient((_) async => http.Response('', 401));
    expect(
      downloadDriveFile('f1', 'tok', client: client),
      throwsA(isA<DriveAuthException>()),
    );
  });

  test('other errors report the status code', () {
    final client = MockClient((_) async => http.Response('', 404));
    expect(
      downloadDriveFile('f1', 'tok', client: client),
      throwsA(
        isA<DriveDownloadException>().having((e) => e.statusCode, 'code', 404),
      ),
    );
  });
}
