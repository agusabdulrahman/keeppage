import 'dart:convert';

import 'package:http/http.dart' as http;

import 'drive_files.dart';
import 'drive_picker/picked_file.dart';

/// A device file waiting to be uploaded.
typedef LocalFile = ({
  String name,
  int size,
  Stream<List<int>> Function() open,
});

const String _files = '/drive/v3/files';
const String _folderMime = 'application/vnd.google-apps.folder';

/// Uploads [files] into the "Keeppage" folder of the user's Drive. The web
/// build does the same in web/drive_picker.js.
Future<List<PickedDriveFile>> uploadToDrive(
  List<LocalFile> files,
  String accessToken, {
  http.Client? client,
}) async {
  if (files.isEmpty) return const [];
  final c = client ?? http.Client();
  try {
    final auth = {'Authorization': 'Bearer $accessToken'};
    final folder = await _appFolder(c, auth);
    return [for (final f in files) await _uploadOne(c, auth, folder, f)];
  } finally {
    if (client == null) c.close();
  }
}

void _check(int status) {
  if (status == 401 || status == 403) throw const DriveAuthException();
  if (status >= 300) throw DriveUploadException(status);
}

Map<String, dynamic> _json(http.Response res) {
  _check(res.statusCode);
  return jsonDecode(res.body) as Map<String, dynamic>;
}

/// drive.file only sees folders this app created or the user picked.
Future<String> _appFolder(http.Client c, Map<String, String> auth) async {
  final found = _json(
    await c.get(
      Uri.https('www.googleapis.com', _files, {
        'q':
            "name = 'Keeppage' and mimeType = '$_folderMime' "
            'and trashed = false',
        'fields': 'files(id)',
        'spaces': 'drive',
      }),
      headers: auth,
    ),
  );
  final existing = found['files'] as List<dynamic>;
  if (existing.isNotEmpty) {
    return (existing.first as Map<String, dynamic>)['id'] as String;
  }
  final made = _json(
    await c.post(
      Uri.https('www.googleapis.com', _files, {'fields': 'id'}),
      headers: {...auth, 'Content-Type': 'application/json'},
      body: jsonEncode({'name': 'Keeppage', 'mimeType': _folderMime}),
    ),
  );
  return made['id'] as String;
}

/// Resumable upload, streamed so large books are not held in memory.
Future<PickedDriveFile> _uploadOne(
  http.Client c,
  Map<String, String> auth,
  String folderId,
  LocalFile file,
) async {
  final mime = file.name.toLowerCase().endsWith('.epub')
      ? 'application/epub+zip'
      : 'application/pdf';
  final start = await c.post(
    Uri.https('www.googleapis.com', '/upload$_files', {
      'uploadType': 'resumable',
      'fields': 'id,name,mimeType',
    }),
    headers: {
      ...auth,
      'Content-Type': 'application/json; charset=UTF-8',
      'X-Upload-Content-Type': mime,
      'X-Upload-Content-Length': '${file.size}',
    },
    body: jsonEncode({
      'name': file.name,
      'mimeType': mime,
      'parents': [folderId],
    }),
  );
  _check(start.statusCode);
  final session = start.headers['location'];
  if (session == null) throw DriveUploadException(start.statusCode);

  final put = http.StreamedRequest('PUT', Uri.parse(session))
    ..headers['Content-Type'] = mime
    ..contentLength = file.size;
  final response = c.send(put);
  await file.open().forEach(put.sink.add);
  await put.sink.close();
  final uploaded = _json(await http.Response.fromStream(await response));
  return PickedDriveFile(
    id: uploaded['id'] as String,
    name: uploaded['name'] as String,
    mimeType: uploaded['mimeType'] as String,
    sizeBytes: file.size,
  );
}

class DriveUploadException implements Exception {
  const DriveUploadException(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'Gagal mengunggah ke Google Drive ($statusCode).';
}
