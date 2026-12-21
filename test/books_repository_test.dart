import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/data/books_repository.dart';

void main() {
  final now = DateTime.utc(2026, 12, 21, 12);

  Map<String, dynamic> row({
    int current = 225,
    int total = 346,
    int openCount = 0,
    String? lastReadAt,
    String createdAt = '2026-12-01T00:00:00Z',
  }) => {
    'id': 'b1',
    'title': 'Filosofi Teras',
    'author': 'Henry Manampiring',
    'format': 'epub',
    'category': 'Pengembangan Diri',
    'cover_label': 'stoisisme',
    'cover_colors': ['#9A4E2A', '#7A3519', '#26140D'],
    'total_pages': total,
    'current_page': current,
    'progress_percent': 0,
    'open_count': openCount,
    'last_read_at': lastReadAt,
    'created_at': createdAt,
    'drive_file_id': '1aB2cD_FilosofiTeras.epub',
  };

  test('maps a row to the UI model', () {
    final b = bookFromRow(row(lastReadAt: '2026-12-21T11:50:00Z'), now: now);

    expect(b.format, 'EPUB');
    expect(b.accentLabel, 'STOISISME');
    expect(b.progress, 65);
    expect(b.lastRead, '10 mnt lalu');
    expect(b.timeLeft, '2j 25m'); // 121 pages * 1.2 min = 145 min
    expect(b.coverColors.first, const Color(0xFF9A4E2A));
    expect(b.tags, ['Sedang Dibaca']);
  });

  test('derives smart-shelf tags', () {
    final untouched = bookFromRow(
      row(current: 0, createdAt: '2026-12-20T00:00:00Z'),
      now: now,
    );
    expect(untouched.tags, ['Baru Ditambahkan', 'Belum Disentuh']);
    expect(untouched.lastRead, 'Belum pernah');

    final frequent = bookFromRow(row(current: 346, openCount: 7), now: now);
    expect(frequent.tags, ['Sering Dibaca']);
    expect(frequent.timeLeft, 'Selesai');
  });

  test('falls back to a default cover for bad colors', () {
    final r = row()..['cover_colors'] = ['nope'];
    expect(bookFromRow(r, now: now).coverColors, hasLength(3));
  });
}
