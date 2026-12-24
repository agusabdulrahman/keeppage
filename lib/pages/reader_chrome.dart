import 'dart:async';

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../data/drive_files.dart';
import '../data/error_message.dart';
import '../data/library_controller.dart';
import '../data/models.dart';
import '../widgets/common.dart';
import 'reader_page.dart';

/// Shared chrome for the Drive readers (PDF and EPUB), matching the design's
/// reader: title bar with theme dot, progress footer with prev/next.
class ReaderTopBar extends StatelessWidget {
  const ReaderTopBar({
    super.key,
    required this.book,
    required this.colors,
    required this.controller,
    this.author,
  });

  final Book book;
  final ReaderColors colors;
  final LibraryController controller;

  /// Overrides [Book.author] (e.g. the author read from the EPUB file).
  final String? author;

  @override
  Widget build(BuildContext context) {
    final c = colors;
    final by = author ?? book.author;
    return Container(
      decoration: BoxDecoration(
        color: c.bar,
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      padding: const EdgeInsets.fromLTRB(8, 10, 16, 10),
      child: Row(
        children: [
          TextButton.icon(
            key: const Key('reader-close'),
            style: TextButton.styleFrom(foregroundColor: c.fg),
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.chevron_left, size: 18),
            label: Text(
              'Tutup',
              style: AppFonts.sans(
                size: 12,
                weight: FontWeight.w500,
                color: c.fg,
              ),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  book.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.sans(
                    size: 15,
                    weight: FontWeight.w600,
                    color: c.fg,
                  ),
                ),
                Text(
                  [
                    if (by.isNotEmpty) by,
                    book.format,
                    'Google Drive',
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.sans(
                    size: 10,
                    color: c.fg.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            key: const Key('reader-theme'),
            customBorder: const CircleBorder(),
            onTap: controller.cycleReaderTheme,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: c.dot,
                shape: BoxShape.circle,
                border: Border.all(color: c.fg.withValues(alpha: 0.25)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown after opening a highlight: back to where the user was reading.
class ReaderReturnButton extends StatelessWidget {
  const ReaderReturnButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 8,
      left: 0,
      right: 0,
      child: Center(
        child: FilledButton.icon(
          key: const Key('reader-return'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.brand),
          onPressed: onPressed,
          icon: const Icon(Icons.undo_rounded, size: 16),
          label: Text(label),
        ),
      ),
    );
  }
}

class ReaderFooter extends StatelessWidget {
  const ReaderFooter({
    super.key,
    required this.colors,
    required this.label,
    required this.percent,
    required this.onPrev,
    required this.onNext,
    this.prevLabel = '← Sebelumnya',
    this.nextLabel = 'Berikutnya →',
    this.trailing,
  });

  final ReaderColors colors;

  /// e.g. "Hal 12 / 240 · 5%" or "Bab 3 / 24 · 12%".
  final String label;
  final int percent;

  /// Null disables the button.
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  final String prevLabel;
  final String nextLabel;

  /// Shown next to the progress (the EPUB reader's A− / A+ buttons).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = colors;
    final extra = trailing;
    return Container(
      decoration: BoxDecoration(
        color: c.bar,
        border: Border(top: BorderSide(color: c.line)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ProgressTrack(
                          percent: percent,
                          trackColor: c.fg.withValues(alpha: 0.1),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          label,
                          key: const Key('reader-page-info'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.sans(
                            size: 10,
                            weight: FontWeight.w500,
                            color: c.fg.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (extra != null) ...[const SizedBox(width: 12), extra],
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      key: const Key('reader-prev'),
                      style: TextButton.styleFrom(
                        backgroundColor: c.fg.withValues(alpha: 0.06),
                        foregroundColor: c.fg,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: onPrev,
                      child: Text(
                        prevLabel,
                        style: AppFonts.sans(
                          size: 12,
                          weight: FontWeight.w500,
                          color: c.fg,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      key: const Key('reader-next'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.ink,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: onNext,
                      child: Text(
                        nextLabel,
                        style: AppFonts.sans(
                          size: 12,
                          weight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ReaderLoadingView extends StatefulWidget {
  const ReaderLoadingView({super.key, required this.colors});

  final ReaderColors colors;

  @override
  State<ReaderLoadingView> createState() => _ReaderLoadingViewState();
}

class _ReaderLoadingViewState extends State<ReaderLoadingView> {
  late final Timer _slowTimer;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _slowTimer = Timer(
      const Duration(seconds: 8),
      () => setState(() => _slow = true),
    );
  }

  @override
  void dispose() {
    _slowTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColors.brand,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Memuat dari Google Drive…',
            style: AppFonts.sans(
              size: 12,
              color: widget.colors.fg.withValues(alpha: 0.6),
            ),
          ),
          if (_slow) ...[
            const SizedBox(height: 6),
            Text(
              'Koneksi lambat, tunggu sebentar.',
              key: const Key('reader-slow'),
              style: AppFonts.sans(
                size: 11,
                color: widget.colors.fg.withValues(alpha: 0.45),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ReaderErrorView extends StatelessWidget {
  const ReaderErrorView({
    super.key,
    required this.error,
    required this.colors,
    required this.onRetry,
    required this.onReauth,
  });

  final Object? error;
  final ReaderColors colors;
  final VoidCallback onRetry;
  final VoidCallback onReauth;

  @override
  Widget build(BuildContext context) {
    final needsLogin = error is DriveAuthException;
    final offline = isNetworkError(error);
    final title = needsLogin
        ? 'Perlu masuk lagi'
        : offline
        ? 'Tidak bisa terhubung'
        : 'Buku gagal dimuat';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              needsLogin ? Icons.lock_outline : Icons.cloud_off_outlined,
              size: 32,
              color: colors.fg.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppFonts.sans(
                size: 15,
                weight: FontWeight.w600,
                color: colors.fg,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              errorMessage(error),
              textAlign: TextAlign.center,
              style: AppFonts.sans(
                size: 13,
                color: colors.fg.withValues(alpha: 0.65),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: Key(needsLogin ? 'reader-reauth' : 'reader-retry'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.ink),
              onPressed: needsLogin ? onReauth : onRetry,
              child: Text(
                needsLogin ? 'Masuk lagi dengan Google' : 'Coba lagi',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
