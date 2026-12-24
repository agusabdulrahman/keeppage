import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/auth_service.dart';
import '../data/books_repository.dart';
import '../data/covers.dart';
import '../data/drive_files.dart';
import '../data/drive_picker/drive_picker.dart';
import '../data/error_message.dart';
import '../data/highlights_repository.dart';
import '../data/library_controller.dart';
import '../data/models.dart';
import '../data/new_books.dart';
import '../data/reading_stats.dart';
import '../data/subscription_service.dart';
import '../pages/epub_reader_page.dart';
import '../pages/home_page.dart';
import '../pages/other_pages.dart';
import '../pages/pdf_reader_page.dart';
import '../pages/profile_page.dart';
import '../pages/reader_page.dart';
import '../data/undoable_delete.dart';
import '../widgets/book_sheets.dart';
import '../widgets/highlight_sheet.dart';
import '../widgets/selection_bars.dart';
import '../widgets/add_book_sheet.dart';
import '../widgets/drive_picker.dart';
import '../widgets/legal_links.dart';
import '../widgets/load_error.dart';
import '../widgets/pro_lock.dart';
import 'env.dart';
import 'pro_limits.dart';
import 'theme.dart';

/// One app, two layouts that share the same pages and state:
/// - width < [kWideBreakpoint]: mobile (header + 5-tab bottom nav, sheet picker)
/// - width >= [kWideBreakpoint]: web (sidebar + top bar, dialog picker)
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.controller, this.auth, this.subscription});

  final LibraryController? controller;

  /// Shared with [EntryGate]; when null the shell owns its own.
  final AuthService? auth;

  /// Replaced by a fake in tests; the shell disposes it.
  final SubscriptionService? subscription;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  late final LibraryController _c = widget.controller ?? LibraryController();
  late final AuthService _auth = widget.auth ?? AuthService();
  late final SubscriptionService _subs =
      widget.subscription ?? SubscriptionService();
  final ScrollController _scroll = ScrollController();
  String? _loadedForEmail;

  /// False until the account's books arrived once; [_loadError] says why.
  bool _booksLoaded = false;
  Object? _loadError;

  /// Opened by the installed PWA as `?pick=drive`: run the Drive Picker in
  /// this browser tab (it has a Back button), then close the tab.
  final bool _pickTab =
      kIsWeb && Uri.base.queryParameters['pick'] == kPickInTabValue;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
    unawaited(_startSubscriptions());
  }

  /// Back in the app (e.g. from the Drive tab): show the new books.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Don't lose a confirmed deletion if the app is closed while waiting.
    if (state == AppLifecycleState.paused) unawaited(_removal.commit());
    if (state == AppLifecycleState.resumed && _auth.isSignedIn) {
      unawaited(_loadRemoteBooks());
    }
  }

  /// Signed in → load the user's books from Supabase (once per account);
  /// otherwise keep the sample data.
  Future<void> _startSubscriptions() async {
    await _subs.start();
    await _subs.syncUser(_auth.user?.id);
  }

  void _onAuthChanged() {
    unawaited(_subs.syncUser(_auth.user?.id));
    final email = _auth.user?.email;
    if (email == null) _loadError = null;
    if (email == null || email == _loadedForEmail) return;
    _loadedForEmail = email;
    _booksLoaded = false;
    _loadError = null;
    _newBooks.reset();
    _c
      ..setLoading(true)
      ..replaceBooks(const [])
      ..replaceHighlights(const []);
    unawaited(_loadRemoteBooks().whenComplete(() => _c.setLoading(false)));
    if (_pickTab) unawaited(_pickFromDrive(closeTabWhenDone: true));
  }

  Future<void> _loadRemoteBooks() async {
    try {
      final books = await BooksRepository(
        Supabase.instance.client,
      ).fetchBooks().timeout(const Duration(seconds: 20));
      if (!mounted) return;
      _booksLoaded = true;
      if (_loadError != null) setState(() => _loadError = null);
      _c.replaceBooks([
        for (final b in books)
          if (!_removal.hiddenIds.contains(b.id)) b,
      ]);
      final added = _newBooks.addedIn(books.map((b) => b.id));
      unawaited(_makeMissingCovers(books, spinnerFor: added));
      unawaited(_loadStats());
      unawaited(_loadHighlights());
    } on Exception catch (e) {
      if (!mounted) return;
      // Books already on screen stay there.
      if (_booksLoaded) {
        showAppToast(context, 'Buku gagal dimuat. ${errorMessage(e)}');
      } else {
        setState(() => _loadError = e);
      }
    }
  }

  Future<void> _retryBooks() async {
    _c.setLoading(true);
    await _loadRemoteBooks();
    if (mounted) _c.setLoading(false);
  }

  Future<void> _loadHighlights() async {
    try {
      final hs = await HighlightsRepository(
        Supabase.instance.client,
      ).fetchHighlights();
      if (mounted) _c.replaceHighlights(hs);
    } on Exception catch (e) {
      debugPrint('highlights not loaded: $e');
    }
  }

  Future<void> _deleteHighlight(Highlight h) async {
    final id = h.id;
    if (id == null) return;
    try {
      await HighlightsRepository(Supabase.instance.client).deleteHighlight(id);
      if (!mounted) return;
      _c.replaceHighlights([
        for (final x in _c.highlights)
          if (x.id != id) x,
      ]);
      showAppToast(context, 'Highlight dihapus');
    } on Exception catch (e) {
      if (mounted) showAppToast(context, 'Gagal menghapus. ${errorMessage(e)}');
    }
  }

  late final UndoableDelete _removal = UndoableDelete(
    _c,
    delete: (b) => BooksRepository(Supabase.instance.client).deleteBook(b),
    onDeleted: () {
      if (!mounted) return;
      // Their highlights and reading sessions are gone too.
      unawaited(_loadHighlights());
      unawaited(_loadStats());
    },
    onError: (e) {
      if (mounted) showAppToast(context, 'Gagal menghapus. ${errorMessage(e)}');
    },
  );

  Future<void> _deleteBooks(List<Book> books) async {
    if (!await confirmDeleteBooks(context, books) || !mounted) return;
    _c.endSelection();
    _removal.remove(books);
    showUndoToast(
      context,
      '${books.length} buku dihapus dari rak',
      duration: UndoableDelete.window,
      onUndo: _removal.undo,
    );
  }

  /// Real reading stats once signed in; null shows the design's sample.
  ReadingStats? _stats;

  Future<void> _loadStats() async {
    final today = DateTime.now();
    // Enough history for the heatmap; longer streaks still count up to it.
    final since = DateTime(today.year, today.month, today.day - 365);
    try {
      final days = await BooksRepository(
        Supabase.instance.client,
      ).fetchDailyReading(since: since);
      if (mounted) {
        setState(() => _stats = ReadingStats.from(days, today: today));
      }
    } on Exception catch (e) {
      debugPrint('stats not loaded: $e');
    }
  }

  /// Book ids whose cover was already tried in this session.
  final Set<String> _coverTried = {};
  final List<Book> _coverQueue = [];
  final Set<String> _coverPending = {};
  final NewBooks _newBooks = NewBooks();
  bool _makingCovers = false;

  /// Reads the real cover, title and author from each Drive file that has
  /// none yet (new books right after the Picker, older books once), one
  /// file at a time in the background, then reloads the shelves. Only the
  /// books in [spinnerFor] show it; older ones are retried quietly.
  Future<void> _makeMissingCovers(
    List<Book> books, {
    required Set<String> spinnerFor,
  }) async {
    final todo = books
        .where((b) => b.isRemote && b.coverPath == null)
        .where((b) => _coverTried.add(b.id))
        .toList();
    if (todo.isEmpty) return;
    _coverQueue.addAll(todo);
    _coverPending.addAll(todo.map((b) => b.id).where(spinnerFor.contains));
    _c.setPendingCovers({..._coverPending});
    if (_makingCovers) return;
    _makingCovers = true;
    final repo = BooksRepository(Supabase.instance.client);
    try {
      // Books added while a batch runs join the queue.
      while (_coverQueue.isNotEmpty && mounted) {
        final done = <String>[];
        var changed = false;
        while (_coverQueue.isNotEmpty) {
          final b = _coverQueue.removeAt(0);
          done.add(b.id);
          try {
            final token = await _auth.getDriveAccessToken();
            if (token == null) return;
            final bytes = await downloadDriveFile(b.driveFileId, token);
            final info = await readBookFileInfo(bytes, b.format);
            await repo.saveFileInfo(
              b.id,
              coverJpeg: info.coverJpeg,
              title: info.title,
              author: info.author,
              pages: b.totalPages == 0 ? info.pages : null,
            );
            changed = true;
          } on Exception catch (e) {
            debugPrint('cover for ${b.id} failed: $e');
          }
        }
        if (changed && mounted) await _loadRemoteBooks();
        _coverPending.removeAll(done);
        if (mounted) _c.setPendingCovers({..._coverPending});
      }
    } finally {
      _makingCovers = false;
      // Stopped early (no token or an error): nothing is loading any more.
      _coverQueue.clear();
      _coverPending.clear();
      if (mounted) _c.setPendingCovers(const {});
    }
  }

  Future<void> _signIn() async {
    try {
      await _auth.signInWithGoogle();
    } on Exception catch (e) {
      if (mounted) showAppToast(context, 'Gagal masuk. ${errorMessage(e)}');
    }
  }

  Future<void> _signOut() async {
    await _removal.commit();
    await _auth.signOut();
    _loadedForEmail = null;
    _stats = null;
    if (mounted) showAppToast(context, 'Kamu sudah keluar');
  }

  Future<void> _deleteAccount() async {
    await _removal.commit();
    await _auth.deleteAccount();
    _loadedForEmail = null;
    _stats = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _auth.removeListener(_onAuthChanged);
    if (widget.auth == null) _auth.dispose();
    if (widget.controller == null) _c.dispose();
    _scroll.dispose();
    _subs.dispose();
    super.dispose();
  }

  void _navigate(AppRoute r) {
    _c.navigate(r);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// Free limits apply only where Pro can be bought (Android and iOS), so
  /// nobody is locked out without a way to upgrade.
  bool get _limited => _subs.isSupported && !_subs.isPro;

  Future<void> _offerUpgrade() async {
    if (await showBookLimitDialog(context)) await _subs.presentPaywall();
  }

  /// Opens the book where [h] was highlighted.
  void _openHighlight(Highlight h) {
    final book = _c.bookById(h.bookId ?? '');
    if (book == null) {
      showAppToast(context, 'Buku ini sudah tidak ada di rak');
      return;
    }
    _openBook(book, at: h);
  }

  void _openBook(Book b, {Highlight? at}) {
    if (_limited && !canOpenWithoutPro(b, _c.books)) {
      unawaited(_offerUpgrade());
      return;
    }
    if (b.isRemote) {
      _openDriveBook(b, at: at);
      return;
    }
    _c.openBook(b);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => ReaderPage(controller: _c, book: b),
      ),
    );
  }

  /// Opens a book whose file lives in Google Drive.
  void _openDriveBook(Book b, {Highlight? at}) {
    final repo = BooksRepository(Supabase.instance.client);
    final startedAt = DateTime.now();
    final savedPage = b.currentPage;
    final startPage = at?.page ?? savedPage;
    unawaited(repo.recordOpen(b).catchError((Object _) {}));
    // A fresh token per load: renewed by the google-token Edge Function,
    // so no new Google sign-in every hour.
    Future<Uint8List> loadBytes() async {
      final token = await _auth.getDriveAccessToken();
      if (token == null) throw const DriveAuthException();
      return downloadDriveFile(b.driveFileId, token);
    }

    void reauth() => unawaited(_auth.signInWithGoogle());

    Future<void> saveHighlight(
      String quote,
      HighlightChoice choice,
      int page,
      String position,
    ) async {
      await HighlightsRepository(Supabase.instance.client).addHighlight(
        bookId: b.id,
        quote: quote,
        note: choice.note,
        color: choice.color,
        page: page,
        epubCfi: position,
      );
      unawaited(_loadHighlights());
    }

    final Widget reader = b.format == 'EPUB'
        ? EpubReaderPage(
            controller: _c,
            book: b,
            loadBytes: loadBytes,
            initialPosition: at == null
                ? null
                : at.epubCfi ?? '${at.page - 1}:0',
            onProgress: (chapter, chapters, percent, cfi) => unawaited(
              repo
                  .saveProgress(
                    b.id,
                    currentPage: chapter,
                    totalPages: chapters,
                    percent: percent,
                    epubCfi: cfi,
                  )
                  .catchError((Object _) {}),
            ),
            onAuthor: (author) => unawaited(
              repo.saveAuthorIfMissing(b.id, author).catchError((Object _) {}),
            ),
            onHighlight: saveHighlight,
            onReauth: reauth,
          )
        : PdfReaderPage(
            controller: _c,
            book: b,
            loadBytes: loadBytes,
            initialPage: at?.page,
            onProgress: (page, total) => unawaited(
              repo
                  .saveProgress(b.id, currentPage: page, totalPages: total)
                  .catchError((Object _) {}),
            ),
            onHighlight: saveHighlight,
            onReauth: reauth,
          );
    unawaited(
      Navigator.of(context)
          .push(
            MaterialPageRoute<void>(
              fullscreenDialog: true,
              builder: (_) => reader,
            ),
          )
          .then((_) async {
            final session = sessionFor(
              elapsed: DateTime.now().difference(startedAt),
              startPage: startPage,
              // Looking at a highlight without moving reads no pages.
              endPage: at != null && b.currentPage == savedPage
                  ? startPage
                  : b.currentPage,
            );
            if (session != null) {
              try {
                await repo.recordSession(
                  b.id,
                  day: startedAt,
                  minutes: session.minutes,
                  pages: session.pages,
                );
              } on Exception catch (e) {
                debugPrint('reading session not saved: $e');
              }
            }
            // Refresh labels/progress, shelves and Statistik.
            await _loadRemoteBooks();
          }),
    );
  }

  /// Signed in on web → choose "Upload dari perangkat" or "Pilih dari
  /// Drive". Android and iOS open the system file picker (Drive can be listed there).
  /// Offline → the design's sample picker.
  void _openPicker(bool wide) {
    if (!_auth.isSignedIn) {
      if (_auth.isConfigured) {
        showAppToast(context, 'Masuk dengan Google dulu di menu Profil');
        _navigate(AppRoute.drive);
      } else {
        unawaited(showDrivePicker(context, _c, wide: wide));
      }
      return;
    }
    if (!canAddBooks) {
      showAppToast(context, 'Tambah buku belum tersedia di perangkat ini');
      return;
    }
    // No Google Picker outside the web: skip the choice.
    if (!kHasInAppPicker) {
      _uploadFromDevice();
      return;
    }
    unawaited(
      showAddBookSheet(
        context,
        isIos: isIosBrowser(),
        // Both run inside the tap: the file dialog needs a user gesture.
        onUpload: _uploadFromDevice,
        onPickFromDrive: () {
          if (isStandaloneApp()) {
            _openPickerInBrowserTab();
          } else {
            unawaited(_pickFromDrive());
          }
        },
      ),
    );
  }

  /// The PWA has no Back button for Google's cookie prompt: run the Picker
  /// in a browser tab; the shelves reload when the app is resumed.
  void _openPickerInBrowserTab() {
    final url = Uri.base.replace(
      path: '/',
      queryParameters: {'pick': kPickInTabValue},
      fragment: '',
    );
    unawaited(launchUrl(url, webOnlyWindowName: '_blank'));
    showAppToast(context, 'Pilih file di tab browser, lalu kembali ke sini');
  }

  /// Token for Drive, or null after asking the user to sign in again.
  Future<String?> _driveTokenOrSignIn() async {
    final token = await _auth.getDriveAccessToken();
    if (!mounted) return null;
    if (token == null) {
      // No refresh token on the server (or Google revoked it).
      showAppToast(context, 'Izinkan akses Drive lagi…');
      await _auth.signInWithGoogle();
    }
    return token;
  }

  /// Device file dialog → upload to "Keeppage" in the user's Drive →
  /// add to the library. No Google Picker, so it also works in the PWA.
  void _uploadFromDevice() {
    // Must start before any await: browsers open file dialogs only during
    // the tap.
    final chosen = chooseLocalFiles();
    unawaited(() async {
      final count = await chosen;
      if (count == 0 || !mounted) return;
      try {
        final token = await _driveTokenOrSignIn();
        if (token == null || !mounted) return;
        showAppToast(context, 'Mengunggah $count file ke Google Drive…');
        await _addPickedFiles(await uploadChosenFiles(token));
      } on Exception catch (e) {
        if (mounted) {
          showAppToast(context, 'Gagal mengunggah. ${errorMessage(e)}');
        }
      }
    }());
  }

  Future<void> _pickFromDrive({bool closeTabWhenDone = false}) async {
    if (!Env.hasDrivePicker) {
      showAppToast(context, 'GOOGLE_API_KEY belum diatur di config');
      return;
    }
    try {
      final token = await _driveTokenOrSignIn();
      if (token == null || !mounted) return;
      final files = await pickDriveFiles(
        accessToken: token,
        apiKey: Env.googleApiKey,
        appId: Env.googleAppId,
      );
      if (files.isEmpty || !mounted) return;
      final added = await _addPickedFiles(files);
      if (closeTabWhenDone && added > 0 && mounted) {
        showAppToast(context, 'Selesai. Kembali ke aplikasi Keeppage');
        closeThisTab();
      }
    } on Exception catch (e) {
      if (mounted) {
        showAppToast(context, 'Gagal menambahkan. ${errorMessage(e)}');
      }
    }
  }

  /// Saves Drive files as books and shows them. Returns how many were added.
  Future<int> _addPickedFiles(List<PickedDriveFile> files) async {
    if (files.isEmpty) return 0;
    final added = await BooksRepository(
      Supabase.instance.client,
    ).addFromDrive(files);
    if (!mounted) return added;
    if (added == 0) {
      showAppToast(context, 'Pilih file PDF atau EPUB');
      return 0;
    }
    await _loadRemoteBooks();
    if (mounted) {
      showAppToast(context, '$added ebook ditambahkan');
      _navigate(AppRoute.perpustakaan);
    }
    return added;
  }

  Widget _page(bool wide) => switch (_c.route) {
    AppRoute.beranda ||
    AppRoute.perpustakaan ||
    AppRoute.statistik ||
    AppRoute.catatan when _c.loading => const Padding(
      padding: EdgeInsets.only(top: 120),
      child: Center(
        child: CircularProgressIndicator(key: Key('library-loading')),
      ),
    ),
    AppRoute.beranda ||
    AppRoute.perpustakaan ||
    AppRoute.statistik ||
    AppRoute.catatan when _loadError != null => LoadErrorView(
      error: _loadError!,
      onRetry: _retryBooks,
    ),
    AppRoute.beranda => HomePage(
      controller: _c,
      onOpenBook: _openBook,
      wide: wide,
      // Books are added from Rak.
      onImport: () => _navigate(AppRoute.perpustakaan),
    ),
    AppRoute.perpustakaan => LibraryPage(
      controller: _c,
      onOpenBook: _openBook,
      onImport: () => _openPicker(wide),
      onDelete: _auth.isSignedIn ? _deleteBooks : null,
    ),
    AppRoute.statistik when _limited => ProLockedCard(
      onUpgrade: () => unawaited(_subs.presentPaywall()),
    ),
    AppRoute.statistik => StatsPage(
      wide: wide,
      stats: _stats ?? ReadingStats.sample,
    ),
    AppRoute.catatan => NotesPage(
      controller: _c,
      wide: wide,
      onDelete: _auth.isSignedIn ? _deleteHighlight : null,
      onOpen: _auth.isSignedIn ? _openHighlight : null,
    ),
    AppRoute.drive => ProfilePage(
      wide: wide,
      initials: _profile.initials,
      name: _profile.name,
      email: _profile.email,
      highlights: _c.highlights,
      onSignIn: _auth.isConfigured && !_auth.isSignedIn ? _signIn : null,
      onSignOut: _auth.isSignedIn ? _signOut : null,
      onDeleteAccount: _auth.isSignedIn ? _deleteAccount : null,
      subscription: _subs,
    ),
  };

  /// Profile shown in the sidebar: the signed-in user, a sign-in hint, or the
  /// design's sample account when Supabase is not configured.
  ({String initials, String name, String email}) get _profile {
    final u = _auth.user;
    if (u != null) return (initials: u.initials, name: u.name, email: u.email);
    if (_auth.isConfigured) {
      return (
        initials: '?',
        name: 'Belum masuk',
        email: 'Masuk di menu Profil',
      );
    }
    return (
      initials: 'RA',
      name: 'Raka Aditya',
      email: 'raka.aditya@gmail.com',
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_c, _auth, _subs]),
      builder: (context, _) => PopScope(
        canPop: _c.selection == null,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _c.endSelection();
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= kWideBreakpoint;
            return wide ? _buildWeb() : _buildMobile();
          },
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ mobile
  Widget _buildMobile() {
    return Scaffold(
      key: const Key('layout-mobile'),
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (_c.selection != null)
              SelectionHeader(controller: _c)
            else
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                decoration: const BoxDecoration(
                  color: Color(0xE6FAFAFB),
                  border: Border(bottom: BorderSide(color: AppColors.line)),
                ),
                child: Row(
                  children: [
                    const _BrandMark(),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _c.route == AppRoute.beranda
                                ? 'Keeppage'
                                : _c.route.title,
                            key: const Key('header-title'),
                            style: AppFonts.sans(
                              size: 15,
                              weight: FontWeight.w600,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const _SyncedLabel(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                child: _page(false),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _c.selection != null
          ? SelectionDeleteBar(controller: _c, onDelete: _deleteBooks)
          : _BottomNav(current: _c.route, onTap: _navigate),
    );
  }

  // --------------------------------------------------------------------- web
  Widget _buildWeb() {
    return Scaffold(
      key: const Key('layout-web'),
      backgroundColor: AppColors.canvas,
      bottomNavigationBar: _c.selection == null
          ? null
          : SelectionDeleteBar(controller: _c, onDelete: _deleteBooks),
      body: Row(
        children: [
          _Sidebar(
            profile: _profile,
            current: _c.route,
            onNavigate: _navigate,
            onShelf: (f) {
              _navigate(AppRoute.beranda);
              _c.setShelfFilter(f);
            },
          ),
          Expanded(
            child: Column(
              children: [
                if (_c.selection != null)
                  SelectionHeader(controller: _c)
                else
                  Container(
                    height: 64,
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    decoration: const BoxDecoration(
                      color: Color(0xD9FAFAFB),
                      border: Border(bottom: BorderSide(color: AppColors.line)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _c.route.title,
                            key: const Key('header-title'),
                            style: AppFonts.sans(
                              size: 15,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.line),
                          ),
                          child: Row(
                            children: [
                              const _Dot(color: AppColors.emerald),
                              const SizedBox(width: 6),
                              Text(
                                'Cloud Sync',
                                style: AppFonts.sans(
                                  size: 11,
                                  weight: FontWeight.w500,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scroll,
                    padding: const EdgeInsets.all(40),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1152),
                        child: _page(true),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- parts
class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/icons/keeppage-app-icon.svg',
      width: 32,
      height: 32,
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 6,
    height: 6,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _SyncedLabel extends StatelessWidget {
  const _SyncedLabel();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const _Dot(color: AppColors.emerald),
        const SizedBox(width: 4),
        Text(
          'drive.file · synced',
          style: AppFonts.sans(
            size: 10,
            weight: FontWeight.w500,
            color: AppColors.emeraldDark,
          ),
        ),
      ],
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.current, required this.onTap});

  final AppRoute current;
  final void Function(AppRoute route) onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xF2FFFFFF),
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          child: Row(
            children: [
              for (final r in AppRoute.values)
                Expanded(
                  child: InkWell(
                    key: Key('nav-${r.name}'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => onTap(r),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            r.icon,
                            size: 22,
                            color: r == current
                                ? AppColors.ink
                                : AppColors.subtle,
                          ),
                          const SizedBox(height: 2),
                          Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              color: r == current
                                  ? AppColors.brand
                                  : Colors.transparent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            r.shortLabel,
                            style: AppFonts.sans(
                              size: 10,
                              weight: r == current
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: r == current
                                  ? AppColors.ink
                                  : AppColors.subtle,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.profile,
    required this.current,
    required this.onNavigate,
    required this.onShelf,
  });

  final ({String initials, String name, String email}) profile;
  final AppRoute current;
  final void Function(AppRoute route) onNavigate;
  final void Function(String filter) onShelf;

  @override
  Widget build(BuildContext context) {
    final groupLabel = AppFonts.sans(
      size: 10,
      weight: FontWeight.w600,
      color: AppColors.subtle,
      letterSpacing: 1,
    );

    Widget item({
      required Key key,
      required Widget leading,
      required String label,
      required bool active,
      required VoidCallback onTap,
    }) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Material(
          color: active ? const Color(0xFFF1F5F9) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            key: key,
            borderRadius: BorderRadius.circular(8),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                children: [
                  leading,
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.sans(
                        size: 13,
                        weight: active ? FontWeight.w600 : FontWeight.w500,
                        color: active ? AppColors.ink : AppColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      key: const Key('sidebar'),
      width: 248,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: Row(
              children: [
                const _BrandMark(),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Keeppage',
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.sans(size: 14, weight: FontWeight.w600),
                      ),
                      Text(
                        'v2 · Quiet Reader',
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.sans(
                          size: 11,
                          weight: FontWeight.w500,
                          color: AppColors.subtle,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 12, bottom: 8),
                  child: Text('NAVIGASI', style: groupLabel),
                ),
                for (final r in AppRoute.values)
                  item(
                    key: Key('nav-${r.name}'),
                    leading: Icon(
                      r.icon,
                      size: 18,
                      color: r == current ? AppColors.ink : AppColors.subtle,
                    ),
                    label: r == AppRoute.perpustakaan
                        ? 'Perpustakaan'
                        : r.title,
                    active: r == current,
                    onTap: () => onNavigate(r),
                  ),
                Padding(
                  padding: const EdgeInsets.only(left: 12, top: 28, bottom: 8),
                  child: Text('SMART SHELVES', style: groupLabel),
                ),
                for (final (label, color) in const [
                  ('Sedang Dibaca', AppColors.brand),
                  ('Sering Dibaca', AppColors.emerald),
                  ('Belum Disentuh', AppColors.amber),
                ])
                  item(
                    key: Key('sidebar-shelf-$label'),
                    leading: _Dot(color: color),
                    label: label,
                    active: false,
                    onTap: () => onShelf(label),
                  ),
                const Padding(
                  padding: EdgeInsets.only(left: 12, top: 28),
                  child: LegalLinks(),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.line)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Material(
                  color: const Color(0x99ECFDF5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: Color(0x99A7F3D0)),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => onNavigate(AppRoute.drive),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.verified_user_outlined,
                                size: 14,
                                color: Color(0xFF047857),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Scope: drive.file',
                                  overflow: TextOverflow.ellipsis,
                                  style: AppFonts.sans(
                                    size: 12,
                                    weight: FontWeight.w600,
                                    color: const Color(0xFF047857),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Hanya folder Keeppage/',
                            style: AppFonts.sans(
                              size: 11,
                              color: const Color(0xBF047857),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.ink,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        profile.initials,
                        style: AppFonts.sans(
                          size: 11,
                          weight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.name,
                            key: const Key('sidebar-profile-name'),
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.sans(
                              size: 12,
                              weight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            profile.email,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.sans(
                              size: 11,
                              color: AppColors.subtle,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
