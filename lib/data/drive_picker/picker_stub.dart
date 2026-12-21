import 'picked_file.dart';

/// The Google Picker only runs in a browser.
const bool kDrivePickerSupported = false;

Future<List<PickedDriveFile>> pickDriveFiles({
  required String accessToken,
  required String apiKey,
  required String appId,
}) {
  throw UnsupportedError('Google Drive Picker is only available on web.');
}
