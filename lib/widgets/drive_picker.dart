import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../data/library_controller.dart';

/// Opens the Google Drive picker: a bottom sheet on mobile, a centered
/// dialog on web. Both share [_PickerBody].
Future<void> showDrivePicker(
  BuildContext context,
  LibraryController controller, {
  required bool wide,
}) {
  if (wide) {
    return showDialog<void>(
      context: context,
      barrierColor: const Color(0x4D0F172A),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 512, maxHeight: 560),
          child: _PickerBody(controller: controller, wide: true),
        ),
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    barrierColor: const Color(0x590F172A),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.8,
    ),
    builder: (ctx) => _PickerBody(controller: controller, wide: false),
  );
}

class _PickerBody extends StatelessWidget {
  const _PickerBody({required this.controller, required this.wide});

  final LibraryController controller;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Column(
        key: const Key('drive-picker'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!wide)
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 4),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        wide
                            ? 'Pilih Ebook dari Google Drive'
                            : 'Import dari Google Drive',
                        style: AppFonts.sans(size: 15, weight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text.rich(
                        TextSpan(
                          text: 'Scope ',
                          style: AppFonts.sans(
                            size: 11,
                            color: AppColors.subtle,
                          ),
                          children: [
                            TextSpan(
                              text: 'drive.file',
                              style: AppFonts.mono(
                                size: 11,
                                color: AppColors.emeraldDark,
                              ),
                            ),
                            const TextSpan(text: ' · Hanya file pilihan'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const Key('drive-picker-close'),
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFFF1F5F9),
                    foregroundColor: AppColors.muted,
                  ),
                  iconSize: 16,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.line),
          Container(
            color: AppColors.canvas,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              children: [
                Text(
                  'Drive Saya',
                  style: AppFonts.sans(size: 11, color: AppColors.muted),
                ),
                const Icon(
                  Icons.chevron_right,
                  size: 14,
                  color: Color(0xFFCBD5E1),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Text(
                    'PustakaDrive/',
                    style: AppFonts.mono(size: 11, color: AppColors.ink),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.line),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.all(16),
              itemCount: controller.driveFiles.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final f = controller.driveFiles[i];
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: f.added ? const Color(0x66ECFDF5) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: f.added ? const Color(0xB3A7F3D0) : AppColors.line,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.insert_drive_file_outlined,
                          size: 16,
                          color: Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              f.driveFileId,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.sans(
                                size: 12,
                                weight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${f.title} · ${f.format} · ${f.size}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.sans(
                                size: 10.5,
                                color: AppColors.subtle,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (f.added)
                        Text(
                          'Added',
                          style: AppFonts.sans(
                            size: 11,
                            weight: FontWeight.w500,
                            color: AppColors.emeraldDark,
                          ),
                        )
                      else
                        FilledButton(
                          key: Key('picker-add-${f.id}'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.ink,
                            minimumSize: const Size(0, 32),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: () {
                            final title = controller.addFromDrive(f.id);
                            if (title != null) {
                              showAppToast(context, '"$title" ditambahkan');
                            }
                          },
                          child: Text(
                            'Pilih',
                            style: AppFonts.sans(
                              size: 11,
                              weight: FontWeight.w500,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          Container(
            color: AppColors.canvas,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Text(
              'File fisik tetap aman 100% di Google Drive Anda.',
              textAlign: TextAlign.center,
              style: AppFonts.sans(size: 11, color: AppColors.subtle),
            ),
          ),
        ],
      ),
    );
  }
}
