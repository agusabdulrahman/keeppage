import 'package:flutter/material.dart';

import '../app/theme.dart';
import 'models.dart';

enum AppRoute { beranda, perpustakaan, statistik, catatan, drive }

extension AppRouteInfo on AppRoute {
  String get title => switch (this) {
    AppRoute.beranda => 'Beranda',
    AppRoute.perpustakaan => 'Perpustakaan',
    AppRoute.statistik => 'Statistik Baca',
    AppRoute.catatan => 'Catatan',
    AppRoute.drive => 'Profil',
  };

  String get shortLabel => switch (this) {
    AppRoute.beranda => 'Beranda',
    AppRoute.perpustakaan => 'Rak',
    AppRoute.statistik => 'Statistik',
    AppRoute.catatan => 'Catatan',
    AppRoute.drive => 'Profil',
  };

  IconData get icon => switch (this) {
    AppRoute.beranda => Icons.home_outlined,
    AppRoute.perpustakaan => Icons.auto_stories_outlined,
    AppRoute.statistik => Icons.bar_chart_rounded,
    AppRoute.catatan => Icons.edit_note_rounded,
    AppRoute.drive => Icons.person_outline_rounded,
  };
}

enum ReaderTheme { light, sepia, dark }

const List<String> kShelfFilters = [
  'Semua',
  'Sedang Dibaca',
  'Sering Dibaca',
  'Belum Disentuh',
];

/// App state shared by the mobile and web layouts (sample data for now).
class LibraryController extends ChangeNotifier {
  LibraryController() : books = _sampleBooks(), driveFiles = _sampleDrive();

  final List<Book> books;
  final List<DriveFile> driveFiles;

  /// Sample highlights until the signed-in user's are loaded.
  List<Highlight> highlights = _sampleHighlights;

  /// True while the signed-in user's books are first being fetched, so the
  /// sample books are not shown in their place.
  bool loading = false;

  void setLoading(bool value) {
    if (loading == value) return;
    loading = value;
    notifyListeners();
  }

  AppRoute route = AppRoute.beranda;
  String shelfFilter = 'Semua';
  double readerFontSize = 16.5;
  ReaderTheme readerTheme = ReaderTheme.light;

  Book get heroBook => books.firstWhere(
    (b) => b.progress > 0 && b.progress < 100,
    orElse: () => books.first,
  );

  List<Book> get inProgress =>
      books.where((b) => b.progress > 0 && b.progress < 100).toList();

  List<Book> get filteredBooks => shelfFilter == 'Semua'
      ? books
      : books.where((b) => b.tags.contains(shelfFilter)).toList();

  Book? bookById(String id) {
    for (final b in books) {
      if (b.id == id) return b;
    }
    return null;
  }

  /// The signed-in user's highlights (may be empty).
  void replaceHighlights(List<Highlight> fresh) {
    highlights = List.unmodifiable(fresh);
    notifyListeners();
  }

  /// Replaces the sample books with the user's books (may be empty).
  void replaceBooks(List<Book> fresh) {
    books
      ..clear()
      ..addAll(fresh);
    _markPendingCovers();
    notifyListeners();
  }

  Set<String> _pendingCovers = const {};

  /// Books whose cover is being made: they show a loading indicator.
  void setPendingCovers(Set<String> ids) {
    _pendingCovers = ids;
    _markPendingCovers();
    notifyListeners();
  }

  void _markPendingCovers() {
    for (final b in books) {
      b.coverLoading = _pendingCovers.contains(b.id);
    }
  }

  /// Takes books off the shelf; the returned function puts them back.
  VoidCallback removeBooks(Set<String> ids) {
    final removed = [
      for (var i = 0; i < books.length; i++)
        if (ids.contains(books[i].id)) (i, books[i]),
    ];
    books.removeWhere((b) => ids.contains(b.id));
    notifyListeners();
    return () {
      for (final (i, book) in removed) {
        if (bookById(book.id) == null) {
          books.insert(i.clamp(0, books.length), book);
        }
      }
      notifyListeners();
    };
  }

  /// Book ids picked on Rak; null when not in "Pilih beberapa" mode.
  Set<String>? selection;

  void select(Set<String> ids) {
    selection = ids;
    notifyListeners();
  }

  void toggleSelected(String id) {
    final current = selection ?? const {};
    select(
      current.contains(id) ? current.difference({id}) : current.union({id}),
    );
  }

  void endSelection() {
    selection = null;
    notifyListeners();
  }

  void navigate(AppRoute next) {
    route = next;
    selection = null;
    notifyListeners();
  }

  void setShelfFilter(String filter) {
    shelfFilter = filter;
    notifyListeners();
  }

  void openBook(Book book) {
    if (book.currentPage == 0) book.currentPage = 1;
    notifyListeners();
  }

  void nextPage(Book book) {
    if (book.currentPage >= book.totalPages) return;
    book
      ..currentPage = (book.currentPage + 5).clamp(1, book.totalPages)
      ..lastRead = 'Baru saja';
    notifyListeners();
  }

  void prevPage(Book book) {
    if (book.currentPage <= 1) return;
    book.currentPage = (book.currentPage - 5).clamp(1, book.totalPages);
    notifyListeners();
  }

  void changeFontSize(double delta) {
    readerFontSize = (readerFontSize + delta).clamp(14, 23);
    notifyListeners();
  }

  void cycleReaderTheme() {
    readerTheme =
        ReaderTheme.values[(readerTheme.index + 1) % ReaderTheme.values.length];
    notifyListeners();
  }

  /// Returns the added book title, or null if nothing was added.
  String? addFromDrive(String fileId) {
    final f = driveFiles.where((x) => x.id == fileId).firstOrNull;
    if (f == null || f.added) return null;
    f.added = true;
    books.insert(
      0,
      Book(
        id: f.id,
        title: f.title,
        author: f.author,
        format: f.format,
        category: f.category,
        totalPages: f.totalPages,
        currentPage: 0,
        lastRead: 'Baru saja',
        timeLeft: '3j 30m',
        tags: const ['Baru Ditambahkan', 'Belum Disentuh'],
        coverColors: f.coverColors,
        accentLabel: f.accentLabel,
        driveFileId: f.driveFileId,
        pages: [
          BookPage('Bab 1 — Pengantar', [
            'Selamat membaca "${f.title}" oleh ${f.author}.',
            'File dimuat langsung dari Google Drive Anda, sementara posisi '
                'baca disinkronkan otomatis.',
          ]),
        ],
      ),
    );
    notifyListeners();
    return f.title;
  }
}

List<Color> _g(int a, int b, int c) => [Color(a), Color(b), Color(c)];

List<Book> _sampleBooks() => [
  Book(
    id: 'bk-1',
    title: 'Filosofi Teras',
    author: 'Henry Manampiring',
    format: 'EPUB',
    category: 'Pengembangan Diri',
    totalPages: 346,
    currentPage: 225,
    lastRead: '10 mnt lalu',
    timeLeft: '1j 40m',
    tags: const ['Sedang Dibaca', 'Sering Dibaca'],
    coverColors: _g(0xFF9A4E2A, 0xFF7A3519, 0xFF26140D),
    accentLabel: 'STOISISME',
    driveFileId: '1aB2cD_FilosofiTeras.epub',
    pages: const [
      BookPage('Bab 4 — Dikotomi Kendali', [
        'Prinsip paling fundamental dalam Stoisisme adalah membedakan antara '
            'hal-hal yang berada di dalam kendali kita dan hal-hal yang berada '
            'di luar kendali kita.',
        'Sering kali kecemasan muncul bukan karena kejadian buruk itu sendiri, '
            'melainkan karena kita terlalu sibuk mengkhawatirkan opini orang '
            'lain atau masa lalu.',
        'Dengan memfokuskan energi hanya pada pikiran, niat, dan tindakan '
            'sendiri, kita menciptakan ketenangan batin yang utuh.',
      ]),
      BookPage('Bab 5 — Amor Fati', [
        'Amor Fati berarti mencintai takdir. Menerima realitas dengan lapang '
            'dada lalu memanfaatkannya sebagai bahan bakar untuk tumbuh.',
      ]),
    ],
  ),
  Book(
    id: 'bk-2',
    title: 'Designing Data-Intensive Apps',
    author: 'Martin Kleppmann',
    format: 'PDF',
    category: 'Teknologi',
    totalPages: 611,
    currentPage: 196,
    lastRead: 'Kemarin',
    timeLeft: '6j 15m',
    tags: const ['Sedang Dibaca', 'Sering Dibaca'],
    coverColors: _g(0xFF0F4C81, 0xFF0B3154, 0xFF081626),
    accentLabel: 'ENGINEERING',
    driveFileId: '1xY9zW_DDIA_Kleppmann.pdf',
    pages: const [
      BookPage('Chapter 5 — Replication', [
        'Replikasi berarti menyimpan salinan data yang sama di beberapa mesin '
            'berbeda yang terhubung melalui jaringan.',
      ]),
    ],
  ),
  Book(
    id: 'bk-3',
    title: 'The Design of Everyday Things',
    author: 'Don Norman',
    format: 'EPUB',
    category: 'Desain',
    totalPages: 368,
    currentPage: 368,
    lastRead: '3 hari lalu',
    timeLeft: 'Selesai',
    tags: const ['Sering Dibaca'],
    coverColors: _g(0xFFA62639, 0xFF7A1827, 0xFF1D0B10),
    accentLabel: 'UX DESIGN',
    driveFileId: '1mN4pQ_DesignEveryday.epub',
    pages: const [
      BookPage('Chapter 1 — Everyday Things', [
        'Desain yang baik jauh lebih sulit diperhatikan daripada desain yang '
            'buruk karena menyatu alami dengan kebutuhan kita.',
      ]),
    ],
  ),
  Book(
    id: 'bk-4',
    title: 'Atomic Habits',
    author: 'James Clear',
    format: 'EPUB',
    category: 'Kebiasaan',
    totalPages: 320,
    currentPage: 90,
    lastRead: '5 hari lalu',
    timeLeft: '3j 20m',
    tags: const ['Sedang Dibaca', 'Baru Ditambahkan'],
    coverColors: _g(0xFF16655A, 0xFF0E443C, 0xFF0A1F1C),
    accentLabel: 'HABITS',
    driveFileId: '1kL7jH_AtomicHabits.epub',
    pages: const [
      BookPage('Bab 1 — Kebiasaan Kecil', [
        'Jika Anda bisa menjadi 1 persen lebih baik setiap hari selama satu '
            'tahun, Anda akan berakhir 37 kali lebih baik saat tahun berakhir.',
      ]),
    ],
  ),
  Book(
    id: 'bk-5',
    title: 'Refactoring UI',
    author: 'Wathan & Schoger',
    format: 'PDF',
    category: 'Desain',
    totalPages: 252,
    currentPage: 0,
    lastRead: 'Belum pernah',
    timeLeft: '4j 10m',
    tags: const ['Baru Ditambahkan', 'Belum Disentuh'],
    coverColors: _g(0xFF3730A3, 0xFF272275, 0xFF100E2B),
    accentLabel: 'UI CRAFT',
    driveFileId: '1pO3iU_RefactoringUI.pdf',
    pages: const [
      BookPage('Starting from Scratch', [
        'Mulailah dari fitur, bukan tata letak. Gunakan hierarki visual lewat '
            'ukuran font, ketebalan, dan kontras.',
      ]),
    ],
  ),
  Book(
    id: 'bk-6',
    title: 'Deep Work',
    author: 'Cal Newport',
    format: 'EPUB',
    category: 'Produktivitas',
    totalPages: 296,
    currentPage: 0,
    lastRead: 'Belum pernah',
    timeLeft: '4j 50m',
    tags: const ['Belum Disentuh'],
    coverColors: _g(0xFF334155, 0xFF1E293B, 0xFF0B0F19),
    accentLabel: 'FOCUS',
    driveFileId: '1qW2eR_DeepWork.epub',
    pages: const [
      BookPage('Rule #1 — Work Deeply', [
        'Kemampuan melakukan kerja mendalam semakin langka di saat yang sama '
            'ia menjadi semakin bernilai.',
      ]),
    ],
  ),
];

List<DriveFile> _sampleDrive() => [
  DriveFile(
    id: 'bk-new-1',
    title: 'Lean UX',
    author: 'Jeff Gothelf',
    format: 'PDF',
    size: '14.2 MB',
    category: 'Desain',
    totalPages: 216,
    coverColors: _g(0xFF0E7490, 0xFF155E75, 0xFF082F49),
    accentLabel: 'PRODUCT',
    driveFileId: '1zX8cV_LeanUX_3rd.pdf',
  ),
  DriveFile(
    id: 'bk-new-2',
    title: 'Laut Bercerita',
    author: 'Leila S. Chudori',
    format: 'EPUB',
    size: '4.8 MB',
    category: 'Fiksi',
    totalPages: 379,
    coverColors: _g(0xFF1E3A8A, 0xFF172554, 0xFF090D16),
    accentLabel: 'NOVEL',
    driveFileId: '1bN5mK_LautBercerita.epub',
  ),
  DriveFile(
    id: 'bk-new-3',
    title: 'The Pragmatic Programmer',
    author: 'Thomas & Hunt',
    format: 'PDF',
    size: '19.5 MB',
    category: 'Teknologi',
    totalPages: 352,
    coverColors: _g(0xFFB45309, 0xFF78350F, 0xFF1C1917),
    accentLabel: 'CLASSIC',
    driveFileId: '1vB4nM_PragmaticProg.pdf',
  ),
];

const List<Highlight> _sampleHighlights = [
  Highlight(
    bookTitle: 'Filosofi Teras',
    author: 'Henry Manampiring',
    page: 112,
    accent: AppColors.amber,
    quote:
        'Sering kali kita lebih banyak menderita di dalam imajinasi sendiri '
        'daripada di dalam kenyataan.',
    note: 'Pengingat saat overthinking deadline.',
    date: '2 jam lalu',
  ),
  Highlight(
    bookTitle: 'Designing Data-Intensive Apps',
    author: 'Martin Kleppmann',
    page: 184,
    accent: AppColors.brand,
    quote:
        'Reliabilitas berarti sistem tetap bekerja dengan benar meskipun '
        'terjadi kesalahan (faults).',
    note: 'Bagus untuk arsitektur Keeppage.',
    date: 'Kemarin',
  ),
  Highlight(
    bookTitle: 'The Design of Everyday Things',
    author: 'Don Norman',
    page: 47,
    accent: AppColors.emerald,
    quote:
        'Desain yang baik jauh lebih sulit diperhatikan daripada desain yang '
        'buruk karena terasa alami.',
    note: 'Prinsip mode baca tenang.',
    date: '3 hari lalu',
  ),
];
