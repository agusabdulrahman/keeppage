import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/theme.dart';
import 'books_repository.dart';
import 'models.dart';

/// Highlight colors allowed by `highlights.color`, in picker order.
const Map<String, Color> kHighlightColors = {
  'amber': AppColors.amber,
  'blue': AppColors.brand,
  'green': AppColors.emerald,
  'pink': Color(0xFFF472B6),
};

/// The signed-in user's highlights (RLS limits every query to them).
class HighlightsRepository {
  HighlightsRepository(this._client);

  final SupabaseClient _client;

  /// Newest first, with the book's title and author.
  Future<List<Highlight>> fetchHighlights() async {
    final rows = await _client
        .from('highlights')
        .select(
          'id, book_id, quote_text, note_text, color, page_number, epub_cfi, '
          'created_at, books(title, author, format)',
        )
        .order('created_at', ascending: false);
    final now = DateTime.now();
    return [for (final r in rows) highlightFromRow(r, now: now)];
  }

  Future<void> addHighlight({
    required String bookId,
    required String quote,
    String? note,
    String color = 'amber',
    int? page,
    String? epubCfi,
  }) async {
    await _client.from('highlights').insert({
      'book_id': bookId,
      'quote_text': quote,
      if (note != null && note.trim().isNotEmpty) 'note_text': note.trim(),
      'color': kHighlightColors.containsKey(color) ? color : 'amber',
      if (page != null && page > 0) 'page_number': page,
      'epub_cfi': ?epubCfi,
    });
  }

  Future<void> deleteHighlight(String id) =>
      _client.from('highlights').delete().eq('id', id);
}

/// Maps a `highlights` row (joined with `books`) to the UI model.
Highlight highlightFromRow(Map<String, dynamic> row, {required DateTime now}) {
  final book = row['books'] as Map<String, dynamic>? ?? const {};
  final page = (row['page_number'] as int?) ?? 0;
  final isEpub = book['format'] == 'epub';
  final created = DateTime.tryParse(row['created_at'] as String? ?? '');
  return Highlight(
    id: row['id'] as String?,
    bookId: row['book_id'] as String?,
    epubCfi: row['epub_cfi'] as String?,
    bookTitle: (book['title'] as String?) ?? 'Buku',
    author: (book['author'] as String?) ?? '',
    page: page,
    location: isEpub ? (page > 0 ? 'Bab $page' : 'EPUB') : null,
    accent: kHighlightColors[row['color']] ?? AppColors.amber,
    quote: (row['quote_text'] as String?) ?? '',
    note: (row['note_text'] as String?) ?? '',
    date: created == null ? '' : relativeTimeLabel(created, now),
  );
}

/// All highlights as Markdown, grouped by book (for "Salin .md").
String highlightsMarkdown(List<Highlight> highlights) {
  final byBook = <String, List<Highlight>>{};
  for (final h in highlights) {
    byBook.putIfAbsent(h.bookTitle, () => []).add(h);
  }
  final out = StringBuffer();
  for (final MapEntry(key: title, value: hs) in byBook.entries) {
    final author = hs.first.author;
    out.writeln('## $title${author.isEmpty ? '' : ' — $author'}');
    out.writeln();
    for (final h in hs) {
      out.writeln('> ${h.quote.replaceAll('\n', '\n> ')}');
      out.writeln('>');
      out.writeln('> — ${h.locationLabel}');
      if (h.note.isNotEmpty) {
        out.writeln();
        out.writeln(h.note);
      }
      out.writeln();
    }
  }
  return out.toString().trimRight();
}
