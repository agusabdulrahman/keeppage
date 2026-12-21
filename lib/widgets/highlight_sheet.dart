import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../data/highlights_repository.dart';

/// What the user chose in [showHighlightSheet].
typedef HighlightChoice = ({String color, String note});

/// Bottom sheet to save a selected passage: color + optional note.
/// Returns null when dismissed.
Future<HighlightChoice?> showHighlightSheet(
  BuildContext context, {
  required String quote,
}) {
  return showModalBottomSheet<HighlightChoice>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    constraints: const BoxConstraints(maxWidth: 560),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _HighlightSheet(quote: quote),
  );
}

class _HighlightSheet extends StatefulWidget {
  const _HighlightSheet({required this.quote});

  final String quote;

  @override
  State<_HighlightSheet> createState() => _HighlightSheetState();
}

class _HighlightSheetState extends State<_HighlightSheet> {
  final TextEditingController _note = TextEditingController();
  String _color = kHighlightColors.keys.first;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = kHighlightColors[_color]!;
    return Padding(
      key: const Key('highlight-sheet'),
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Simpan Highlight',
            style: AppFonts.sans(size: 14, weight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Container(
            constraints: const BoxConstraints(maxHeight: 140),
            padding: const EdgeInsets.only(left: 12),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: accent, width: 2)),
            ),
            child: SingleChildScrollView(
              child: Text(
                '"${widget.quote}"',
                style: AppFonts.serif(size: 13.5, italic: true, height: 1.6),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (final MapEntry(key: name, value: color)
                  in kHighlightColors.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: InkWell(
                    key: Key('highlight-color-$name'),
                    customBorder: const CircleBorder(),
                    onTap: () => setState(() => _color = name),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: name == _color
                              ? AppColors.ink
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('highlight-note'),
            controller: _note,
            minLines: 1,
            maxLines: 4,
            style: AppFonts.sans(size: 13),
            decoration: InputDecoration(
              hintText: 'Catatan (opsional)',
              hintStyle: AppFonts.sans(size: 13, color: AppColors.subtle),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('highlight-save'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.ink,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.of(
              context,
            ).pop((color: _color, note: _note.text.trim())),
            child: Text(
              'Simpan',
              style: AppFonts.sans(
                size: 13,
                weight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
