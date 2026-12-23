import 'package:flutter/material.dart';

import '../app/theme.dart';

/// `?pick=drive`: the installed PWA opens the app in a browser tab with this
/// to run the Google Picker there (see AppShell).
const String kPickInTabValue = 'drive';

/// "Tambah buku": upload from the device, or pick a file already in Drive.
/// The callbacks run inside the tap (the device file dialog needs it).
Future<void> showAddBookSheet(
  BuildContext context, {
  required VoidCallback onUpload,
  required VoidCallback onPickFromDrive,
  bool isIos = false,
  bool driveInBrowser = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    constraints: const BoxConstraints(maxWidth: 520),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheet) {
      Widget option({
        required Key key,
        required IconData icon,
        required String title,
        required String subtitle,
        required VoidCallback onTap,
      }) => ListTile(
        key: key,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.brandSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 20, color: AppColors.brand),
        ),
        title: Text(
          title,
          style: AppFonts.sans(size: 13.5, weight: FontWeight.w600),
        ),
        subtitle: Text(
          subtitle,
          style: AppFonts.sans(size: 11.5, color: AppColors.muted),
        ),
        onTap: () {
          Navigator.of(sheet).pop();
          onTap();
        },
      );

      return SafeArea(
        child: Padding(
          key: const Key('add-book-sheet'),
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(
                  'Tambah buku',
                  style: AppFonts.sans(size: 15, weight: FontWeight.w600),
                ),
              ),
              option(
                key: const Key('add-upload-device'),
                icon: Icons.upload_file_rounded,
                title: isIos
                    ? 'Upload dari perangkat (disarankan)'
                    : 'Upload dari perangkat',
                subtitle:
                    'PDF / EPUB dari HP atau laptop, disimpan ke folder '
                    'Keeppage di Google Drive Anda',
                onTap: onUpload,
              ),
              option(
                key: const Key('add-pick-drive'),
                icon: Icons.add_to_drive_rounded,
                title: 'Pilih dari Google Drive',
                subtitle: isIos
                    ? 'Di iPhone/iPad, izinkan pelacakan lintas situs untuk '
                          'browser ini di Pengaturan'
                    : driveInBrowser
                    ? 'Dibuka di browser. Masuk dengan akun yang sama'
                    : 'File yang sudah ada di Drive Anda',
                onTap: onPickFromDrive,
              ),
            ],
          ),
        ),
      );
    },
  );
}
