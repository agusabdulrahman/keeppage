import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../data/epub/epub_parser.dart';
import '../data/library_controller.dart';
import '../data/models.dart';
import '../widgets/highlight_sheet.dart';
import 'reader_chrome.dart';
import 'reader_page.dart';

/// Position inside an EPUB: chapter index + how far down the chapter.
class EpubPosition {
  const EpubPosition(this.chapter, this.fraction);

  /// Parses "3:0.42"; anything else is the start of the book.
  factory EpubPosition.parse(String? s) {
    final parts = (s ?? '').split(':');
    if (parts.length != 2) return const EpubPosition(0, 0);
    return EpubPosition(
      int.tryParse(parts[0]) ?? 0,
      (double.tryParse(parts[1]) ?? 0).clamp(0, 1),
    );
  }

  final int chapter;
  final double fraction;

  /// Progress through the whole book, 0–100.
  double percentOf(int chapters) =>
      chapters == 0 ? 0 : ((chapter + fraction) / chapters * 100).clamp(0, 100);

  @override
  String toString() => '$chapter:${fraction.toStringAsFixed(3)}';
}

/// Reader for an EPUB in the user's Google Drive: the book's text in the
/// design's reading style (Lora, themes, A− / A+), one chapter at a time.
class EpubReaderPage extends StatefulWidget {
  const EpubReaderPage({
    super.key,
    required this.controller,
    required this.book,
    required this.loadBytes,
    required this.onProgress,
    required this.onReauth,
    this.onAuthor,
    this.onHighlight,
  });

  final LibraryController controller;
  final Book book;
  final Future<Uint8List> Function() loadBytes;

  /// Called (debounced) with chapter number (1-based), chapter count, exact
  /// percent and the position string to store in `last_epub_cfi`.
  final void Function(int chapter, int chapters, double percent, String cfi)
  onProgress;
  final VoidCallback onReauth;

  /// Called once with the author from the EPUB metadata.
  final void Function(String author)? onAuthor;

  /// Saves a selected passage with its color, note, chapter (1-based) and
  /// position. Null hides the Highlight button (e.g. offline sample).
  final Future<void> Function(
    String quote,
    HighlightChoice choice,
    int chapter,
    String cfi,
  )?
  onHighlight;

  @override
  State<EpubReaderPage> createState() => _EpubReaderPageState();
}

class _EpubReaderPageState extends State<EpubReaderPage> {
  final ScrollController _scroll = ScrollController();
  late Future<EpubBook> _epub = _load();
  Timer? _saveTimer;
  late EpubPosition _pos = EpubPosition.parse(widget.book.lastEpubCfi);
  int _chapters = 0;
  String? _author;

  /// Currently selected text in the chapter ('' when none).
  String _selection = '';

  /// Bumped to clear the selection (new SelectionArea).
  int _selectionEpoch = 0;

  /// The selection captured when the Highlight button is pressed. On web a
  /// click outside the text can clear the selection before the tap ends.
  String? _pendingQuote;

  /// The Highlight button must not take focus: the text area clears its
  /// selection when it loses focus.
  final FocusNode _buttonFocus = FocusNode(
    canRequestFocus: false,
    skipTraversal: true,
  );

  void _onSelection(String text) {
    final t = text.trim();
    if (t != _selection) setState(() => _selection = t);
  }

  Future<void> _highlight() async {
    final save = widget.onHighlight;
    final quote = _pendingQuote ?? _selection;
    if (save == null || quote.isEmpty) {
      setState(() => _pendingQuote = null);
      return;
    }
    final choice = await showHighlightSheet(context, quote: quote);
    if (!mounted) return;
    if (choice == null) {
      setState(() => _pendingQuote = null);
      return;
    }
    try {
      await save(quote, choice, _pos.chapter + 1, _pos.toString());
      if (!mounted) return;
      setState(() {
        _pendingQuote = null;
        _selection = '';
        _selectionEpoch++;
      });
      showAppToast(context, 'Highlight disimpan');
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() => _pendingQuote = null);
      showAppToast(context, 'Gagal menyimpan highlight: $e');
    }
  }

  Future<EpubBook> _load() async {
    final bytes = await widget.loadBytes();
    // Off the UI thread on mobile/desktop (inline on web).
    final epub = await compute(parseEpub, bytes);
    // Rebuild the footer too (chapter count, prev/next), not only the text.
    if (mounted) {
      setState(() {
        _chapters = epub.chapters.length;
        if (_pos.chapter >= _chapters) _pos = const EpubPosition(0, 0);
      });
    }
    final author = epub.author;
    if (author != null && widget.book.author.isEmpty) {
      _author = author;
      widget.onAuthor?.call(author);
    }
    _restoreScroll(_pos.fraction);
    return epub;
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    if (_saveTimer?.isActive ?? false) {
      _saveTimer?.cancel();
      _save();
    }
    _scroll.dispose();
    _buttonFocus.dispose();
    super.dispose();
  }

  void _restoreScroll(double fraction) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent * fraction);
    });
  }

  void _onScroll() {
    final max = _scroll.position.maxScrollExtent;
    final f = max <= 0 ? 1.0 : (_scroll.offset / max).clamp(0.0, 1.0);
    _pos = EpubPosition(_pos.chapter, f);
    _scheduleSave();
    setState(() {});
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 1500), _save);
  }

  void _save() {
    if (_chapters == 0) return;
    final percent = _pos.percentOf(_chapters);
    final cfi = _pos.toString();
    widget.book
      ..currentPage = _pos.chapter + 1
      ..totalPages = _chapters
      ..progressPercent = percent
      ..lastEpubCfi = cfi
      ..lastRead = 'Baru saja';
    widget.onProgress(_pos.chapter + 1, _chapters, percent, cfi);
  }

  void _goChapter(int index) {
    if (index < 0 || index >= _chapters) return;
    setState(() {
      _pos = EpubPosition(index, 0);
      _selection = '';
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _scheduleSave();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = ReaderColors.of(widget.controller.readerTheme);
        final pct = _pos.percentOf(_chapters).round();
        return Scaffold(
          key: const Key('epub-reader-view'),
          backgroundColor: c.bg,
          body: SafeArea(
            child: Column(
              children: [
                ReaderTopBar(
                  book: widget.book,
                  colors: c,
                  controller: widget.controller,
                  author: _author,
                ),
                Expanded(
                  child: FutureBuilder<EpubBook>(
                    future: _epub,
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return ReaderErrorView(
                          error: snap.error,
                          colors: c,
                          onRetry: () => setState(() => _epub = _load()),
                          onReauth: widget.onReauth,
                        );
                      }
                      final epub = snap.data;
                      if (epub == null) return ReaderLoadingView(colors: c);
                      final canHighlight =
                          widget.onHighlight != null &&
                          (_selection.isNotEmpty || _pendingQuote != null);
                      return Stack(
                        children: [
                          _ChapterView(
                            // New chapter or saved highlight: fresh selection.
                            key: ValueKey('${_pos.chapter}/$_selectionEpoch'),
                            chapter: epub.chapters[_pos.chapter],
                            colors: c,
                            fontSize: widget.controller.readerFontSize,
                            scroll: _scroll,
                            onSelection: _onSelection,
                          ),
                          if (canHighlight)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 16,
                              child: Center(
                                child: Listener(
                                  // Runs before focus or selection changes.
                                  onPointerDown: (_) {
                                    if (_selection.isNotEmpty) {
                                      _pendingQuote = _selection;
                                    }
                                  },
                                  child: FilledButton.icon(
                                    key: const Key('epub-highlight'),
                                    focusNode: _buttonFocus,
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
                            ),
                        ],
                      );
                    },
                  ),
                ),
                ReaderFooter(
                  colors: c,
                  label: _chapters == 0
                      ? 'Memuat…'
                      : 'Bab ${_pos.chapter + 1} / $_chapters · $pct%',
                  percent: pct,
                  prevLabel: '← Bab sebelumnya',
                  nextLabel: 'Bab berikutnya →',
                  onPrev: _pos.chapter > 0
                      ? () => _goChapter(_pos.chapter - 1)
                      : null,
                  onNext: _pos.chapter < _chapters - 1
                      ? () => _goChapter(_pos.chapter + 1)
                      : null,
                  trailing: ReaderFontButtons(
                    controller: widget.controller,
                    fg: c.fg,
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

class _ChapterView extends StatelessWidget {
  const _ChapterView({
    super.key,
    required this.chapter,
    required this.colors,
    required this.fontSize,
    required this.scroll,
    required this.onSelection,
  });

  final EpubChapter chapter;
  final ReaderColors colors;
  final double fontSize;
  final ScrollController scroll;
  final ValueChanged<String> onSelection;

  @override
  Widget build(BuildContext context) {
    final c = colors;
    final wide = MediaQuery.sizeOf(context).width >= kWideBreakpoint;
    return SingleChildScrollView(
      key: const Key('epub-chapter'),
      controller: scroll,
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: wide ? 56 : 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: SelectionArea(
            onSelectionChanged: (content) =>
                onSelection(content?.plainText ?? ''),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  chapter.title.toUpperCase(),
                  style: AppFonts.sans(
                    size: 10,
                    weight: FontWeight.w600,
                    color: c.fg.withValues(alpha: 0.5),
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                for (final b in chapter.blocks)
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: b.type == EpubBlockType.heading ? 14 : 20,
                    ),
                    child: switch (b.type) {
                      EpubBlockType.heading => Text(
                        b.text,
                        style: AppFonts.display(
                          size: fontSize * 1.5,
                          color: c.fg,
                          height: 1.2,
                        ),
                      ),
                      EpubBlockType.quote => Container(
                        padding: const EdgeInsets.only(left: 14),
                        decoration: BoxDecoration(
                          border: Border(
                            left: BorderSide(
                              color: c.fg.withValues(alpha: 0.25),
                              width: 2,
                            ),
                          ),
                        ),
                        child: Text(
                          b.text,
                          style: AppFonts.serif(
                            size: fontSize,
                            color: c.fg.withValues(alpha: 0.85),
                            italic: true,
                          ),
                        ),
                      ),
                      EpubBlockType.paragraph => Text(
                        b.text,
                        style: AppFonts.serif(size: fontSize, color: c.fg),
                      ),
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
