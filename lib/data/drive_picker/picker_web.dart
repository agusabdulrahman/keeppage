import 'dart:js_interop';

import 'picked_file.dart';

/// Defined in web/drive_picker.js.
@JS('pustakaPickFiles')
external JSPromise<JSString> _pustakaPickFiles(
  JSString accessToken,
  JSString apiKey,
  JSString appId,
);

@JS('pustakaChooseLocalFiles')
external JSPromise<JSNumber> _pustakaChooseLocalFiles();

@JS('pustakaUploadChosen')
external JSPromise<JSString> _pustakaUploadChosen(JSString accessToken);

@JS('pustakaIsStandalone')
external JSBoolean _pustakaIsStandalone();

@JS('pustakaIsIos')
external JSBoolean _pustakaIsIos();

@JS('pustakaCloseTab')
external void _pustakaCloseTab();

bool get canAddBooks => true;

/// The Google Picker runs inside the app.
const bool kHasInAppPicker = true;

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

/// Opens the device file dialog. Call it directly in a tap handler, before
/// any `await` (browsers need a user gesture). Returns how many were chosen.
Future<int> chooseLocalFiles() async =>
    (await _pustakaChooseLocalFiles().toDart).toDartInt;

/// Uploads the files from [chooseLocalFiles] into the "Keeppage" folder
/// in the user's Drive.
Future<List<PickedDriveFile>> uploadChosenFiles(String accessToken) async {
  final json = await _pustakaUploadChosen(accessToken.toJS).toDart;
  return parsePickedFiles(json.toDart);
}

/// True in an installed PWA (no browser Back button).
bool isStandaloneApp() => _pustakaIsStandalone().toDart;

/// True on iPhone and iPad.
bool isIosBrowser() => _pustakaIsIos().toDart;

/// Closes a tab the app opened itself (ignored by the browser otherwise).
void closeThisTab() => _pustakaCloseTab();
