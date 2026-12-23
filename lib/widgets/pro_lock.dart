import 'package:flutter/material.dart';

import '../app/pro_limits.dart';
import '../app/theme.dart';

/// Shown in place of a Pro-only page.
class ProLockedCard extends StatelessWidget {
  const ProLockedCard({super.key, required this.onUpgrade});

  final VoidCallback onUpgrade;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          key: const Key('pro-locked'),
          padding: const EdgeInsets.all(28),
          decoration: cardDecoration(),
          child: Column(
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                size: 28,
                color: AppColors.subtle,
              ),
              const SizedBox(height: 12),
              Text(
                'Statistik Baca khusus Pro',
                style: AppFonts.sans(size: 15, weight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(
                'Lihat streak, halaman, durasi, dan heatmap bacaanmu.',
                textAlign: TextAlign.center,
                style: AppFonts.sans(size: 12, color: AppColors.muted),
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('pro-locked-upgrade'),
                style: FilledButton.styleFrom(backgroundColor: AppColors.ink),
                onPressed: onUpgrade,
                child: const Text('Upgrade ke Pro'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Explains the free book limit. Returns true when the user wants to upgrade.
Future<bool> showBookLimitDialog(BuildContext context) async {
  final upgrade = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      key: const Key('book-limit'),
      title: const Text('Batas buku aktif'),
      content: const Text(
        'Akun Free bisa membaca $kFreeActiveBooks buku sekaligus. Selesaikan '
        'salah satunya, atau upgrade ke Pro untuk membaca tanpa batas.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Nanti'),
        ),
        FilledButton(
          key: const Key('book-limit-upgrade'),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Upgrade ke Pro'),
        ),
      ],
    ),
  );
  return upgrade ?? false;
}
