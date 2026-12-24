import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../app/theme.dart';
import '../data/epub/highlight_ranges.dart';
import '../data/error_message.dart';
import '../data/library_controller.dart';
import '../data/models.dart';
import '../widgets/highlight_sheet.dart';
import 'epub_reader_page.dart';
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
    this.onHighlight,
    this.initialPage,
  });

  /// Opens here instead of the saved page, which is kept (with a button back
  /// to it) until the user reads two pages away from here.
  final int? initialPage;

  final LibraryController controller;
  final Book book;

  /// Downloads the PDF from Drive.
  final Future<Uint8List> Function() loadBytes;

  /// Called (debounced) when the page changes, to save the position.
  final void Function(int page, int total) onProgress;

  /// Called when the Drive token is missing or expired.
  final VoidCallback onReauth;

  /// Saves a selected passage with its color, note, page and position
  /// ("page:fraction of the page text"). Null hides the Highlight button.
  final Future<void> Function(
    String quote,
    HighlightChoice choice,
    int page,
    String position,
  )?
  onHighlight;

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
    _page =
        widget.initialPage ??
        (widget.book.currentPage < 1 ? 1 : widget.book.currentPage);
    widget.controller.addListener(_refreshMarks);
    final saved = widget.book.currentPage;
    if (widget.initialPage != null &&
        saved >= 1 &&
        saved != widget.initialPage) {
      _returnTo = saved;
    }
  }

  PdfDocument? _doc;

  /// The saved page being protected; null once saving is normal.
  int? _returnTo;

  /// Page changes while the file is still settling don't count as reading.
  bool _userMoved = false;

  void _goBack() {
    final saved = _returnTo;
    if (saved == null) return;
    setState(() => _returnTo = null);
    unawaited(_pdf.goToPage(pageNumber: saved));
    _scheduleSave();
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 1200), _save);
  }

  /// Selected text, one range per page.
  List<PdfPageTextRange> _selected = const [];
  int _selectionChange = 0;

  /// Coloured boxes of the saved highlights, per page number.
  Map<int, List<(PdfRect, Color)>> _marks = const {};
  String _marked = '';

  Future<void> _onSelection(PdfTextSelection selection) async {
    final change = ++_selectionChange;
    final ranges = await selection.getSelectedTextRanges();
    if (!mounted || change != _selectionChange) return;
    setState(() {
      _selected = [
        for (final r in ranges)
          if (r.text.trim().isNotEmpty) r,
      ];
    });
  }

  /// Finds this book's highlights in the page texts, when they change.
  Future<void> _refreshMarks() async {
    final doc = _doc;
    if (doc == null) return;
    final mine = [
      for (final h in widget.controller.highlights)
        if (h.bookId == widget.book.id &&
            h.page >= 1 &&
            h.page <= doc.pages.length)
          h,
    ];
    final signature = [for (final h in mine) h.id].join(',');
    if (signature == _marked) return;
    _marked = signature;

    final marks = <int, List<(PdfRect, Color)>>{};
    for (final page in {for (final h in mine) h.page}) {
      final text = await doc.pages[page - 1].loadStructuredText();
      final runs = colorRuns(
        [text.fullText],
        [
          for (final h in mine)
            if (h.page == page)
              (
                quote: h.quote,
                fraction: EpubPosition.parse(h.epubCfi).fraction,
                color: h.accent,
              ),
        ],
      );
      marks[page] = [
        for (final run in runs.single)
          for (final box in PdfPageTextRange(
            pageText: text,
            start: run.start,
            end: run.end,
          ).enumerateFragmentBoundingRects())
            (box.bounds, run.color),
      ];
    }
    // A newer change (or closing the reader) makes this result stale.
    if (!mounted || signature != _marked) return;
    setState(() => _marks = marks);
    if (_pdf.isReady) _pdf.invalidate();
  }

  void _paintMarks(Canvas canvas, Rect pageRect, PdfPage page) {
    for (final (box, color)
        in _marks[page.pageNumber] ?? const <(PdfRect, Color)>[]) {
      canvas.drawRect(
        box.toRectInDocument(page: page, pageRect: pageRect),
        Paint()
          ..color = color.withValues(alpha: 0.4)
          ..blendMode = BlendMode.multiply,
      );
    }
  }

  Future<void> _highlight() async {
    final save = widget.onHighlight;
    final ranges = _selected;
    if (save == null || ranges.isEmpty) return;
    String clean(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();
    final choice = await showHighlightSheet(
      context,
      quote: clean(ranges.map((r) => r.text).join(' ')),
    );
    if (choice == null || !mounted) return;
    try {
      // A selection across pages is saved per page; the note goes once.
      for (final (i, r) in ranges.indexed) {
        final fraction = r.start / r.pageText.fullText.length;
        await save(
          clean(r.text),
          (color: choice.color, note: i == 0 ? choice.note : ''),
          r.pageNumber,
          '${r.pageNumber}:${fraction.toStringAsFixed(3)}',
        );
      }
      if (!mounted) return;
      await _pdf.textSelectionDelegate.clearTextSelection();
      if (!mounted) return;
      setState(() => _selected = const []);
      showAppToast(context, 'Highlight disimpan');
    } on Exception catch (e) {
      if (mounted) {
        showAppToast(context, 'Highlight gagal disimpan. ${errorMessage(e)}');
      }
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_refreshMarks);
    // Flush the last position when the reader closes.
    if (_saveTimer?.isActive ?? false) {
      _saveTimer?.cancel();
      _save();
    }
    super.dispose();
  }

  void _onPage(int page) {
    if (page == _page) return;
    setState(() {
      _page = page;
      final from = widget.initialPage;
      if (_userMoved && from != null && (page - from).abs() >= 2) {
        _returnTo = null;
      }
    });
    _scheduleSave();
  }

  void _save() {
    if (_total == 0 || _returnTo != null) return;
    widget.book
      ..currentPage = _page
      ..totalPages = _total
      ..lastRead = 'Baru saja';
    widget.onProgress(_page, _total);
  }

  void _go(int delta) {
    if (_total == 0) return;
    _userMoved = true;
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
                      // A retry keeps the old error until the new load ends.
                      if (snap.hasError &&
                          snap.connectionState == ConnectionState.done) {
                        return ReaderErrorView(
                          error: snap.error,
                          colors: c,
                          onRetry: () => setState(() {
                            _bytes = widget.loadBytes();
                          }),
                          onReauth: widget.onReauth,
                        );
                      }
                      final bytes = snap.data;
                      if (bytes == null) return ReaderLoadingView(colors: c);
                      final viewer = PdfViewer.data(
                        bytes,
                        sourceName: 'drive:${widget.book.driveFileId}',
                        controller: _pdf,
                        initialPageNumber: _page,
                        params: PdfViewerParams(
                          backgroundColor: c.bg,
                          onViewerReady: (doc, _) {
                            setState(() => _total = doc.pages.length);
                            _save();
                            _doc = doc;
                            unawaited(_refreshMarks());
                          },
                          textSelectionParams: PdfTextSelectionParams(
                            onTextSelectionChange: _onSelection,
                          ),
                          pagePaintCallbacks: [_paintMarks],
                          onPageChanged: (p) {
                            if (p != null) _onPage(p);
                          },
                        ),
                      );
                      return Stack(
                        children: [
                          Listener(
                            onPointerDown: (_) => _userMoved = true,
                            onPointerSignal: (_) => _userMoved = true,
                            child: viewer,
                          ),
                          if (_returnTo case final saved?)
                            ReaderReturnButton(
                              label: 'Kembali ke hal $saved',
                              onPressed: _goBack,
                            ),
                          if (widget.onHighlight != null &&
                              _selected.isNotEmpty)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 16,
                              child: Center(
                                child: FilledButton.icon(
                                  key: const Key('pdf-highlight'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.ink,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 12,
                                    ),
                                  ),
                                  onPressed: _highlight,
                                  icon: const Icon(
                                    Icons.border_color_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('Highlight'),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                ReaderFooter(
                  colors: c,
                  label: _total == 0 ? '' : 'Hal $_page / $_total · $pct%',
                  percent: pct,
                  onPrev: _total > 0 && _page > 1 ? () => _go(-1) : null,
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
