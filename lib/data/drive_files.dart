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
}) async {
  final c = client ?? http.Client();
  try {
    final res = await c.get(
      Uri.https('www.googleapis.com', '/drive/v3/files/$fileId', {
        'alt': 'media',
      }),
      headers: {'Authorization': 'Bearer $accessToken'},
    );
    if (res.statusCode == 401 || res.statusCode == 403) {
      throw const DriveAuthException();
    }
    if (res.statusCode != 200) throw DriveDownloadException(res.statusCode);
    return res.bodyBytes;
  } finally {
    if (client == null) c.close();
  }
}
