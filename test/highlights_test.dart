import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pustakadrive/app/theme.dart';
import 'package:pustakadrive/data/highlights_repository.dart';
import 'package:pustakadrive/data/library_controller.dart';
import 'package:pustakadrive/data/models.dart';
import 'package:pustakadrive/pages/other_pages.dart';

void main() {
  testWidgets('a saved highlight links to its book', (tester) async {
    const saved = Highlight(
      id: 'h1',
      bookId: 'bk-1',
      bookTitle: 'Buku',
      author: '',
      page: 12,
      accent: Colors.amber,
      quote: 'kutipan',
      note: '',
      date: '',
    );
    Highlight? opened;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: NotesPage(
              controller: LibraryController()..replaceHighlights([saved]),
              wide: false,
              onOpen: (h) => opened = h,
            ),
          ),
        ),
      ),
    );
    expect(find.text('Buka Hal 12 →'), findsOneWidget);
    await tester.tap(find.byKey(const Key('highlight-open-h1')));
    expect(opened, same(saved));
  });

  final now = DateTime.utc(2026, 12, 21, 12);

  Map<String, dynamic> row({
    String format = 'epub',
    int? page = 3,
    String color = 'green',
    String? note = 'Penting',
  }) => {
    'id': 'h1',
    'quote_text': 'Kebiasaan kecil, hasil besar.',
    'note_text': note,
    'color': color,
    'page_number': page,
    'created_at': '2026-12-21T11:50:00Z',
    'books': {
      'title': 'Atomic Habits',
      'author': 'James Clear',
      'format': format,
    },
  };

  test('maps a highlight row with its book', () {
    final h = highlightFromRow(row(), now: now);
    expect(h.id, 'h1');
    expect(h.bookTitle, 'Atomic Habits');
    expect(h.locationLabel, 'Bab 3');
    expect(h.accent, AppColors.emerald);
    expect(h.note, 'Penting');
    expect(h.date, '10 mnt lalu');

    final pdf = highlightFromRow(row(format: 'pdf', page: 12), now: now);
    expect(pdf.locationLabel, 'Hal 12');
    expect(
      highlightFromRow(row(color: 'purple', note: null), now: now).accent,
      AppColors.amber,
    );
  });

  test('builds Markdown grouped by book', () {
    final md = highlightsMarkdown([
      highlightFromRow(row(), now: now),
      highlightFromRow(row(note: null, page: 5), now: now),
    ]);
    expect(
      md,
      '## Atomic Habits — James Clear\n'
      '\n'
      '> Kebiasaan kecil, hasil besar.\n'
      '>\n'
      '> — Bab 3\n'
      '\n'
      'Penting\n'
      '\n'
      '> Kebiasaan kecil, hasil besar.\n'
      '>\n'
      '> — Bab 5',
    );
  });

  Future<LibraryController> pumpNotes(
    WidgetTester tester,
    List<Highlight> hs, {
    ValueChanged<Highlight>? onDelete,
  }) async {
    final c = LibraryController()..replaceHighlights(hs);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: NotesPage(controller: c, wide: false, onDelete: onDelete),
          ),
        ),
      ),
    );
    return c;
  }

  testWidgets('Catatan shows an empty state', (tester) async {
    await pumpNotes(tester, const []);
    expect(find.byKey(const Key('notes-empty')), findsOneWidget);
  });

  testWidgets('Catatan deletes and copies Markdown', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    Highlight? deleted;
    await pumpNotes(tester, [
      highlightFromRow(row(), now: now),
    ], onDelete: (h) => deleted = h);

    expect(find.text('Bab 3'), findsOneWidget);
    await tester.tap(find.byKey(const Key('highlight-delete-h1')));
    expect(deleted?.id, 'h1');

    await tester.tap(find.byKey(const Key('notes-copy-md')));
    await tester.pump();
    expect(copied, startsWith('## Atomic Habits'));
  });
}
