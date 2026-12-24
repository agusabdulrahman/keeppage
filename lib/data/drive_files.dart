import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// The Google access token is missing or expired (Drive answered 401/403).
class DriveAuthException implements Exception {
  const DriveAuthException();

  @override
  String toString() => 'Akses Google Drive habis. Masuk lagi.';
}

class DriveDownloadException implements Exception {
  const DriveDownloadException(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'Gagal mengunduh dari Google Drive ($statusCode).';
}

/// Downloads a Drive file's bytes. Under the drive.file scope this only works
/// for files the user picked in the Picker or the app created.
Future<Uint8List> downloadDriveFile(
  String fileId,
  String accessToken, {
  http.Client? client,
  // A slow download may take long; only one that stops moving gives up.
  Duration stallTimeout = const Duration(seconds: 30),
}) async {
  final c = client ?? http.Client();
  try {
    final request = http.Request(
      'GET',
      Uri.https('www.googleapis.com', '/drive/v3/files/$fileId', {
        'alt': 'media',
      }),
    )..headers['Authorization'] = 'Bearer $accessToken';
    final res = await c.send(request).timeout(stallTimeout);
    if (res.statusCode == 401 || res.statusCode == 403) {
      throw const DriveAuthException();
    }
    if (res.statusCode != 200) throw DriveDownloadException(res.statusCode);
    return await http.ByteStream(res.stream.timeout(stallTimeout)).toBytes();
  } finally {
    if (client == null) c.close();
  }
}
