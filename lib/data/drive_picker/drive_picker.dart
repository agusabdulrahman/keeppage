/// Google Drive Picker: real on web, unsupported elsewhere.
library;

export 'picked_file.dart';
export 'picker_stub.dart' if (dart.library.js_interop) 'picker_web.dart';
