import 'package:flutter/material.dart';

/// Design tokens from docs/design-templates (Keeppage v2).
abstract final class AppColors {
  static const Color canvas = Color(0xFFFAFAFB);
  static const Color ink = Color(0xFF0F172A);
  static const Color muted = Color(0xFF64748B);
  static const Color subtle = Color(0xFF94A3B8);
  static const Color line = Color(0x0F0F172A); // ink @ 6%
  static const Color track = Color(0xFFF1F5F9);
  static const Color brand = Color(0xFF0D99FF);
  static const Color brandHover = Color(0xFF0080DF);
  static const Color brandSoft = Color(0xFFEEF7FF);
  static const Color emerald = Color(0xFF10B981);
  static const Color emeraldDark = Color(0xFF059669);
  static const Color emeraldSoft = Color(0xFFECFDF5);
  static const Color amber = Color(0xFFFBBF24);
}

/// Width at which the web layout (sidebar + top bar) replaces the mobile one.
const double kWideBreakpoint = 900;

/// Fonts: Inter (sans), Instrument Serif (display), Lora (reading). They are
/// bundled (see pubspec.yaml), so text never swaps fonts while loading.
abstract final class AppFonts {
  static const String sansFamily = 'Inter';
  static const String displayFamily = 'InstrumentSerif';
  static const String serifFamily = 'Lora';

  static TextStyle sans({
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.ink,
    double? height,
    double? letterSpacing,
  }) => TextStyle(
    fontFamily: sansFamily,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );

  static TextStyle display({
    double size = 22,
    Color color = AppColors.ink,
    bool italic = false,
    double height = 1.1,
  }) => TextStyle(
    fontFamily: displayFamily,
    fontSize: size,
    color: color,
    height: height,
    fontStyle: italic ? FontStyle.italic : FontStyle.normal,
  );

  static TextStyle serif({
    double size = 16,
    Color color = AppColors.ink,
    bool italic = false,
    double height = 1.85,
  }) => TextStyle(
    fontFamily: serifFamily,
    fontSize: size,
    color: color,
    height: height,
    fontStyle: italic ? FontStyle.italic : FontStyle.normal,
  );

  static TextStyle mono({
    double size = 11,
    Color color = AppColors.muted,
    FontWeight weight = FontWeight.w500,
  }) => TextStyle(
    fontSize: size,
    color: color,
    fontWeight: weight,
    fontFamily: 'monospace',
  );
}

ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: AppFonts.sansFamily,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.brand,
      surface: AppColors.canvas,
    ),
    scaffoldBackgroundColor: AppColors.canvas,
    splashFactory: InkSparkle.splashFactory,
  );
  return base.copyWith(
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
    ),
  );
}

/// Card used across pages: white, hairline border, soft shadow, radius 16.
BoxDecoration cardDecoration({Color color = Colors.white, double radius = 16}) {
  return BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: AppColors.line),
    boxShadow: const [
      BoxShadow(
        color: Color(0x0F0F172A),
        blurRadius: 20,
        spreadRadius: -4,
        offset: Offset(0, 4),
      ),
      BoxShadow(color: Color(0x080F172A), blurRadius: 2, offset: Offset(0, 1)),
    ],
  );
}

void showAppToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(milliseconds: 2300),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Row(
          children: [
            const Icon(Icons.check, size: 16, color: Color(0xFF34D399)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: AppFonts.sans(
                  size: 12,
                  weight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}
