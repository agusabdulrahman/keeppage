import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';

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
    return [for (final row in rows) bookFromRow(row, now: now)];
  }
}

/// Opens a book needs at least this many times to land on "Sering Dibaca".
const int kFrequentOpenCount = 5;

/// Minutes per page used for the "… tersisa" estimate.
const double kMinutesPerPage = 1.2;

/// Maps a `public.books` row to the UI model, deriving the smart-shelf tags
/// and the relative labels the design shows ("10 mnt lalu", "1j 40m").
Book bookFromRow(Map<String, dynamic> row, {required DateTime now}) {
  final totalPages = (row['total_pages'] as int?) ?? 0;
  final currentPage = (row['current_page'] as int?) ?? 0;
  final storedPercent = (row['progress_percent'] as num?)?.toDouble() ?? 0;
  final percent = totalPages > 0
      ? currentPage / totalPages * 100
      : storedPercent;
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
    timeLeft: timeLeftLabel(totalPages - currentPage, done: percent >= 100),
    tags: tags,
    coverColors: colors.length >= 2
        ? colors
        : const [Color(0xFF334155), Color(0xFF1E293B), Color(0xFF0B0F19)],
    accentLabel: ((row['cover_label'] as String?) ?? '').toUpperCase(),
    driveFileId: row['drive_file_id'] as String,
    // The text itself comes from the Drive file (not wired up yet).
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
