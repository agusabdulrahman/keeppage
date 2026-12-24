import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../data/epub/epub_parser.dart';
import '../data/epub/highlight_ranges.dart';
import '../data/error_message.dart';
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
    this.initialPosition,
  });

  /// Opens here ("chapter:fraction") instead of the saved reading position,
  /// which is kept (with a button back to it) until about two screens have
  /// been read from here.
  final String? initialPosition;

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
  late EpubPosition _pos = EpubPosition.parse(
    widget.initialPosition ?? widget.book.lastEpubCfi,
  );

  /// The reading position being protected; null once saving is normal.
  late EpubPosition? _returnTo =
      widget.initialPosition == null || widget.book.lastEpubCfi == null
      ? null
      : EpubPosition.parse(widget.book.lastEpubCfi);
  late final EpubPosition _openedAt = _pos;

  /// Two screens from the highlight, or two chapters away, is reading on.
  void _releaseWhenReadOn() {
    if (_returnTo == null || !_scroll.hasClients) return;
    final chapters = (_pos.chapter - _openedAt.chapter).abs();
    final view = _scroll.position.viewportDimension;
    final from = chapters == 0
        ? _openedAt.fraction * _scroll.position.maxScrollExtent
        : 0.0;
    final read = (_scroll.offset - from).abs();
    if (chapters >= 2 || read >= view * (chapters == 0 ? 2 : 1)) {
      _returnTo = null;
    }
  }

  void _goBack() {
    final saved = _returnTo;
    if (saved == null) return;
    setState(() {
      _returnTo = null;
      _pos = saved;
      _selection = '';
    });
    _restoreScroll(saved.fraction);
    _scheduleSave();
  }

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
      showAppToast(context, 'Highlight gagal disimpan. ${errorMessage(e)}');
    }
  }

  /// This chapter's saved highlights, newest first.
  List<Passage> _passages() => [
    for (final h in widget.controller.highlights)
      if (h.bookId == widget.book.id && h.page == _pos.chapter + 1)
        (
          quote: h.quote,
          fraction: EpubPosition.parse(h.epubCfi).fraction,
          color: h.accent,
        ),
  ];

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
    _releaseWhenReadOn();
    _scheduleSave();
    setState(() {});
  }

  void _scheduleSave() {
    if (_returnTo != null) return;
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
      if ((index - _openedAt.chapter).abs() >= 2) _returnTo = null;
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
                      // A retry keeps the old error until the new load ends.
                      if (snap.hasError &&
                          snap.connectionState == ConnectionState.done) {
                        return ReaderErrorView(
                          error: snap.error,
                          colors: c,
                          onRetry: () => setState(() {
                            _epub = _load();
                          }),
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
                            key: ValueKey(_pos.chapter),
                            selectionEpoch: _selectionEpoch,
                            passages: _passages(),
                            chapter: epub.chapters[_pos.chapter],
                            colors: c,
                            fontSize: widget.controller.readerFontSize,
                            scroll: _scroll,
                            onSelection: _onSelection,
                          ),
                          if (_returnTo case final saved?)
                            ReaderReturnButton(
                              label: saved.chapter == _pos.chapter
                                  ? 'Kembali ke posisi terakhir'
                                  : 'Kembali ke Bab ${saved.chapter + 1}',
                              onPressed: _goBack,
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
                      ? ''
                      : 'Bab ${_pos.chapter + 1} / $_chapters · $pct%',
                  percent: pct,
                  prevLabel: '← Bab sebelumnya',
                  nextLabel: 'Bab berikutnya →',
                  onPrev: _chapters > 0 && _pos.chapter > 0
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
    required this.selectionEpoch,
    required this.passages,
  });

  /// Bumped to drop the selection without losing the scroll position.
  final int selectionEpoch;
  final List<Passage> passages;

  final EpubChapter chapter;
  final ReaderColors colors;
  final double fontSize;
  final ScrollController scroll;
  final ValueChanged<String> onSelection;

  @override
  Widget build(BuildContext context) {
    final c = colors;
    final wide = MediaQuery.sizeOf(context).width >= kWideBreakpoint;
    final title = chapter.title.toUpperCase();
    final runs = colorRuns([
      title,
      for (final b in chapter.blocks) b.text,
    ], passages);
    // Stronger on the dark theme, where a faint tint disappears.
    final tint = c.fg.computeLuminance() > 0.5 ? 0.45 : 0.35;

    Widget marked(String text, int index, TextStyle style) {
      if (runs[index].isEmpty) return Text(text, style: style);
      final spans = <TextSpan>[];
      var done = 0;
      for (final run in runs[index]) {
        spans
          ..add(TextSpan(text: text.substring(done, run.start)))
          ..add(
            TextSpan(
              text: text.substring(run.start, run.end),
              style: TextStyle(
                backgroundColor: run.color.withValues(alpha: tint),
              ),
            ),
          );
        done = run.end;
      }
      spans.add(TextSpan(text: text.substring(done)));
      return Text.rich(TextSpan(children: spans), style: style);
    }

    return SingleChildScrollView(
      key: const Key('epub-chapter'),
      controller: scroll,
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: wide ? 56 : 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: SelectionArea(
            key: ValueKey(selectionEpoch),
            onSelectionChanged: (content) =>
                onSelection(content?.plainText ?? ''),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                marked(
                  title,
                  0,
                  AppFonts.sans(
                    size: 10,
                    weight: FontWeight.w600,
                    color: c.fg.withValues(alpha: 0.5),
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                for (final (i, b) in chapter.blocks.indexed)
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: b.type == EpubBlockType.heading ? 14 : 20,
                    ),
                    child: switch (b.type) {
                      EpubBlockType.heading => marked(
                        b.text,
                        i + 1,
                        AppFonts.display(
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
                        child: marked(
                          b.text,
                          i + 1,
                          AppFonts.serif(
                            size: fontSize,
                            color: c.fg.withValues(alpha: 0.85),
                            italic: true,
                          ),
                        ),
                      ),
                      EpubBlockType.paragraph => marked(
                        b.text,
                        i + 1,
                        AppFonts.serif(size: fontSize, color: c.fg),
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
