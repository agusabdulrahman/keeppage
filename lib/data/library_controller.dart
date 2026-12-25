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
      ..currentPage = (book.currentPage + 1).clamp(1, book.totalPages)
      ..lastRead = 'Baru saja';
    notifyListeners();
  }

  void prevPage(Book book) {
    if (book.currentPage <= 1) return;
    book.currentPage = (book.currentPage - 1).clamp(1, book.totalPages);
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
        timeLeft: '3 mnt',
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

const String _demoAuthor = 'Agus Abdul Rahman';

List<Book> _sampleBooks() => [
  Book(
    id: 'bk-1',
    title: 'Jeda Sebelum Bereaksi',
    author: _demoAuthor,
    format: 'EPUB',
    category: 'Pengembangan Diri',
    totalPages: 5,
    currentPage: 3,
    lastRead: '10 mnt lalu',
    timeLeft: '4 mnt',
    tags: const ['Sedang Dibaca', 'Sering Dibaca'],
    coverColors: _g(0xFF9A4E2A, 0xFF7A3519, 0xFF26140D),
    accentLabel: 'KETENANGAN',
    driveFileId: 'demo_jeda_sebelum_bereaksi.epub',
    pages: const [
      BookPage('Bab 4 — Yang Bisa Diubah', [
        'Sebagian hal bisa kita ubah hari ini, sebagian lagi tidak. Memisahkan '
            'keduanya adalah langkah pertama agar pikiran tidak lelah percuma.',
        'Cemas sering membesar karena kita mengulang-ulang kejadian yang belum '
            'tentu datang.',
        'Tarik napas, tulis satu tindakan yang bisa dilakukan sekarang, lalu '
            'kerjakan itu saja.',
      ]),
      BookPage('Bab 5 — Menerima Lalu Bergerak', [
        'Menerima keadaan bukan berarti menyerah. Itu cara melihat titik awal '
            'dengan jujur sebelum melangkah.',
      ]),
    ],
  ),
  Book(
    id: 'bk-2',
    title: 'Catatan Arsitektur Aplikasi',
    author: _demoAuthor,
    format: 'PDF',
    category: 'Teknologi',
    totalPages: 5,
    currentPage: 2,
    lastRead: 'Kemarin',
    timeLeft: '3 mnt',
    tags: const ['Sedang Dibaca', 'Sering Dibaca'],
    coverColors: _g(0xFF0F4C81, 0xFF0B3154, 0xFF081626),
    accentLabel: 'ENGINEERING',
    driveFileId: 'demo_catatan_arsitektur.pdf',
    pages: const [
      BookPage('Bab 2 — Data di Banyak Tempat', [
        'Menyimpan salinan data di beberapa mesin membuat aplikasi tetap hidup '
            'saat satu mesin mati, tetapi semua salinan harus dijaga selaras.',
      ]),
    ],
  ),
  Book(
    id: 'bk-3',
    title: 'Desain yang Tidak Terasa',
    author: _demoAuthor,
    format: 'EPUB',
    category: 'Desain',
    totalPages: 5,
    currentPage: 5,
    lastRead: '3 hari lalu',
    timeLeft: 'Selesai',
    tags: const ['Sering Dibaca'],
    coverColors: _g(0xFFA62639, 0xFF7A1827, 0xFF1D0B10),
    accentLabel: 'UX DESIGN',
    driveFileId: 'demo_desain_tidak_terasa.epub',
    pages: const [
      BookPage('Bab 1 — Benda Sehari-hari', [
        'Pintu yang baik tidak butuh tulisan dorong atau tarik. Bentuknya sudah '
            'memberi tahu tangan apa yang harus dilakukan.',
      ]),
    ],
  ),
  Book(
    id: 'bk-4',
    title: 'Satu Langkah Setiap Hari',
    author: _demoAuthor,
    format: 'EPUB',
    category: 'Kebiasaan',
    totalPages: 5,
    currentPage: 2,
    lastRead: '5 hari lalu',
    timeLeft: '5 mnt',
    tags: const ['Sedang Dibaca', 'Baru Ditambahkan'],
    coverColors: _g(0xFF16655A, 0xFF0E443C, 0xFF0A1F1C),
    accentLabel: 'KEBIASAAN',
    driveFileId: 'demo_satu_langkah.epub',
    pages: const [
      BookPage('Bab 1 — Mulai dari yang Kecil', [
        'Membaca dua halaman setiap malam terlihat sepele, tetapi dalam '
            'setahun jumlahnya lebih dari tujuh ratus halaman.',
      ]),
    ],
  ),
  Book(
    id: 'bk-5',
    title: 'Antarmuka yang Rapi',
    author: _demoAuthor,
    format: 'PDF',
    category: 'Desain',
    totalPages: 5,
    currentPage: 0,
    lastRead: 'Belum pernah',
    timeLeft: '5 mnt',
    tags: const ['Baru Ditambahkan', 'Belum Disentuh'],
    coverColors: _g(0xFF3730A3, 0xFF272275, 0xFF100E2B),
    accentLabel: 'UI CRAFT',
    driveFileId: 'demo_antarmuka_rapi.pdf',
    pages: const [
      BookPage('Mulai dari Isi', [
        'Susun dulu hal yang paling ingin dibaca orang. Ukuran, ketebalan, dan '
            'jarak mengikuti urutan penting itu.',
      ]),
    ],
  ),
  Book(
    id: 'bk-6',
    title: 'Ruang Fokus',
    author: _demoAuthor,
    format: 'EPUB',
    category: 'Produktivitas',
    totalPages: 5,
    currentPage: 0,
    lastRead: 'Belum pernah',
    timeLeft: '5 mnt',
    tags: const ['Belum Disentuh'],
    coverColors: _g(0xFF334155, 0xFF1E293B, 0xFF0B0F19),
    accentLabel: 'FOCUS',
    driveFileId: 'demo_ruang_fokus.epub',
    pages: const [
      BookPage('Aturan 1 — Satu Hal Dulu', [
        'Pilih satu pekerjaan, matikan notifikasi, dan beri waktu yang cukup '
            'sebelum pindah ke hal lain.',
      ]),
    ],
  ),
];

List<DriveFile> _sampleDrive() => [
  DriveFile(
    id: 'bk-new-1',
    title: 'Mendengar Pengguna',
    author: _demoAuthor,
    format: 'PDF',
    size: '14.2 MB',
    category: 'Desain',
    totalPages: 5,
    coverColors: _g(0xFF0E7490, 0xFF155E75, 0xFF082F49),
    accentLabel: 'PRODUK',
    driveFileId: 'demo_mendengar_pengguna.pdf',
  ),
  DriveFile(
    id: 'bk-new-2',
    title: 'Surat dari Pesisir',
    author: _demoAuthor,
    format: 'EPUB',
    size: '4.8 MB',
    category: 'Fiksi',
    totalPages: 5,
    coverColors: _g(0xFF1E3A8A, 0xFF172554, 0xFF090D16),
    accentLabel: 'NOVEL',
    driveFileId: 'demo_surat_dari_pesisir.epub',
  ),
  DriveFile(
    id: 'bk-new-3',
    title: 'Kode yang Mudah Dirawat',
    author: _demoAuthor,
    format: 'PDF',
    size: '19.5 MB',
    category: 'Teknologi',
    totalPages: 5,
    coverColors: _g(0xFFB45309, 0xFF78350F, 0xFF1C1917),
    accentLabel: 'PANDUAN',
    driveFileId: 'demo_kode_mudah_dirawat.pdf',
  ),
];

const List<Highlight> _sampleHighlights = [
  Highlight(
    bookTitle: 'Jeda Sebelum Bereaksi',
    author: _demoAuthor,
    page: 3,
    accent: AppColors.amber,
    quote:
        'Cemas sering membesar karena kita mengulang-ulang kejadian yang belum '
        'tentu datang.',
    note: 'Pengingat saat overthinking deadline.',
    date: '2 jam lalu',
  ),
  Highlight(
    bookTitle: 'Catatan Arsitektur Aplikasi',
    author: _demoAuthor,
    page: 2,
    accent: AppColors.brand,
    quote:
        'Menyimpan salinan data di beberapa mesin membuat aplikasi tetap hidup '
        'saat satu mesin mati.',
    note: 'Bagus untuk arsitektur Keeppage.',
    date: 'Kemarin',
  ),
  Highlight(
    bookTitle: 'Desain yang Tidak Terasa',
    author: _demoAuthor,
    page: 4,
    accent: AppColors.emerald,
    quote: 'Bentuknya sudah memberi tahu tangan apa yang harus dilakukan.',
    note: 'Prinsip mode baca tenang.',
    date: '3 hari lalu',
  ),
];
