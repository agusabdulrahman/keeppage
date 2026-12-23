import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../data/models.dart';

const Color kDanger = Color(0xFFB91C1C);

enum BookAction { resume, select, delete }

Future<T?> _sheet<T>(BuildContext context, List<Widget> children) =>
    showModalBottomSheet<T>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 480),
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );

/// The three-dot menu of a book on Rak.
Future<BookAction?> showBookMenu(BuildContext context, Book book) {
  Widget item(
    BookAction action,
    IconData icon,
    String label, {
    Color color = AppColors.ink,
  }) => Builder(
    builder: (context) => InkWell(
      key: Key('book-menu-${action.name}'),
      onTap: () => Navigator.pop(context, action),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 14),
            Text(
              label,
              style: AppFonts.sans(weight: FontWeight.w500, color: color),
            ),
          ],
        ),
      ),
    ),
  );

  return _sheet<BookAction>(context, [
    Row(
      children: [
        Container(
          width: 40,
          height: 54,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            gradient: LinearGradient(colors: book.coverColors),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(book.title, style: AppFonts.sans(weight: FontWeight.w600)),
              Text(
                '${book.progress}% · ${book.totalPages} hal',
                style: AppFonts.sans(size: 12, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ],
    ),
    const SizedBox(height: 12),
    const Divider(height: 1, color: AppColors.line),
    item(BookAction.resume, Icons.menu_book_outlined, 'Lanjut baca'),
    item(BookAction.select, Icons.check_circle_outline, 'Pilih beberapa'),
    const Divider(height: 1, color: AppColors.line),
    item(
      BookAction.delete,
      Icons.delete_outline_rounded,
      'Hapus buku',
      color: kDanger,
    ),
  ]);
}

/// Asks before removing books; true when the user confirms.
Future<bool> confirmDeleteBooks(BuildContext context, List<Book> books) async {
  final many = books.length > 1;
  final what = many ? '${books.length} buku' : '"${books.first.title}"';
  final confirmed = await _sheet<bool>(context, [
    Text(
      many ? 'Hapus ${books.length} buku?' : 'Hapus buku?',
      style: AppFonts.sans(size: 18, weight: FontWeight.w600),
    ),
    const SizedBox(height: 8),
    Text(
      '$what akan dihapus dari rak, beserta highlight dan riwayat bacanya. '
      'File di Google Drive tetap ada.',
      style: AppFonts.sans(color: AppColors.muted, height: 1.6),
    ),
    const SizedBox(height: 20),
    Builder(
      builder: (context) => Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.ink,
                minimumSize: const Size.fromHeight(50),
              ),
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              key: const Key('book-delete-confirm'),
              style: FilledButton.styleFrom(
                backgroundColor: kDanger,
                minimumSize: const Size.fromHeight(50),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hapus'),
            ),
          ),
        ],
      ),
    ),
  ]);
  return confirmed ?? false;
}

/// Toast with "Urungkan", shown while a deletion can still be taken back.
void showUndoToast(
  BuildContext context,
  String message, {
  required Duration duration,
  required VoidCallback onUndo,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: duration,
        persist: false,
        behavior: SnackBarBehavior.floating,
        content: Text(message),
        action: SnackBarAction(
          label: 'Urungkan',
          textColor: const Color(0xFF6EE7B7),
          onPressed: onUndo,
        ),
      ),
    );
}
