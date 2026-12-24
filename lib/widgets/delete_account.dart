import 'package:flutter/material.dart';

import 'book_sheets.dart';

/// Asks first, then runs [delete] behind a spinner and says how it went.
Future<void> deleteAccountFlow(
  BuildContext context,
  Future<void> Function() delete,
) async {
  // Deleting signs the user out, which replaces the page behind [context].
  final navigator = Navigator.of(context, rootNavigator: true);
  final messenger = ScaffoldMessenger.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Hapus akun?'),
      content: const Text(
        'Akun, daftar buku, highlight, dan statistik baca akan dihapus '
        'permanen. File di Google Drive tetap ada.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('delete-account-confirm'),
          style: FilledButton.styleFrom(backgroundColor: kDanger),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Hapus akun'),
        ),
      ],
    ),
  );
  if (confirmed != true || !navigator.mounted) return;

  final spinner = DialogRoute<void>(
    context: navigator.context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: Center(child: CircularProgressIndicator()),
    ),
  );
  navigator.push(spinner).ignore();
  var message = 'Akun dihapus';
  try {
    await delete();
  } on Exception catch (e) {
    debugPrint('delete account failed: $e');
    message = 'Gagal menghapus akun. Coba lagi.';
  } finally {
    navigator.removeRoute(spinner);
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
