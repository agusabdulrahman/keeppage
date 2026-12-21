import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../data/library_controller.dart';
import '../data/models.dart';
import 'reader_chrome.dart';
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
                ReaderTopBar(
                  book: widget.book,
                  colors: c,
                  controller: widget.controller,
                ),
                Expanded(
                  child: FutureBuilder<Uint8List>(
                    future: _bytes,
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return ReaderErrorView(
                          error: snap.error,
                          colors: c,
                          onRetry: () =>
                              setState(() => _bytes = widget.loadBytes()),
                          onReauth: widget.onReauth,
                        );
                      }
                      final bytes = snap.data;
                      if (bytes == null) return ReaderLoadingView(colors: c);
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
                ReaderFooter(
                  colors: c,
                  label: _total == 0
                      ? 'Memuat…'
                      : 'Hal $_page / $_total · $pct%',
                  percent: pct,
                  onPrev: _page > 1 ? () => _go(-1) : null,
                  onNext: _page < _total ? () => _go(1) : null,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
