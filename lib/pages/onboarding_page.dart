import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../app/theme.dart';

const String kBrandIconAsset = 'assets/icons/keeppage-app-icon.svg';

/// Three intro slides shown before sign-in. [onDone] fires on "Mulai
/// Sekarang" and on "Lewati".
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _Slide {
  const _Slide(this.lead, this.accent, this.body, this.art);

  final String lead;
  final String accent;
  final String body;
  final Widget art;
}

class _OnboardingPageState extends State<OnboardingPage> {
  int _index = 0;

  static const _slides = <_Slide>[
    _Slide(
      'Ruang baca ',
      'tenang',
      'Fokus baca tanpa distraksi, iklan, atau notifikasi bising. Progres bacamu tersinkron otomatis.',
      _SyncArt(),
    ),
    _Slide(
      'File aman di ',
      'Drive',
      'Konsep Bring Your Own Storage. Buku disimpan langsung di Google Drive (drive.file) milikmu sendiri.',
      _DriveArt(),
    ),
    _Slide(
      'Lanjut baca di ',
      'mana saja',
      'Rak pintar, catatan, dan highlight tersimpan rapi sehingga kamu bisa langsung melanjutkan halaman terakhir.',
      _ShelfArt(),
    ),
  ];

  bool get _last => _index == _slides.length - 1;

  void _next() {
    if (_last) {
      widget.onDone();
    } else {
      setState(() => _index++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_index];
    return Scaffold(
      key: const Key('onboarding'),
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            children: [
              Row(
                children: [
                  SvgPicture.asset(kBrandIconAsset, width: 28, height: 28),
                  const SizedBox(width: 8),
                  Text(
                    'Keeppage',
                    style: AppFonts.sans(size: 13, weight: FontWeight.w600),
                  ),
                  const Spacer(),
                  TextButton(
                    key: const Key('onboarding-skip'),
                    onPressed: widget.onDone,
                    child: Text(
                      'Lewati',
                      style: AppFonts.sans(
                        size: 13,
                        weight: FontWeight.w500,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: MediaQuery.sizeOf(context).height - 260,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              height: 260,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8F9FA),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: AppColors.line),
                              ),
                              alignment: Alignment.center,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 220),
                                child: KeyedSubtree(
                                  key: ValueKey(_index),
                                  child: slide.art,
                                ),
                              ),
                            ),
                            const SizedBox(height: 32),
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: slide.lead,
                                    style: AppFonts.sans(
                                      size: 30,
                                      weight: FontWeight.w500,
                                      height: 1.15,
                                      letterSpacing: -0.8,
                                    ),
                                  ),
                                  TextSpan(
                                    text: slide.accent,
                                    style: AppFonts.display(
                                      size: 36,
                                      italic: true,
                                      height: 1.15,
                                    ),
                                  ),
                                ],
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 300),
                              child: Text(
                                slide.body,
                                textAlign: TextAlign.center,
                                style: AppFonts.sans(
                                  color: AppColors.muted,
                                  height: 1.6,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              _Dots(
                count: _slides.length,
                active: _index,
                onTap: (i) {
                  setState(() => _index = i);
                },
              ),
              const SizedBox(height: 20),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    key: const Key('onboarding-next'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.ink,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: _next,
                    child: Text(
                      _last ? 'Mulai Sekarang' : 'Lanjut',
                      style: AppFonts.sans(
                        weight: FontWeight.w500,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.active, required this.onTap});

  final int count;
  final int active;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          InkWell(
            onTap: () => onTap(i),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: i == active ? 24 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == active ? AppColors.ink : const Color(0xFFE5E7EB),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar(this.fraction, {this.height = 4, this.color});

  final double fraction;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: fraction,
      alignment: Alignment.centerLeft,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: color ?? AppColors.track,
          borderRadius: BorderRadius.circular(height / 2),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.emeraldSoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFD1FAE5)),
      ),
      child: Text(
        label,
        style: AppFonts.sans(
          size: 11,
          weight: FontWeight.w500,
        ).copyWith(color: const Color(0xFF047857)),
      ),
    );
  }
}

class _SyncArt extends StatelessWidget {
  const _SyncArt();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.rotate(
          angle: -0.05,
          child: Container(
            width: 124,
            height: 160,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.line),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1A000000),
                  blurRadius: 8,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const CircleAvatar(
                      radius: 4,
                      backgroundColor: AppColors.emerald,
                    ),
                    Text(
                      'PDF',
                      style: AppFonts.sans(size: 8, color: AppColors.muted),
                    ),
                  ],
                ),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Bar(.75, height: 6, color: AppColors.ink),
                    SizedBox(height: 6),
                    _Bar(1),
                    SizedBox(height: 6),
                    _Bar(.83),
                    SizedBox(height: 6),
                    _Bar(1),
                  ],
                ),
                const Stack(
                  children: [
                    _Bar(1),
                    _Bar(.66, color: AppColors.emerald),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const _Chip('Tersinkron Otomatis'),
      ],
    );
  }
}

class _DriveArt extends StatelessWidget {
  const _DriveArt();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.line),
              ),
              alignment: Alignment.center,
              child: SvgPicture.asset(kBrandIconAsset, width: 64, height: 64),
            ),
            Positioned(
              right: -10,
              bottom: -10,
              child: Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.ink,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_outline,
                  size: 16,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        const _Chip('scope: drive.file'),
      ],
    );
  }
}

class _ShelfArt extends StatelessWidget {
  const _ShelfArt();

  @override
  Widget build(BuildContext context) {
    Widget card({required Color cover, required Widget body, Border? border}) =>
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 42,
                decoration: BoxDecoration(
                  color: cover,
                  borderRadius: BorderRadius.circular(4),
                  border: border,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: body),
            ],
          ),
        );
    return SizedBox(
      width: 270,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          card(
            cover: const Color(0xFF92400E),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'The Psychology of Money',
                  style: AppFonts.sans(size: 12, weight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                const Stack(
                  children: [
                    _Bar(1),
                    _Bar(.75, color: AppColors.emerald),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: card(
              cover: const Color(0xFFFDFBF7),
              border: Border.all(color: const Color(0xFFE5E7EB)),
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Atomic Habits',
                    style: AppFonts.sans(size: 12, weight: FontWeight.w600),
                  ),
                  Text(
                    '6/29 halaman • 21%',
                    style: AppFonts.sans(size: 10, color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
