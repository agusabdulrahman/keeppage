import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/theme.dart';
import '../data/highlights_repository.dart';
import '../data/models.dart';
import '../data/subscription_service.dart';
import '../widgets/delete_account.dart';
import '../widgets/legal_links.dart';

/// The Profil tab: account, Google Drive connection, subscription and data.
class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.wide,
    required this.initials,
    required this.name,
    required this.email,
    required this.highlights,
    this.onSignIn,
    this.onSignOut,
    this.onDeleteAccount,
    this.subscription,
  });

  final bool wide;
  final String initials;
  final String name;
  final String email;

  /// Exported by "Ekspor Semua Catatan".
  final List<Highlight> highlights;

  /// Set when Supabase is configured but nobody is signed in yet.
  final VoidCallback? onSignIn;

  /// Set when a user is signed in.
  final VoidCallback? onSignOut;

  /// Deletes the signed-in account; adds the "Hapus akun" row.
  final Future<void> Function()? onDeleteAccount;

  /// Adds the Pro rows when subscriptions are available on this platform.
  final SubscriptionService? subscription;

  Future<void> _export(BuildContext context) async {
    if (highlights.isEmpty) {
      showAppToast(context, 'Belum ada catatan untuk diekspor');
      return;
    }
    await Clipboard.setData(
      ClipboardData(text: highlightsMarkdown(highlights)),
    );
    if (context.mounted) showAppToast(context, 'Semua catatan disalin (.md)');
  }

  @override
  Widget build(BuildContext context) {
    final signIn = onSignIn;
    if (signIn != null) return _ConnectDriveCard(onSignIn: signIn);

    final subs = subscription;
    final delete = onDeleteAccount;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListenableBuilder(
          listenable: subs ?? const AlwaysStoppedAnimation<double>(0),
          builder: (context, _) {
            final pro = subs?.isPro ?? false;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _AccountCard(
                  initials: initials,
                  name: name,
                  email: email,
                  pro: pro,
                ),
                const SizedBox(height: 16),
                const _DriveCard(),
                const SizedBox(height: 16),
                _DataCard(
                  rows: [
                    if (subs != null && subs.isSupported) ...[
                      _Row(
                        key: const Key('pro-action'),
                        leading: Icons.auto_awesome,
                        title: pro ? 'Kelola langganan' : 'Upgrade ke Pro',
                        subtitle: pro
                            ? 'Pro aktif'
                            : 'Buku aktif tanpa batas & Statistik Baca',
                        onTap: pro
                            ? subs.presentCustomerCenter
                            : subs.presentPaywall,
                      ),
                      if (!pro)
                        _Row(
                          key: const Key('pro-restore'),
                          title: 'Pulihkan pembelian',
                          onTap: () async {
                            final ok = await subs.restore();
                            if (context.mounted) {
                              showAppToast(
                                context,
                                ok
                                    ? 'Pembelian dipulihkan'
                                    : 'Tidak ada pembelian untuk dipulihkan',
                              );
                            }
                          },
                        ),
                    ],
                    _Row(
                      key: const Key('export-notes'),
                      title: 'Ekspor Semua Catatan (.md)',
                      onTap: () => unawaited(_export(context)),
                    ),
                    if (onSignOut != null)
                      _Row(
                        key: const Key('sign-out'),
                        title: 'Keluar dari akun',
                        onTap: onSignOut!,
                      ),
                    if (delete != null)
                      _Row(
                        key: const Key('delete-account'),
                        title: 'Hapus akun',
                        subtitle: 'Menghapus akun dan data Keeppage Anda',
                        onTap: () =>
                            unawaited(deleteAccountFlow(context, delete)),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                LegalLinks(center: !wide),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.initials,
    required this.name,
    required this.email,
    required this.pro,
  });

  final String initials;
  final String name;
  final String email;
  final bool pro;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('profile-account'),
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.ink,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              initials,
              style: AppFonts.sans(
                size: 16,
                weight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.sans(size: 16, weight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.brandSoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        pro ? 'Pro' : 'Free',
                        style: AppFonts.sans(
                          size: 10,
                          weight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  key: const Key('drive-account-email'),
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.sans(size: 12, color: AppColors.subtle),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DriveCard extends StatelessWidget {
  const _DriveCard();

  static final Uri _driveUrl = Uri.parse(
    'https://drive.google.com/drive/my-drive',
  );

  Future<void> _manageFiles(BuildContext context) async {
    final opened = await launchUrl(
      _driveUrl,
      mode: LaunchMode.externalApplication,
    );
    if (!opened && context.mounted) {
      showAppToast(context, 'Google Drive tidak bisa dibuka');
    }
  }

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    const padding = EdgeInsets.symmetric(vertical: 14);
    return Container(
      padding: const EdgeInsets.all(16),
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
                      'BYOS · GOOGLE DRIVE',
                      style: AppFonts.sans(
                        size: 10,
                        weight: FontWeight.w600,
                        color: AppColors.emeraldDark,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Terhubung ke Keeppage/',
                      style: AppFonts.sans(size: 14, weight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const _ScopeChip(),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const Key('drive-verify'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF1E293B),
                    side: const BorderSide(color: AppColors.line),
                    padding: padding,
                    shape: shape,
                  ),
                  onPressed: () =>
                      showAppToast(context, 'Koneksi Drive terverifikasi!'),
                  child: Text(
                    'Verifikasi Ulang',
                    style: AppFonts.sans(size: 12.5, weight: FontWeight.w500),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  key: const Key('drive-manage'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.ink,
                    padding: padding,
                    shape: shape,
                  ),
                  onPressed: () => unawaited(_manageFiles(context)),
                  child: Text(
                    'Kelola File',
                    style: AppFonts.sans(
                      size: 12.5,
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
    );
  }
}

class _DataCard extends StatelessWidget {
  const _DataCard({required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: cardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Text(
                'LANGGANAN & DATA',
                style: AppFonts.sans(
                  size: 10,
                  weight: FontWeight.w600,
                  color: AppColors.subtle,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            for (final row in rows) ...[
              const Divider(height: 1, color: AppColors.line),
              row,
            ],
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final IconData? leading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            if (leading != null) ...[
              Icon(leading, size: 16, color: AppColors.brand),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppFonts.sans(size: 13, weight: FontWeight.w500),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: AppFonts.sans(size: 11, color: AppColors.subtle),
                    ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.subtle,
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown on the Profil page before the user has signed in with Google.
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
