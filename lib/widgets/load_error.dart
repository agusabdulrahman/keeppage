import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../data/error_message.dart';

/// Shown instead of the shelves when the books could not be loaded, so an
/// offline start does not look like an empty library.
class LoadErrorView extends StatelessWidget {
  const LoadErrorView({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final offline = isNetworkError(error);
    return Padding(
      key: const Key('library-error'),
      padding: const EdgeInsets.fromLTRB(8, 96, 8, 24),
      child: Center(
        child: Column(
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 32,
              color: AppColors.subtle,
            ),
            const SizedBox(height: 12),
            Text(
              offline ? 'Tidak bisa terhubung' : 'Buku gagal dimuat',
              textAlign: TextAlign.center,
              style: AppFonts.sans(size: 15, weight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              '${errorMessage(error)} Bukumu tetap tersimpan.',
              textAlign: TextAlign.center,
              style: AppFonts.sans(size: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('library-retry'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.ink),
              onPressed: onRetry,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
