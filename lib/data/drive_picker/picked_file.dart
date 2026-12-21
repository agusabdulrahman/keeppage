import 'dart:convert';

/// A file the user picked in the Google Drive Picker.
class PickedDriveFile {
  const PickedDriveFile({
    required this.id,
    required this.name,
    required this.mimeType,
    this.sizeBytes,
  });

  final String id;
  final String name;
  final String mimeType;
  final int? sizeBytes;

  /// 'pdf' or 'epub', or null when the file is neither.
  String? get format {
    final lower = name.toLowerCase();
    if (mimeType == 'application/pdf' || lower.endsWith('.pdf')) return 'pdf';
    if (mimeType == 'application/epub+zip' || lower.endsWith('.epub')) {
      return 'epub';
    }
    return null;
  }

  /// File name without the extension, used as the book title.
  String get title {
    final dot = name.lastIndexOf('.');
    final base = dot > 0 ? name.substring(0, dot) : name;
    final cleaned = base.replaceAll(RegExp(r'[_]+'), ' ').trim();
    return cleaned.isEmpty ? name : cleaned;
  }
}

/// Parses the JSON the web picker bridge returns.
List<PickedDriveFile> parsePickedFiles(String json) {
  final decoded = jsonDecode(json);
  if (decoded is! List<dynamic>) return const [];
  return [
    for (final item in decoded.whereType<Map<String, dynamic>>())
      PickedDriveFile(
        id: item['id'] as String,
        name: (item['name'] as String?) ?? 'Tanpa judul',
        mimeType: (item['mimeType'] as String?) ?? '',
        sizeBytes: (item['sizeBytes'] as num?)?.toInt(),
      ),
  ];
}
