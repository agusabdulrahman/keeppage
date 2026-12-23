import 'package:flutter/material.dart';

class BookPage {
  const BookPage(this.chapter, this.paragraphs);

  final String chapter;
  final List<String> paragraphs;
}

class Book {
  Book({
    required this.id,
    required this.title,
    required this.author,
    required this.format,
    required this.category,
    required this.totalPages,
    required this.currentPage,
    required this.lastRead,
    required this.timeLeft,
    required this.tags,
    required this.coverColors,
    required this.accentLabel,
    required this.driveFileId,
    required this.pages,
    this.isRemote = false,
    this.lastEpubCfi,
    this.progressPercent,
    this.coverPath,
    this.coverImageUrl,
    this.openCount = 0,
  });

  final String id;
  final String title;
  final String author;
  final String format;
  final String category;
  int totalPages; // updated once a Drive PDF is opened
  int currentPage;
  String lastRead;
  final String timeLeft;
  final List<String> tags;
  final List<Color> coverColors;
  final String accentLabel;
  final String driveFileId;
  final List<BookPage> pages;

  /// True for books stored in Supabase (file in Google Drive); false for
  /// the built-in sample books.
  final bool isRemote;

  /// EPUB position as "chapterIndex:scrollFraction", e.g. "3:0.42".
  String? lastEpubCfi;

  /// Exact progress (0–100) when pages alone are too coarse (EPUB chapters).
  double? progressPercent;

  /// Storage path of the real cover (`books.cover_url`), null until made.
  final String? coverPath;

  /// Short-lived signed URL for [coverPath], shown by BookCover.
  final String? coverImageUrl;

  /// True while the cover is being made from the Drive file.
  bool coverLoading = false;

  /// Times opened (`books.open_count`), for the "Sering Dibaca" shelf.
  int openCount;

  int get progress {
    final exact = progressPercent;
    if (exact != null) return exact.round().clamp(0, 100);
    if (totalPages == 0) return 0;
    return (currentPage / totalPages * 100).round().clamp(0, 100);
  }

  BookPage get currentSample => pages[currentPage % pages.length];
}

class DriveFile {
  DriveFile({
    required this.id,
    required this.title,
    required this.author,
    required this.format,
    required this.size,
    required this.category,
    required this.totalPages,
    required this.coverColors,
    required this.accentLabel,
    required this.driveFileId,
  });

  final String id;
  final String title;
  final String author;
  final String format;
  final String size;
  final String category;
  final int totalPages;
  final List<Color> coverColors;
  final String accentLabel;
  final String driveFileId;
  bool added = false;
}

class Highlight {
  const Highlight({
    required this.bookTitle,
    required this.author,
    required this.page,
    required this.accent,
    required this.quote,
    required this.note,
    required this.date,
    this.id,
    this.location,
    this.bookId,
    this.epubCfi,
  });

  /// The book and position it was saved at, to colour it in the reader.
  final String? bookId;
  final String? epubCfi;

  /// Row id in `public.highlights`; null for the sample highlights.
  final String? id;

  /// Where in the book, e.g. "Bab 3" (EPUB). Null means "Hal [page]".
  final String? location;

  String get locationLabel => location ?? 'Hal $page';

  final String bookTitle;
  final String author;
  final int page;
  final Color accent;
  final String quote;
  final String note;
  final String date;
}
