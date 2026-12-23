import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../data/models.dart';

/// Gradient book cover (2:3) with spine shadow, as in the design template.
class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.title,
    required this.author,
    required this.format,
    required this.accentLabel,
    required this.colors,
    this.titleSize = 17,
    this.imageUrl,
    this.cacheKey,
    this.loading = false,
  });

  factory BookCover.of(Book b, {double titleSize = 17}) => BookCover(
    title: b.title,
    author: b.author,
    format: b.format,
    accentLabel: b.accentLabel,
    colors: b.coverColors,
    titleSize: titleSize,
    imageUrl: b.coverImageUrl,
    cacheKey: b.coverPath,
    loading: b.coverLoading,
  );

  final String title;
  final String author;
  final String format;
  final String accentLabel;
  final List<Color> colors;
  final double titleSize;

  /// Real cover picture (signed Storage URL). While it loads only the plain
  /// gradient shows; the title is drawn when there is no picture or it fails.
  final String? imageUrl;

  /// Stable name of the picture: the signed URL changes on every load.
  final String? cacheKey;

  /// The picture is still being made: a spinner instead of the title.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final meta = AppFonts.sans(
      size: 8,
      weight: FontWeight.w600,
      color: Colors.white.withValues(alpha: 0.75),
      letterSpacing: 0.8,
    );
    return AspectRatio(
      aspectRatio: 2 / 3,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x380F172A),
              blurRadius: 24,
              spreadRadius: -6,
              offset: Offset(0, 10),
            ),
            BoxShadow(
              color: Color(0x140F172A),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 6,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.25),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              if (imageUrl case final url?)
                Positioned.fill(
                  child: CachedNetworkImage(
                    imageUrl: url,
                    cacheKey: cacheKey,
                    fit: BoxFit.cover,
                    fadeInDuration: const Duration(milliseconds: 200),
                    errorWidget: (_, _, _) => _label(meta),
                  ),
                )
              else if (loading)
                const Positioned.fill(
                  child: Center(
                    child: SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(
                        key: Key('cover-loading'),
                        strokeWidth: 2,
                        color: Colors.white,
                        semanticsLabel: 'Memuat cover',
                      ),
                    ),
                  ),
                )
              else
                _label(meta),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(TextStyle meta) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  accentLabel,
                  style: meta,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(format, style: meta),
            ],
          ),
          const Spacer(),
          Text(
            title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.sans(
              size: titleSize * 0.72,
              weight: FontWeight.w600,
              color: Colors.white,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            author,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.sans(
              size: 9.5,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          const Spacer(),
          Text(
            'Keeppage',
            style: AppFonts.sans(
              size: 8.5,
              weight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.45),
            ),
          ),
        ],
      ),
    );
  }
}

class ProgressTrack extends StatelessWidget {
  const ProgressTrack({
    super.key,
    required this.percent,
    this.height = 4,
    this.color = AppColors.brand,
    this.trackColor = AppColors.track,
  });

  final int percent;
  final double height;
  final Color color;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: trackColor)),
            FractionallySizedBox(
              widthFactor: percent / 100,
              heightFactor: 1,
              child: ColoredBox(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rounded pill used for shelf filters.
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.ink : Colors.white,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? AppColors.ink : AppColors.line),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(
            label,
            style: AppFonts.sans(
              size: 11.5,
              weight: FontWeight.w500,
              color: selected ? Colors.white : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: AppFonts.sans(
        size: 11.5,
        weight: FontWeight.w600,
        letterSpacing: 0.9,
      ),
    );
  }
}

/// Small dark pill button (e.g. "Import").
class DarkPillButton extends StatelessWidget {
  const DarkPillButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.dark = true,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final fg = dark ? Colors.white : AppColors.ink;
    return Material(
      color: dark ? AppColors.ink : Colors.white,
      shape: StadiumBorder(
        side: BorderSide(color: dark ? AppColors.ink : AppColors.line),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: fg),
              const SizedBox(width: 5),
              Text(
                label,
                style: AppFonts.sans(
                  size: 11,
                  weight: FontWeight.w500,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Number of book-grid columns for the available width: 2 on phones,
/// up to 5 on wide web screens (mirrors the template's breakpoints).
int bookGridColumns(double width) {
  if (width >= 1000) return 5;
  if (width >= 760) return 4;
  if (width >= 520) return 3;
  return 2;
}

/// Responsive grid of books with a fixed height per tile (cover + caption).
class BookGrid extends StatelessWidget {
  const BookGrid({
    super.key,
    required this.books,
    required this.captionBuilder,
    required this.onTap,
    this.captionHeight = 70,
    this.coverOverlay,
  });

  final List<Book> books;
  final Widget Function(Book book) captionBuilder;
  final void Function(Book book) onTap;
  final double captionHeight;

  /// Drawn over each cover (the selection marks on Rak).
  final Widget Function(Book book)? coverOverlay;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = bookGridColumns(constraints.maxWidth);
        final gap = cols <= 2 ? 16.0 : 22.0;
        final itemW = (constraints.maxWidth - gap * (cols - 1)) / cols;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: books.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: gap,
            mainAxisSpacing: gap,
            mainAxisExtent: itemW * 1.5 + captionHeight,
          ),
          itemBuilder: (context, i) {
            final b = books[i];
            return GestureDetector(
              key: Key('book-${b.id}'),
              behavior: HitTestBehavior.opaque,
              onTap: () => onTap(b),
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (coverOverlay case final overlay?)
                      Stack(
                        children: [
                          BookCover.of(b),
                          Positioned.fill(child: overlay(b)),
                        ],
                      )
                    else
                      BookCover.of(b),
                    const SizedBox(height: 10),
                    captionBuilder(b),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Shown instead of the books when the library has none.
class EmptyShelf extends StatelessWidget {
  const EmptyShelf({super.key, required this.onImport});

  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('shelf-empty'),
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: cardDecoration(),
      child: Column(
        children: [
          const Icon(
            Icons.auto_stories_outlined,
            size: 28,
            color: AppColors.subtle,
          ),
          const SizedBox(height: 12),
          Text(
            'Rak masih kosong',
            style: AppFonts.sans(size: 14, weight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            'Tambahkan ebook PDF atau EPUB pertamamu.',
            textAlign: TextAlign.center,
            style: AppFonts.sans(size: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 16),
          DarkPillButton(
            key: const Key('shelf-empty-add'),
            label: 'Tambah buku',
            icon: Icons.add,
            onTap: onImport,
          ),
        ],
      ),
    );
  }
}
