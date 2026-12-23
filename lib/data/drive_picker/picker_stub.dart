import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';

import '../drive_upload.dart';
import 'picked_file.dart';

/// Outside the browser only Android and iOS can add books (device upload).
bool get canAddBooks =>
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

/// Android filters by MIME type; iOS only accepts type identifiers.
const XTypeGroup kEbookTypes = XTypeGroup(
  label: 'Ebook',
  mimeTypes: ['application/pdf', 'application/epub+zip'],
  uniformTypeIdentifiers: ['com.adobe.pdf', 'org.idpf.epub-container'],
);

/// The Google Picker is a web component.
const bool kHasInAppPicker = false;

List<XFile> _chosen = const [];

Future<List<PickedDriveFile>> pickDriveFiles({
  required String accessToken,
  required String apiKey,
  required String appId,
}) {
  throw UnsupportedError('Google Drive Picker is only available on web.');
}

Future<int> chooseLocalFiles() async {
  _chosen = await openFiles(acceptedTypeGroups: const [kEbookTypes]);
  return _chosen.length;
}

Future<List<PickedDriveFile>> uploadChosenFiles(String accessToken) async {
  final files = _chosen;
  _chosen = const [];
  return uploadToDrive([
    for (final f in files)
      (name: f.name, size: await f.length(), open: f.openRead),
  ], accessToken);
}

bool isStandaloneApp() => false;

bool isIosBrowser() => false;

void closeThisTab() {}
