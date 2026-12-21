import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../app/theme.dart';
import '../data/drive_files.dart';
import '../data/library_controller.dart';
import '../data/models.dart';
import '../widgets/common.dart';
import 'reader_page.dart';

/// Reader for a PDF stored in the user's Google Drive. Same chrome as the
/// sample reader (top bar, progress, prev/next, theme), pages from pdfrx.
class PdfReaderPage extends StatefulWidget {
  const PdfReaderPage({
    super.key,
    required this.controller,
    required this.book,
    required this.loadBytes,
    required this.onProgress,
    required this.onReauth,
  });

  final LibraryController controller;
  final Book book;

  /// Downloads the PDF from Drive.
  final Future<Uint8List> Function() loadBytes;

  /// Called (debounced) when the page changes, to save the position.
  final void Function(int page, int total) onProgress;

  /// Called when the Drive token is missing or expired.
  final VoidCallback onReauth;

  @override
  State<PdfReaderPage> createState() => _PdfReaderPageState();
}

class _PdfReaderPageState extends State<PdfReaderPage> {
  final PdfViewerController _pdf = PdfViewerController();
  late Future<Uint8List> _bytes = widget.loadBytes();
  Timer? _saveTimer;
  int _page = 1;
  int _total = 0;

  @override
  void initState() {
    super.initState();
    _page = widget.book.currentPage < 1 ? 1 : widget.book.currentPage;
  }

  @override
  void dispose() {
    // Flush the last position when the reader closes.
    if (_saveTimer?.isActive ?? false) {
      _saveTimer?.cancel();
      _save();
    }
    super.dispose();
  }

  void _onPage(int page) {
    if (page == _page) return;
    setState(() => _page = page);
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 1200), _save);
  }

  void _save() {
    if (_total == 0) return;
    widget.book
      ..currentPage = _page
      ..totalPages = _total
      ..lastRead = 'Baru saja';
    widget.onProgress(_page, _total);
  }

  void _go(int delta) {
    if (_total == 0) return;
    final target = (_page + delta).clamp(1, _total);
    unawaited(_pdf.goToPage(pageNumber: target));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = ReaderColors.of(widget.controller.readerTheme);
        final pct = _total == 0 ? 0 : (_page / _total * 100).round();
        return Scaffold(
          key: const Key('pdf-reader-view'),
          backgroundColor: c.bg,
          body: SafeArea(
            child: Column(
              children: [
                _TopBar(
                  book: widget.book,
                  colors: c,
                  controller: widget.controller,
                ),
                Expanded(
                  child: FutureBuilder<Uint8List>(
                    future: _bytes,
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return _ErrorView(
                          error: snap.error,
                          colors: c,
                          onRetry: () =>
                              setState(() => _bytes = widget.loadBytes()),
                          onReauth: widget.onReauth,
                        );
                      }
                      final bytes = snap.data;
                      if (bytes == null) return _LoadingView(colors: c);
                      return PdfViewer.data(
                        bytes,
                        sourceName: 'drive:${widget.book.driveFileId}',
                        controller: _pdf,
                        initialPageNumber: _page,
                        params: PdfViewerParams(
                          backgroundColor: c.bg,
                          onViewerReady: (doc, _) {
                            setState(() => _total = doc.pages.length);
                            _save();
                          },
                          onPageChanged: (p) {
                            if (p != null) _onPage(p);
                          },
                        ),
                      );
                    },
                  ),
                ),
                _Footer(
                  colors: c,
                  page: _page,
                  total: _total,
                  percent: pct,
                  onPrev: () => _go(-1),
                  onNext: () => _go(1),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.book,
    required this.colors,
    required this.controller,
  });

  final Book book;
  final ReaderColors colors;
  final LibraryController controller;

  @override
  Widget build(BuildContext context) {
    final c = colors;
    return Container(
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
              'Tutup',
              style: AppFonts.sans(
                size: 12,
                weight: FontWeight.w500,
                color: c.fg,
              ),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  book.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.display(size: 19, color: c.fg),
                ),
                Text(
                  [
                    if (book.author.isNotEmpty) book.author,
                    book.format,
                    'Google Drive',
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.sans(
                    size: 10,
                    color: c.fg.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
          ),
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
                border: Border.all(color: c.fg.withValues(alpha: 0.25)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.colors,
    required this.page,
    required this.total,
    required this.percent,
    required this.onPrev,
    required this.onNext,
  });

  final ReaderColors colors;
  final int page;
  final int total;
  final int percent;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final c = colors;
    return Container(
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
              ProgressTrack(
                percent: percent,
                trackColor: c.fg.withValues(alpha: 0.1),
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  total == 0 ? 'Memuat…' : 'Hal $page / $total · $percent%',
                  key: const Key('reader-page-info'),
                  style: AppFonts.sans(
                    size: 10,
                    weight: FontWeight.w500,
                    color: c.fg.withValues(alpha: 0.6),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      key: const Key('reader-prev'),
                      style: TextButton.styleFrom(
                        backgroundColor: c.fg.withValues(alpha: 0.06),
                        foregroundColor: c.fg,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: page > 1 ? onPrev : null,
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
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: page < total ? onNext : null,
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
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView({required this.colors});

  final ReaderColors colors;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColors.brand,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Memuat dari Google Drive…',
            style: AppFonts.sans(
              size: 12,
              color: colors.fg.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.error,
    required this.colors,
    required this.onRetry,
    required this.onReauth,
  });

  final Object? error;
  final ReaderColors colors;
  final VoidCallback onRetry;
  final VoidCallback onReauth;

  @override
  Widget build(BuildContext context) {
    final needsLogin = error is DriveAuthException;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              needsLogin ? Icons.lock_outline : Icons.cloud_off_outlined,
              size: 32,
              color: colors.fg.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            Text(
              '$error',
              textAlign: TextAlign.center,
              style: AppFonts.sans(size: 13, color: colors.fg),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: Key(needsLogin ? 'reader-reauth' : 'reader-retry'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.ink),
              onPressed: needsLogin ? onReauth : onRetry,
              child: Text(
                needsLogin ? 'Masuk lagi dengan Google' : 'Coba lagi',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
