import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../data/library_controller.dart';
import '../data/models.dart';
import 'book_sheets.dart';

/// Replaces the page header while picking books on Rak.
class SelectionHeader extends StatelessWidget {
  const SelectionHeader({super.key, required this.controller});

  final LibraryController controller;

  @override
  Widget build(BuildContext context) {
    final count = controller.selection?.length ?? 0;
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          TextButton(
            key: const Key('select-cancel'),
            onPressed: controller.endSelection,
            child: Text('Batal', style: AppFonts.sans(color: AppColors.muted)),
          ),
          Expanded(
            child: Text(
              '$count dipilih',
              textAlign: TextAlign.center,
              style: AppFonts.sans(size: 16, weight: FontWeight.w600),
            ),
          ),
          TextButton(
            key: const Key('select-all'),
            onPressed: () =>
                controller.select({for (final b in controller.books) b.id}),
            child: Text('Semua', style: AppFonts.sans(weight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

/// Replaces the bottom navigation while picking books on Rak.
class SelectionDeleteBar extends StatelessWidget {
  const SelectionDeleteBar({
    super.key,
    required this.controller,
    required this.onDelete,
  });

  final LibraryController controller;
  final void Function(List<Book> books) onDelete;

  @override
  Widget build(BuildContext context) {
    final picked = [
      for (final b in controller.books)
        if (controller.selection?.contains(b.id) ?? false) b,
    ];
    return Container(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: FilledButton.icon(
            key: const Key('select-delete'),
            style: FilledButton.styleFrom(
              backgroundColor: kDanger,
              minimumSize: const Size.fromHeight(50),
            ),
            onPressed: picked.isEmpty ? null : () => onDelete(picked),
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: Text(
              picked.isEmpty
                  ? 'Pilih buku dulu'
                  : 'Hapus ${picked.length} buku',
            ),
          ),
        ),
      ),
    );
  }
}
