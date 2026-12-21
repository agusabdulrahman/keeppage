import 'dart:js_interop';

import 'picked_file.dart';

/// Defined in web/drive_picker.js.
@JS('pustakaPickFiles')
external JSPromise<JSString> _pustakaPickFiles(
  JSString accessToken,
  JSString apiKey,
  JSString appId,
);

const bool kDrivePickerSupported = true;

Future<List<PickedDriveFile>> pickDriveFiles({
  required String accessToken,
  required String apiKey,
  required String appId,
}) async {
  final json = await _pustakaPickFiles(
    accessToken.toJS,
    apiKey.toJS,
    appId.toJS,
  ).toDart;
  return parsePickedFiles(json.toDart);
}
