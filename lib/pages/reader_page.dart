import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../data/library_controller.dart';
import '../data/models.dart';
import '../widgets/common.dart';

class ReaderColors {
  const ReaderColors(this.bg, this.bar, this.fg, this.line, this.dot);

  final Color bg;
  final Color bar;
  final Color fg;
  final Color line;
  final Color dot;

  static ReaderColors of(ReaderTheme t) => switch (t) {
    ReaderTheme.light => const ReaderColors(
      Color(0xFFFAFAFB),
      Color(0xF2FFFFFF),
      AppColors.ink,
      AppColors.line,
      Colors.white,
    ),
    ReaderTheme.sepia => const ReaderColors(
      Color(0xFFF3EAD3),
      Color(0xF2ECE0C4),
      Color(0xFF3B2F1E),
      Color(0x143B2F1E),
      Color(0xFFF3EAD3),
    ),
    ReaderTheme.dark => const ReaderColors(
      Color(0xFF14171A),
      Color(0xF21A1E23),
      Color(0xFFE2E8F0),
      Color(0xFF1E293B),
      Color(0xFF181B1F),
    ),
  };
}

/// Full-screen quiet reader. On web the text column is capped at 680px.
class ReaderPage extends StatelessWidget {
  const ReaderPage({super.key, required this.controller, required this.book});

  final LibraryController controller;
  final Book book;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final c = ReaderColors.of(controller.readerTheme);
        final wide = MediaQuery.sizeOf(context).width >= kWideBreakpoint;
        final sample = book.currentSample;
        final pct = book.progress;
        final muted = c.fg.withValues(alpha: 0.55);

        return Scaffold(
          key: const Key('reader-view'),
          backgroundColor: c.bg,
          body: SafeArea(
            child: Column(
              children: [
                // ---- top bar
                Container(
                  decoration: BoxDecoration(
                    color: c.bar,
                    border: Border(bottom: BorderSide(color: c.line)),
                  ),
                  padding: const EdgeInsets.fromLTRB(8, 10, 16, 10),
                  child: Row(
                    children: [
                      TextButton.icon(
                        key: const Key('reader-close'),
                        style: TextButton.styleFrom(foregroundColor: c.fg),
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.chevron_left, size: 18),
                        label: Text(
                          wide ? 'Kembali' : 'Tutup',
                          style: AppFonts.sans(
                            size: 12,
                            weight: FontWeight.w500,
                            color: c.fg,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: wide
                              ? CrossAxisAlignment.start
                              : CrossAxisAlignment.center,
                          children: [
                            Text(
                              book.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.sans(
                                size: 15,
                                weight: FontWeight.w600,
                                color: c.fg,
                              ),
                            ),
                            Text(
                              '${book.author} · ${book.format}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.sans(size: 10, color: muted),
                            ),
                          ],
                        ),
                      ),
                      if (wide) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.emerald.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Tersinkron · Drive',
                            style: AppFonts.sans(
                              size: 11,
                              weight: FontWeight.w500,
                              color: const Color(0xFF047857),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      InkWell(
                        key: const Key('reader-theme'),
                        customBorder: const CircleBorder(),
                        onTap: controller.cycleReaderTheme,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: c.dot,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: c.fg.withValues(alpha: 0.25),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // ---- body
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: wide ? 56 : 32,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 680),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              sample.chapter.toUpperCase(),
                              style: AppFonts.sans(
                                size: 10,
                                weight: FontWeight.w600,
                                color: c.fg.withValues(alpha: 0.5),
                                letterSpacing: 1.4,
                              ),
                            ),
                            const SizedBox(height: 12),
                            for (final p in sample.paragraphs)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 20),
                                child: Text(
                                  p,
                                  style: AppFonts.serif(
                                    size: controller.readerFontSize,
                                    color: c.fg,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // ---- footer
                Container(
                  decoration: BoxDecoration(
                    color: c.bar,
                    border: Border(top: BorderSide(color: c.line)),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ProgressTrack(
                                      percent: pct,
                                      trackColor: c.fg.withValues(alpha: 0.1),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Hal ${book.currentPage} / '
                                      '${book.totalPages} · $pct%',
                                      key: const Key('reader-page-info'),
                                      style: AppFonts.sans(
                                        size: 10,
                                        weight: FontWeight.w500,
                                        color: c.fg.withValues(alpha: 0.6),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              ReaderFontButtons(
                                controller: controller,
                                fg: c.fg,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextButton(
                                  key: const Key('reader-prev'),
                                  style: TextButton.styleFrom(
                                    backgroundColor: c.fg.withValues(
                                      alpha: 0.06,
                                    ),
                                    foregroundColor: c.fg,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: () => controller.prevPage(book),
                                  child: Text(
                                    '← Sebelumnya',
                                    style: AppFonts.sans(
                                      size: 12,
                                      weight: FontWeight.w500,
                                      color: c.fg,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FilledButton(
                                  key: const Key('reader-next'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.ink,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: () => controller.nextPage(book),
                                  child: Text(
                                    'Berikutnya →',
                                    style: AppFonts.sans(
                                      size: 12,
                                      weight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class ReaderFontButtons extends StatelessWidget {
  const ReaderFontButtons({
    super.key,
    required this.controller,
    required this.fg,
  });

  final LibraryController controller;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    Widget btn(String label, double delta, String key) => InkWell(
      key: Key(key),
      borderRadius: BorderRadius.circular(6),
      onTap: () => controller.changeFontSize(delta),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Text(
          label,
          style: AppFonts.sans(size: 11, weight: FontWeight.w600, color: fg),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: fg.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn('A−', -1, 'reader-font-down'),
          btn('A+', 1, 'reader-font-up'),
        ],
      ),
    );
  }
}
