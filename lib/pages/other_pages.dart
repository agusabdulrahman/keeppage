import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme.dart';
import '../data/highlights_repository.dart';
import '../data/library_controller.dart';
import '../data/models.dart';
import '../data/reading_stats.dart';
import '../data/subscription_service.dart';
import '../widgets/common.dart';
import '../widgets/legal_links.dart';

/// Lays children in [columns] equal columns when [wide], else stacks them.
class _ResponsiveRow extends StatelessWidget {
  const _ResponsiveRow({
    required this.children,
    required this.wide,
    this.gap = 16,
  });

  final List<Widget> children;
  final bool wide;
  final double gap;

  @override
  Widget build(BuildContext context) {
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: gap),
            children[i],
          ],
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(width: gap),
            Expanded(child: children[i]),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Rak
class LibraryPage extends StatelessWidget {
  const LibraryPage({
    super.key,
    required this.controller,
    required this.onOpenBook,
    required this.onImport,
  });

  final LibraryController controller;
  final void Function(Book book) onOpenBook;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final books = controller.books;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: '${books.length} ebook di ',
                  style: AppFonts.sans(size: 12, color: AppColors.muted),
                  children: [
                    TextSpan(
                      text: 'Keeppage/',
                      style: AppFonts.mono(
                        size: 12,
                        color: const Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            DarkPillButton(
              key: const Key('library-import'),
              label: 'Import',
              icon: Icons.add,
              onTap: onImport,
            ),
          ],
        ),
        const SizedBox(height: 20),
        BookGrid(
          books: books,
          onTap: onOpenBook,
          captionHeight: 52,
          captionBuilder: (b) {
            final p = b.progress;
            final status = p == 100 ? 'Selesai' : (p == 0 ? 'Baru' : '$p%');
            final meta = AppFonts.sans(size: 10, color: AppColors.subtle);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  b.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.sans(size: 12.5, weight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(status, style: meta),
                    Text('${b.totalPages} hal', style: meta),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Statistik
class StatsPage extends StatelessWidget {
  const StatsPage({super.key, required this.wide, required this.stats});

  final bool wide;
  final ReadingStats stats;

  @override
  Widget build(BuildContext context) {
    const palette = [
      Color(0xFFF1F5F9),
      Color(0xFFE0F2FE),
      Color(0xFF7DD3FC),
      AppColors.brand,
      AppColors.ink,
    ];
    final cellSize = wide ? 22.0 : 16.0;

    Widget stat(String label, Widget value, String sub, {Color? subColor}) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppFonts.sans(
                size: 11,
                weight: FontWeight.w500,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 6),
            value,
            const SizedBox(height: 4),
            Text(
              sub,
              style: AppFonts.sans(
                size: 10.5,
                weight: subColor == null ? FontWeight.w400 : FontWeight.w500,
                color: subColor ?? AppColors.subtle,
              ),
            ),
          ],
        ),
      );
    }

    final streak = stat(
      'Reading Streak',
      Text.rich(
        TextSpan(
          text: '${stats.streakDays} ',
          style: AppFonts.sans(size: 36, weight: FontWeight.w600),
          children: [
            TextSpan(
              text: 'hari',
              style: AppFonts.display(
                size: 24,
                italic: true,
                color: AppColors.subtle,
              ),
            ),
          ],
        ),
      ),
      stats.streakDays > 0 && stats.streakDays >= stats.bestStreakDays
          ? 'Rekor terbaikmu!'
          : 'Rekor terbaik: ${stats.bestStreakDays} hari',
      subColor: AppColors.emeraldDark,
    );
    final pages = stat(
      'Halaman',
      Text(
        '${stats.totalPages}',
        style: AppFonts.sans(size: 24, weight: FontWeight.w600),
      ),
      '+${stats.pagesThisWeek} minggu ini',
    );
    final duration = stat(
      'Durasi',
      Text.rich(
        TextSpan(
          text: '${hoursLabel(stats.totalMinutes)} ',
          style: AppFonts.sans(size: 24, weight: FontWeight.w600),
          children: [
            TextSpan(
              text: 'jam',
              style: AppFonts.sans(size: 12, color: AppColors.subtle),
            ),
          ],
        ),
      ),
      '${stats.minutesPerDay} mnt / hari',
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (wide)
          _ResponsiveRow(wide: true, children: [streak, pages, duration])
        else ...[
          streak,
          const SizedBox(height: 12),
          _ResponsiveRow(wide: true, gap: 12, children: [pages, duration]),
        ],
        const SizedBox(height: 16),
        Container(
          key: const Key('stats-heatmap'),
          padding: const EdgeInsets.all(20),
          decoration: cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Heatmap 9 Minggu',
                    style: AppFonts.sans(size: 13, weight: FontWeight.w600),
                  ),
                  Text(
                    'Otomatis',
                    style: AppFonts.sans(size: 10, color: AppColors.subtle),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Center(
                child: Wrap(
                  direction: Axis.vertical,
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var row = 0; row < 7; row++)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var col = 0; col < kHeatmapWeeks; col++)
                            Container(
                              width: cellSize,
                              height: cellSize,
                              margin: const EdgeInsets.only(right: 6),
                              decoration: BoxDecoration(
                                color: stats.heatmap[row][col] < 0
                                    ? Colors.transparent
                                    : palette[stats.heatmap[row][col]],
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Catatan
class NotesPage extends StatelessWidget {
  const NotesPage({
    super.key,
    required this.controller,
    required this.wide,
    this.onDelete,
  });

  final LibraryController controller;
  final bool wide;

  /// Set when signed in: shows a delete button on each highlight.
  final ValueChanged<Highlight>? onDelete;

  Future<void> _copyMarkdown(BuildContext context, List<Highlight> hs) async {
    await Clipboard.setData(ClipboardData(text: highlightsMarkdown(hs)));
    if (context.mounted) showAppToast(context, 'Highlight disalin (.md)');
  }

  @override
  Widget build(BuildContext context) {
    final hs = controller.highlights;
    final delete = onDelete;
    final cards = [
      for (final h in hs)
        Container(
          key: Key('highlight-${h.id ?? h.quote.hashCode}'),
          padding: const EdgeInsets.all(16),
          decoration: cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      h.bookTitle,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.sans(size: 11, weight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    h.locationLabel,
                    style: AppFonts.mono(size: 10, color: AppColors.subtle),
                  ),
                  if (delete != null && h.id != null)
                    IconButton(
                      key: Key('highlight-delete-${h.id}'),
                      tooltip: 'Hapus highlight',
                      visualDensity: VisualDensity.compact,
                      iconSize: 16,
                      color: AppColors.subtle,
                      onPressed: () => delete(h),
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.only(left: 12),
                decoration: BoxDecoration(
                  border: Border(left: BorderSide(color: h.accent, width: 2)),
                ),
                child: Text(
                  '"${h.quote}"',
                  style: AppFonts.serif(
                    size: 13.5,
                    italic: true,
                    height: 1.6,
                    color: const Color(0xFF1E293B),
                  ),
                ),
              ),
              if (h.note.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  h.note,
                  style: AppFonts.sans(size: 11, color: AppColors.muted),
                ),
              ],
            ],
          ),
        ),
    ];

    if (hs.isEmpty) {
      return Container(
        key: const Key('notes-empty'),
        padding: const EdgeInsets.all(28),
        decoration: cardDecoration(),
        child: Column(
          children: [
            const Icon(
              Icons.border_color_rounded,
              size: 28,
              color: AppColors.subtle,
            ),
            const SizedBox(height: 12),
            Text(
              'Belum ada highlight',
              style: AppFonts.sans(size: 14, weight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              'Blok teks saat membaca EPUB, lalu tekan Highlight untuk '
              'menyimpannya di sini.',
              textAlign: TextAlign.center,
              style: AppFonts.sans(size: 12, color: AppColors.muted),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${hs.length} highlight tersimpan',
              style: AppFonts.sans(size: 12, color: AppColors.muted),
            ),
            DarkPillButton(
              key: const Key('notes-copy-md'),
              label: 'Salin .md',
              icon: Icons.copy_rounded,
              dark: false,
              onTap: () => _copyMarkdown(context, hs),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (wide)
          LayoutBuilder(
            builder: (context, c) {
              final w = (c.maxWidth - 16) / 2;
              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  for (final card in cards) SizedBox(width: w, child: card),
                ],
              );
            },
          )
        else
          for (final card in cards)
            Padding(padding: const EdgeInsets.only(bottom: 12), child: card),
      ],
    );
  }
}

// ---------------------------------------------------------------- Drive
class DrivePage extends StatelessWidget {
  const DrivePage({
    super.key,
    required this.wide,
    this.email,
    this.onSignIn,
    this.onSignOut,
    this.subscription,
  });

  final bool wide;

  /// Signed-in Google account; null shows the sample account (offline mode).
  final String? email;

  /// Set when Supabase is configured but nobody is signed in yet.
  final VoidCallback? onSignIn;

  /// Set when a user is signed in.
  final VoidCallback? onSignOut;

  /// Shows the Pro card when subscriptions are available on this platform.
  final SubscriptionService? subscription;

  @override
  Widget build(BuildContext context) {
    final signIn = onSignIn;
    if (signIn != null) return _ConnectDriveCard(onSignIn: signIn);

    final connection = Container(
      padding: const EdgeInsets.all(20),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BYOS ARCHITECTURE',
                      style: AppFonts.sans(
                        size: 10,
                        weight: FontWeight.w600,
                        color: AppColors.emeraldDark,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Google Drive Terhubung',
                      style: AppFonts.sans(size: 15, weight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const _ScopeChip(),
            ],
          ),
          const SizedBox(height: 12),
          Text.rich(
            TextSpan(
              style: AppFonts.sans(
                size: 12,
                color: AppColors.muted,
                height: 1.6,
              ),
              children: [
                const TextSpan(
                  text: 'File fisik PDF & EPUB 100% berada di folder ',
                ),
                TextSpan(
                  text: 'Keeppage/',
                  style: AppFonts.mono(
                    size: 12,
                    color: const Color(0xFF1E293B),
                  ),
                ),
                const TextSpan(
                  text:
                      '. Aplikasi hanya menyimpan ID file, posisi halaman '
                      'terakhir, dan catatan.',
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final storage = Container(
      padding: const EdgeInsets.all(20),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ruang Penyimpanan',
                      style: AppFonts.sans(size: 13, weight: FontWeight.w600),
                    ),
                    Text(
                      email ?? 'raka.aditya@gmail.com',
                      key: const Key('drive-account-email'),
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.sans(size: 11, color: AppColors.subtle),
                    ),
                  ],
                ),
              ),
              Text(
                '186 MB',
                style: AppFonts.sans(
                  size: 11,
                  weight: FontWeight.w600,
                  color: AppColors.brand,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: const SizedBox(
              height: 8,
              child: Row(
                children: [
                  Expanded(
                    flex: 24,
                    child: ColoredBox(color: Color(0xFFCBD5E1)),
                  ),
                  Expanded(flex: 5, child: ColoredBox(color: AppColors.brand)),
                  Expanded(flex: 71, child: ColoredBox(color: AppColors.track)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '4.2 GB terpakai',
                style: AppFonts.sans(size: 10.5, color: AppColors.muted),
              ),
              Text(
                '15 GB total',
                style: AppFonts.sans(size: 10.5, color: AppColors.muted),
              ),
            ],
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ResponsiveRow(wide: wide, children: [connection, storage]),
        const SizedBox(height: 16),
        Align(
          alignment: wide ? Alignment.centerLeft : Alignment.center,
          child: SizedBox(
            width: wide ? 260 : double.infinity,
            child: OutlinedButton(
              key: const Key('drive-verify'),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF1E293B),
                side: const BorderSide(color: AppColors.line),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () =>
                  showAppToast(context, 'Koneksi Drive terverifikasi!'),
              child: Text(
                'Verifikasi Ulang Koneksi',
                style: AppFonts.sans(size: 12.5, weight: FontWeight.w600),
              ),
            ),
          ),
        ),
        if (subscription case final subs? when subs.isSupported) ...[
          const SizedBox(height: 16),
          _ProCard(subscription: subs),
        ],
        if (onSignOut != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: wide ? Alignment.centerLeft : Alignment.center,
            child: TextButton(
              key: const Key('sign-out'),
              style: TextButton.styleFrom(foregroundColor: AppColors.muted),
              onPressed: onSignOut,
              child: Text(
                'Keluar dari akun',
                style: AppFonts.sans(
                  size: 12,
                  weight: FontWeight.w500,
                  color: AppColors.muted,
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        LegalLinks(center: !wide),
      ],
    );
  }
}

/// Pro status with upgrade (paywall) and manage (Customer Center) actions.
class _ProCard extends StatelessWidget {
  const _ProCard({required this.subscription});

  final SubscriptionService subscription;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: subscription,
      builder: (context, _) {
        final pro = subscription.isPro;
        return Container(
          key: const Key('pro-card'),
          padding: const EdgeInsets.all(20),
          decoration: cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pro ? 'KEEPPAGE PRO' : 'UPGRADE',
                style: AppFonts.sans(
                  size: 10,
                  weight: FontWeight.w600,
                  color: AppColors.emeraldDark,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                pro ? 'Pro aktif' : 'Buka semua fitur Pro',
                style: AppFonts.sans(size: 15, weight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  FilledButton(
                    key: const Key('pro-action'),
                    onPressed: pro
                        ? subscription.presentCustomerCenter
                        : subscription.presentPaywall,
                    child: Text(pro ? 'Kelola langganan' : 'Lihat paket'),
                  ),
                  if (!pro) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      key: const Key('pro-restore'),
                      onPressed: () async {
                        final ok = await subscription.restore();
                        if (context.mounted) {
                          showAppToast(
                            context,
                            ok
                                ? 'Pembelian dipulihkan'
                                : 'Tidak ada pembelian untuk dipulihkan',
                          );
                        }
                      },
                      child: const Text('Pulihkan pembelian'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Shown on the Drive page before the user has signed in with Google.
class _ConnectDriveCard extends StatelessWidget {
  const _ConnectDriveCard({required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          key: const Key('drive-connect'),
          padding: const EdgeInsets.all(24),
          decoration: cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'BYOS ARCHITECTURE',
                      style: AppFonts.sans(
                        size: 10,
                        weight: FontWeight.w600,
                        color: AppColors.emeraldDark,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  const _ScopeChip(),
                ],
              ),
              const SizedBox(height: 6),
              Text('Hubungkan Google Drive', style: AppFonts.display(size: 26)),
              const SizedBox(height: 8),
              Text(
                'Ebook PDF & EPUB tetap di Drive pribadimu. Keeppage hanya '
                'bisa membuka file yang kamu pilih sendiri, lalu menyimpan '
                'posisi baca dan catatanmu.',
                style: AppFonts.sans(
                  size: 12.5,
                  color: AppColors.muted,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('sign-in-google'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: onSignIn,
                  icon: const Icon(Icons.login_rounded, size: 18),
                  label: Text(
                    'Masuk dengan Google',
                    style: AppFonts.sans(
                      size: 13,
                      weight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Akses: drive.file — bukan seluruh isi Drive.',
                style: AppFonts.sans(size: 11, color: AppColors.subtle),
              ),
              const SizedBox(height: 6),
              const LegalLinks(),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScopeChip extends StatelessWidget {
  const _ScopeChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.emeraldSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'drive.file',
        style: AppFonts.mono(
          size: 10,
          weight: FontWeight.w600,
          color: const Color(0xFF047857),
        ),
      ),
    );
  }
}
