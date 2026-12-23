import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme.dart';
import '../data/highlights_repository.dart';
import '../data/library_controller.dart';
import '../data/models.dart';
import '../data/reading_stats.dart';
import '../widgets/book_sheets.dart';
import '../widgets/common.dart';

/// Lays children in [columns] equal columns when [wide], else stacks them.
class _ResponsiveRow extends StatelessWidget {
  const _ResponsiveRow({
    required this.children,
    required this.wide,
    this.gap = 16,
  });

  final List<Widget> children;
  final bool wide;
  final double gap;

  @override
  Widget build(BuildContext context) {
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: gap),
            children[i],
          ],
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(width: gap),
            Expanded(child: children[i]),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Rak
class LibraryPage extends StatelessWidget {
  const LibraryPage({
    super.key,
    required this.controller,
    required this.onOpenBook,
    required this.onImport,
    this.onDelete,
  });

  final LibraryController controller;
  final void Function(Book book) onOpenBook;
  final VoidCallback onImport;

  /// Set when signed in: shows the three-dot menu on each book.
  final ValueChanged<List<Book>>? onDelete;

  Future<void> _menu(
    BuildContext context,
    Book book,
    ValueChanged<List<Book>> delete,
  ) async {
    switch (await showBookMenu(context, book)) {
      case BookAction.resume:
        onOpenBook(book);
      case BookAction.select:
        controller.select({book.id});
      case BookAction.delete:
        delete([book]);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final books = controller.books;
    final delete = onDelete;
    final selection = controller.selection;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: '${books.length} ebook di ',
                  style: AppFonts.sans(size: 12, color: AppColors.muted),
                  children: [
                    TextSpan(
                      text: 'Keeppage/',
                      style: AppFonts.mono(
                        size: 12,
                        color: const Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (selection == null)
              DarkPillButton(
                key: const Key('library-import'),
                label: 'Import',
                icon: Icons.add,
                onTap: onImport,
              ),
          ],
        ),
        const SizedBox(height: 20),
        if (books.isEmpty)
          EmptyShelf(onImport: onImport)
        else
          BookGrid(
            books: books,
            onTap: selection == null
                ? onOpenBook
                : (b) => controller.toggleSelected(b.id),
            captionHeight: 76,
            coverOverlay: selection == null
                ? null
                : (b) => _SelectionMark(selected: selection.contains(b.id)),
            captionBuilder: (b) {
              final meta = AppFonts.sans(size: 11, color: AppColors.muted);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ProgressTrack(percent: b.progress, color: AppColors.emerald),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.sans(
                                size: 13,
                                weight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${b.progress}% · ${b.totalPages} hal',
                              style: meta,
                            ),
                          ],
                        ),
                      ),
                      if (delete != null && selection == null)
                        InkResponse(
                          key: Key('book-menu-${b.id}'),
                          onTap: () => _menu(context, b, delete),
                          child: const SizedBox(
                            width: 32,
                            height: 36,
                            child: Icon(
                              Icons.more_vert_rounded,
                              size: 20,
                              color: AppColors.muted,
                              semanticLabel: 'Opsi buku',
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
      ],
    );
  }
}

/// Check circle and ring over a cover while picking books.
class _SelectionMark extends StatelessWidget {
  const _SelectionMark({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.topRight,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: selected
            ? Border.all(color: AppColors.emeraldDark, width: 3)
            : null,
      ),
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? AppColors.emeraldDark : Colors.black26,
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: selected
            ? const Icon(Icons.check, size: 14, color: Colors.white)
            : null,
      ),
    );
  }
}

// ---------------------------------------------------------------- Statistik
class StatsPage extends StatelessWidget {
  const StatsPage({super.key, required this.wide, required this.stats});

  final bool wide;
  final ReadingStats stats;

  @override
  Widget build(BuildContext context) {
    const palette = [
      Color(0xFFF1F5F9),
      Color(0xFFE0F2FE),
      Color(0xFF7DD3FC),
      AppColors.brand,
      AppColors.ink,
    ];
    final cellSize = wide ? 22.0 : 16.0;

    Widget stat(String label, Widget value, String sub, {Color? subColor}) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppFonts.sans(
                size: 11,
                weight: FontWeight.w500,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 6),
            value,
            const SizedBox(height: 4),
            Text(
              sub,
              style: AppFonts.sans(
                size: 10.5,
                weight: subColor == null ? FontWeight.w400 : FontWeight.w500,
                color: subColor ?? AppColors.subtle,
              ),
            ),
          ],
        ),
      );
    }

    final streak = stat(
      'Reading Streak',
      Text.rich(
        TextSpan(
          text: '${stats.streakDays} ',
          style: AppFonts.sans(size: 36, weight: FontWeight.w600),
          children: [
            TextSpan(
              text: 'hari',
              style: AppFonts.display(
                size: 24,
                italic: true,
                color: AppColors.subtle,
              ),
            ),
          ],
        ),
      ),
      stats.streakDays > 0 && stats.streakDays >= stats.bestStreakDays
          ? 'Rekor terbaikmu!'
          : 'Rekor terbaik: ${stats.bestStreakDays} hari',
      subColor: AppColors.emeraldDark,
    );
    final pages = stat(
      'Halaman',
      Text(
        '${stats.totalPages}',
        style: AppFonts.sans(size: 24, weight: FontWeight.w600),
      ),
      '+${stats.pagesThisWeek} minggu ini',
    );
    final duration = stat(
      'Durasi',
      Text.rich(
        TextSpan(
          text: '${hoursLabel(stats.totalMinutes)} ',
          style: AppFonts.sans(size: 24, weight: FontWeight.w600),
          children: [
            TextSpan(
              text: 'jam',
              style: AppFonts.sans(size: 12, color: AppColors.subtle),
            ),
          ],
        ),
      ),
      '${stats.minutesPerDay} mnt / hari',
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (wide)
          _ResponsiveRow(wide: true, children: [streak, pages, duration])
        else ...[
          streak,
          const SizedBox(height: 12),
          _ResponsiveRow(wide: true, gap: 12, children: [pages, duration]),
        ],
        const SizedBox(height: 16),
        Container(
          key: const Key('stats-heatmap'),
          padding: const EdgeInsets.all(20),
          decoration: cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Heatmap 9 Minggu',
                    style: AppFonts.sans(size: 13, weight: FontWeight.w600),
                  ),
                  Text(
                    'Otomatis',
                    style: AppFonts.sans(size: 10, color: AppColors.subtle),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Center(
                child: Wrap(
                  direction: Axis.vertical,
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var row = 0; row < 7; row++)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var col = 0; col < kHeatmapWeeks; col++)
                            Container(
                              width: cellSize,
                              height: cellSize,
                              margin: const EdgeInsets.only(right: 6),
                              decoration: BoxDecoration(
                                color: stats.heatmap[row][col] < 0
                                    ? Colors.transparent
                                    : palette[stats.heatmap[row][col]],
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Catatan
class NotesPage extends StatelessWidget {
  const NotesPage({
    super.key,
    required this.controller,
    required this.wide,
    this.onDelete,
    this.onOpen,
  });

  final LibraryController controller;
  final bool wide;

  /// Set when signed in: shows a delete button on each highlight.
  final ValueChanged<Highlight>? onDelete;

  /// Opens the book where the highlight was made.
  final ValueChanged<Highlight>? onOpen;

  Future<void> _copyMarkdown(BuildContext context, List<Highlight> hs) async {
    await Clipboard.setData(ClipboardData(text: highlightsMarkdown(hs)));
    if (context.mounted) showAppToast(context, 'Highlight disalin (.md)');
  }

  @override
  Widget build(BuildContext context) {
    final hs = controller.highlights;
    final delete = onDelete;
    final open = onOpen;
    final cards = [
      for (final h in hs)
        Container(
          key: Key('highlight-${h.id ?? h.quote.hashCode}'),
          padding: const EdgeInsets.all(16),
          decoration: cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      h.bookTitle,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.sans(size: 11, weight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    h.locationLabel,
                    style: AppFonts.mono(size: 10, color: AppColors.subtle),
                  ),
                  if (delete != null && h.id != null)
                    IconButton(
                      key: Key('highlight-delete-${h.id}'),
                      tooltip: 'Hapus highlight',
                      visualDensity: VisualDensity.compact,
                      iconSize: 16,
                      color: AppColors.subtle,
                      onPressed: () => delete(h),
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.only(left: 12),
                decoration: BoxDecoration(
                  border: Border(left: BorderSide(color: h.accent, width: 2)),
                ),
                child: Text(
                  '"${h.quote}"',
                  style: AppFonts.serif(
                    size: 13.5,
                    italic: true,
                    height: 1.6,
                    color: const Color(0xFF1E293B),
                  ),
                ),
              ),
              if (h.note.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  h.note,
                  style: AppFonts.sans(size: 11, color: AppColors.muted),
                ),
              ],
              // Sample highlights have no book to open.
              if (open != null && h.bookId != null) ...[
                const SizedBox(height: 6),
                InkWell(
                  key: Key('highlight-open-${h.id}'),
                  onTap: () => open(h),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Buka ${h.locationLabel} →',
                      style: AppFonts.sans(
                        size: 12,
                        weight: FontWeight.w600,
                        color: AppColors.brand,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
    ];

    if (hs.isEmpty) {
      return Container(
        key: const Key('notes-empty'),
        padding: const EdgeInsets.all(28),
        decoration: cardDecoration(),
        child: Column(
          children: [
            const Icon(
              Icons.border_color_rounded,
              size: 28,
              color: AppColors.subtle,
            ),
            const SizedBox(height: 12),
            Text(
              'Belum ada highlight',
              style: AppFonts.sans(size: 14, weight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              'Blok teks saat membaca EPUB, lalu tekan Highlight untuk '
              'menyimpannya di sini.',
              textAlign: TextAlign.center,
              style: AppFonts.sans(size: 12, color: AppColors.muted),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${hs.length} highlight tersimpan',
              style: AppFonts.sans(size: 12, color: AppColors.muted),
            ),
            DarkPillButton(
              key: const Key('notes-copy-md'),
              label: 'Salin .md',
              icon: Icons.copy_rounded,
              dark: false,
              onTap: () => _copyMarkdown(context, hs),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (wide)
          LayoutBuilder(
            builder: (context, c) {
              final w = (c.maxWidth - 16) / 2;
              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  for (final card in cards) SizedBox(width: w, child: card),
                ],
              );
            },
          )
        else
          for (final card in cards)
            Padding(padding: const EdgeInsets.only(bottom: 12), child: card),
      ],
    );
  }
}
