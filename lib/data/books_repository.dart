import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'drive_picker/drive_picker.dart';
import 'models.dart';
import 'reading_stats.dart';

/// Reads the signed-in user's books from the `public.books` table.
/// RLS limits every query to the current user's rows.
class BooksRepository {
  BooksRepository(this._client);

  final SupabaseClient _client;

  Future<List<Book>> fetchBooks() async {
    final rows = await _client
        .from('books')
        .select()
        .order('last_read_at', ascending: false, nullsFirst: false)
        .order('created_at', ascending: false);
    final now = DateTime.now();
    final urls = await _signedCoverUrls([
      for (final row in rows)
        if (row['cover_url'] case final String path when path.isNotEmpty) path,
    ]);
    return [
      for (final row in rows)
        bookFromRow(row, now: now, coverImageUrl: urls[row['cover_url']]),
    ];
  }

  /// The covers bucket is private: one batch of signed URLs per load.
  Future<Map<String, String>> _signedCoverUrls(List<String> paths) async {
    if (paths.isEmpty) return const {};
    try {
      final signed = await _client.storage
          .from(kCoversBucket)
          .createSignedUrlsResult(paths, 60 * 60 * 24);
      return {
        for (final s in signed)
          if (s is SignedUrlSuccess) s.path: s.signedUrl,
      };
    } on Exception {
      return const {}; // Gradient covers until the next load.
    }
  }

  /// Uploads a cover JPEG to `covers/<user>/<book>.jpg` and fills in what
  /// the file says about itself. The title is replaced only when the file
  /// has one (EPUB); the author only when still empty.
  Future<void> saveFileInfo(
    String bookId, {
    Uint8List? coverJpeg,
    String? title,
    String? author,
    int? pages,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;
    String? path;
    if (coverJpeg != null) {
      path = '$userId/$bookId.jpg';
      await _client.storage
          .from(kCoversBucket)
          .uploadBinary(
            path,
            coverJpeg,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: true,
            ),
          );
    }
    await _client
        .from('books')
        .update({
          // An empty value marks "tried, no cover in this file".
          'cover_url': path ?? '',
          if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
          'total_pages': ?pages,
        })
        .eq('id', bookId);
    if (author != null && author.trim().isNotEmpty) {
      await saveAuthorIfMissing(bookId, author.trim());
    }
  }

  /// Saves the reading position. RLS only lets the owner update the row.
  /// For EPUB, pages are chapters and [percent] / [epubCfi] give the exact
  /// position inside the chapter.
  Future<void> saveProgress(
    String bookId, {
    required int currentPage,
    required int totalPages,
    double? percent,
    String? epubCfi,
  }) async {
    final p =
        percent ??
        (totalPages > 0 ? currentPage / totalPages * 100 : 0).toDouble();
    await _client
        .from('books')
        .update({
          'current_page': currentPage,
          'total_pages': totalPages,
          'progress_percent': double.parse(p.clamp(0, 100).toStringAsFixed(2)),
          'last_epub_cfi': ?epubCfi,
          'last_read_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', bookId);
  }

  /// Counts an opening, for the "Sering Dibaca" shelf. Uses the count the
  /// app already has (one user per row, so no race to worry about).
  Future<void> recordOpen(Book book) async {
    book.openCount++;
    await _client
        .from('books')
        .update({'open_count': book.openCount})
        .eq('id', book.id);
  }

  /// Stores one reading session (local date, whole minutes, pages turned).
  Future<void> recordSession(
    String bookId, {
    required DateTime day,
    required int minutes,
    required int pages,
  }) async {
    await _client.from('reading_sessions').insert({
      'book_id': bookId,
      'read_date': isoDate(day),
      'duration_minutes': minutes,
      'pages_read': pages,
    });
  }

  /// Per-day totals since [since] from the `daily_reading_stats` view.
  Future<List<DailyReading>> fetchDailyReading({
    required DateTime since,
  }) async {
    final rows = await _client
        .from('daily_reading_stats')
        .select('read_date, minutes, pages')
        .gte('read_date', isoDate(since));
    return [
      for (final r in rows)
        if (DateTime.tryParse(r['read_date'] as String? ?? '') case final d?)
          DailyReading(
            d,
            minutes: (r['minutes'] as num?)?.toInt() ?? 0,
            pages: (r['pages'] as num?)?.toInt() ?? 0,
          ),
    ];
  }

  /// Fills in the author read from the file (only when it is still empty).
  Future<void> saveAuthorIfMissing(String bookId, String author) async {
    await _client
        .from('books')
        .update({'author': author})
        .eq('id', bookId)
        .isFilter('author', null);
  }

  /// Removes a book from the library; its highlights and reading sessions go
  /// with it (FK cascade). The file in Google Drive is not touched.
  Future<void> deleteBook(Book book) async {
    await _client.from('books').delete().eq('id', book.id);
    final cover = book.coverPath;
    if (cover == null || cover.isEmpty) return;
    try {
      await _client.storage.from(kCoversBucket).remove([cover]);
    } on Exception catch (e) {
      debugPrint('cover of ${book.id} not removed: $e');
    }
  }

  /// Saves picked Drive files as books. Files already in the library are
  /// skipped (unique user_id + drive_file_id). Returns how many were sent.
  Future<int> addFromDrive(List<PickedDriveFile> files) async {
    final rows = [
      for (final f in files)
        if (f.format != null) bookRowFromPickedFile(f),
    ];
    if (rows.isEmpty) return 0;
    await _client
        .from('books')
        .upsert(
          rows,
          onConflict: 'user_id,drive_file_id',
          ignoreDuplicates: true,
        );
    return rows.length;
  }
}

/// Cover gradients from the design, picked by a stable hash of the file id.
const List<List<String>> kCoverPalettes = [
  ['#9A4E2A', '#7A3519', '#26140D'],
  ['#0F4C81', '#0B3154', '#081626'],
  ['#A62639', '#7A1827', '#1D0B10'],
  ['#16655A', '#0E443C', '#0A1F1C'],
  ['#3730A3', '#272275', '#100E2B'],
  ['#334155', '#1E293B', '#0B0F19'],
  ['#0E7490', '#155E75', '#082F49'],
  ['#B45309', '#78350F', '#1C1917'],
];

/// Insert payload for a picked file. user_id comes from the column default
/// (auth.uid()), so the client never sends it.
Map<String, dynamic> bookRowFromPickedFile(PickedDriveFile f) {
  final hash = f.id.codeUnits.fold<int>(0, (a, c) => (a * 31 + c) & 0x7fffffff);
  return {
    'drive_file_id': f.id,
    'title': f.title,
    'format': f.format,
    'file_size_bytes': f.sizeBytes,
    'cover_label': f.format?.toUpperCase(),
    'cover_colors': kCoverPalettes[hash % kCoverPalettes.length],
  };
}

/// Opens a book needs at least this many times to land on "Sering Dibaca".
const int kFrequentOpenCount = 5;

/// Minutes per page used for the "… tersisa" estimate.
const double kMinutesPerPage = 1.2;

/// Maps a `public.books` row to the UI model, deriving the smart-shelf tags
/// and the relative labels the design shows ("10 mnt lalu", "1j 40m").
/// Private Storage bucket with one folder per user (see the covers migration).
const String kCoversBucket = 'covers';

Book bookFromRow(
  Map<String, dynamic> row, {
  required DateTime now,
  String? coverImageUrl,
}) {
  final totalPages = (row['total_pages'] as int?) ?? 0;
  final currentPage = (row['current_page'] as int?) ?? 0;
  final storedPercent = (row['progress_percent'] as num?)?.toDouble() ?? 0;
  // EPUB "pages" are chapters, so the stored percent is the precise one.
  final isEpub = row['format'] == 'epub';
  final percent = isEpub || totalPages == 0
      ? storedPercent
      : currentPage / totalPages * 100;
  final openCount = (row['open_count'] as int?) ?? 0;
  final createdAt = DateTime.tryParse(row['created_at'] as String? ?? '');
  final lastReadAt = DateTime.tryParse(row['last_read_at'] as String? ?? '');

  final tags = <String>[
    if (percent > 0 && percent < 100) 'Sedang Dibaca',
    if (openCount >= kFrequentOpenCount) 'Sering Dibaca',
    if (createdAt != null && now.difference(createdAt).inDays < 7)
      'Baru Ditambahkan',
    if (percent == 0) 'Belum Disentuh',
  ];

  final title = row['title'] as String;
  final author = (row['author'] as String?) ?? '';
  final colors = ((row['cover_colors'] as List<dynamic>?) ?? const [])
      .whereType<String>()
      .map(parseHexColor)
      .whereType<Color>()
      .toList();

  return Book(
    id: row['id'] as String,
    title: title,
    author: author,
    format: (row['format'] as String).toUpperCase(),
    category: (row['category'] as String?) ?? '',
    totalPages: totalPages,
    currentPage: currentPage,
    lastRead: relativeTimeLabel(lastReadAt, now),
    timeLeft: isEpub && percent < 100
        ? '${(100 - percent).round()}% lagi'
        : timeLeftLabel(totalPages - currentPage, done: percent >= 100),
    tags: tags,
    coverColors: colors.length >= 2
        ? colors
        : const [Color(0xFF334155), Color(0xFF1E293B), Color(0xFF0B0F19)],
    accentLabel: ((row['cover_label'] as String?) ?? '').toUpperCase(),
    driveFileId: row['drive_file_id'] as String,
    isRemote: true,
    lastEpubCfi: row['last_epub_cfi'] as String?,
    progressPercent: isEpub ? storedPercent : null,
    coverPath: row['cover_url'] as String?,
    coverImageUrl: coverImageUrl,
    openCount: openCount,
    // Real text comes from the Drive file (PDF / EPUB readers).
    pages: [
      BookPage(title, ['Isi buku dimuat dari Google Drive Anda.']),
    ],
  );
}

Color? parseHexColor(String hex) {
  final h = hex.replaceFirst('#', '');
  if (h.length != 6) return null;
  final v = int.tryParse(h, radix: 16);
  return v == null ? null : Color(0xFF000000 | v);
}

String relativeTimeLabel(DateTime? at, DateTime now) {
  if (at == null) return 'Belum pernah';
  final d = now.difference(at);
  if (d.inMinutes < 1) return 'Baru saja';
  if (d.inMinutes < 60) return '${d.inMinutes} mnt lalu';
  if (d.inHours < 24) return '${d.inHours} jam lalu';
  if (d.inDays == 1) return 'Kemarin';
  return '${d.inDays} hari lalu';
}

String timeLeftLabel(int pagesLeft, {required bool done}) {
  if (done || pagesLeft <= 0) return 'Selesai';
  final minutes = (pagesLeft * kMinutesPerPage).round();
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return h == 0 ? '${m}m' : '${h}j ${m}m';
}
