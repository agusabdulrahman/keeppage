import 'picked_file.dart';

/// The Google Picker and device upload only run in a browser.
const bool kDrivePickerSupported = false;

Future<List<PickedDriveFile>> pickDriveFiles({
  required String accessToken,
  required String apiKey,
  required String appId,
}) {
  throw UnsupportedError('Google Drive Picker is only available on web.');
}

Future<int> chooseLocalFiles() async => 0;

Future<List<PickedDriveFile>> uploadChosenFiles(String accessToken) {
  throw UnsupportedError('Upload is only available on web.');
}

bool isStandaloneApp() => false;

bool isIosBrowser() => false;

void closeThisTab() {}
