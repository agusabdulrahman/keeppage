import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../data/library_controller.dart';
import '../data/models.dart';
import '../widgets/common.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.controller,
    required this.onOpenBook,
    required this.wide,
    required this.onImport,
  });

  final LibraryController controller;
  final void Function(Book book) onOpenBook;
  final bool wide;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final list = controller.filteredBooks;
    // Web shows up to two "continue reading" cards side by side; mobile one.
    final continueBooks = wide
        ? controller.inProgress.take(2).toList()
        : [if (controller.books.isNotEmpty) controller.heroBook];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: 'Ruang baca ',
            style: AppFonts.sans(
              size: wide ? 34 : 26,
              weight: FontWeight.w600,
              letterSpacing: -0.5,
            ),
            children: [
              TextSpan(
                text: 'tenang',
                style: AppFonts.display(
                  size: wide ? 40 : 31,
                  italic: true,
                  color: const Color(0xFF475569),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'File aman di Drive pribadimu, progres tersinkron.',
          style: AppFonts.sans(size: wide ? 14 : 12, color: AppColors.muted),
        ),
        SizedBox(height: wide ? 32 : 24),
        if (controller.books.isEmpty)
          EmptyShelf(onImport: onImport)
        else ...[
          if (continueBooks.isNotEmpty) ...[
            if (wide) ...[
              const SectionLabel('Lanjutkan Membaca'),
              const SizedBox(height: 14),
            ],
            _ContinueRow(
              books: continueBooks,
              onOpenBook: onOpenBook,
              wide: wide,
            ),
            SizedBox(height: wide ? 40 : 24),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SectionLabel('Smart Shelves'),
              Text(
                '${list.length} buku',
                style: AppFonts.sans(size: 11, color: AppColors.subtle),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final f in kShelfFilters)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterPill(
                      key: Key('shelf-$f'),
                      label: f,
                      selected: controller.shelfFilter == f,
                      onTap: () => controller.setShelfFilter(f),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          BookGrid(
            books: list,
            onTap: onOpenBook,
            captionBuilder: (b) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  b.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.sans(size: 12.5, weight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  b.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.sans(size: 10.5, color: AppColors.muted),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: ProgressTrack(
                        percent: b.progress,
                        color: b.progress == 100
                            ? AppColors.emerald
                            : AppColors.brand,
                        trackColor: const Color(0xCCE2E8F0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${b.progress}%',
                      style: AppFonts.sans(
                        size: 9.5,
                        weight: FontWeight.w500,
                        color: AppColors.subtle,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ContinueRow extends StatelessWidget {
  const _ContinueRow({
    required this.books,
    required this.onOpenBook,
    required this.wide,
  });

  final List<Book> books;
  final void Function(Book book) onOpenBook;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    if (!wide || books.length < 2) {
      return ContinueCard(
        book: books.first,
        onTap: () => onOpenBook(books.first),
      );
    }
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 700) {
          return Column(
            children: [
              for (final b in books)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: ContinueCard(book: b, onTap: () => onOpenBook(b)),
                ),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < books.length; i++) ...[
              if (i > 0) const SizedBox(width: 16),
              Expanded(
                child: ContinueCard(
                  book: books[i],
                  onTap: () => onOpenBook(books[i]),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class ContinueCard extends StatelessWidget {
  const ContinueCard({super.key, required this.book, required this.onTap});

  final Book book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pct = book.progress;
    return Material(
      key: Key('continue-${book.id}'),
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          decoration: cardDecoration(),
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 84, child: BookCover.of(book, titleSize: 13)),
              const SizedBox(width: 16),
              Expanded(
                child: SizedBox(
                  height: 126,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              book.category,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.sans(
                                size: 10,
                                weight: FontWeight.w600,
                                color: AppColors.brand,
                              ),
                            ),
                          ),
                          Text(
                            book.lastRead,
                            style: AppFonts.sans(
                              size: 10,
                              color: AppColors.subtle,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        book.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.sans(size: 16, weight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        book.author,
                        style: AppFonts.sans(size: 11, color: AppColors.muted),
                      ),
                      const Spacer(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              '$pct% selesai',
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.sans(
                                size: 10.5,
                                weight: FontWeight.w600,
                                color: const Color(0xFF1E293B),
                              ),
                            ),
                          ),
                          Flexible(
                            child: Text(
                              '${book.timeLeft} tersisa',
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.sans(
                                size: 10.5,
                                color: AppColors.subtle,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ProgressTrack(percent: pct, height: 6),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    'Lanjut Baca',
                                    overflow: TextOverflow.ellipsis,
                                    style: AppFonts.sans(
                                      size: 11.5,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.arrow_forward, size: 14),
                              ],
                            ),
                          ),
                          Text(
                            '${book.currentPage}/${book.totalPages}',
                            style: AppFonts.mono(
                              size: 10,
                              color: AppColors.subtle,
                            ),
                          ),
                        ],
                      ),
                    ],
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
