import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'drive_files.dart';

/// No signal, a dropped connection or one too slow to answer.
bool isNetworkError(Object? error) =>
    error is http.ClientException ||
    error is TimeoutException ||
    error is AuthRetryableFetchException;

/// [error] as a sentence for the user. The technical text only goes to the log.
String errorMessage(Object? error) {
  debugPrint('error: $error');
  if (isNetworkError(error)) {
    return 'Periksa koneksi internetmu, lalu coba lagi.';
  }
  if (error is DriveAuthException || error is DriveDownloadException) {
    return '$error';
  }
  return 'Terjadi kesalahan. Coba lagi.';
}
