import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../app/theme.dart';
import '../data/error_message.dart';
import '../widgets/legal_links.dart';
import 'onboarding_page.dart';

/// Sign-in screen: Google (with the `drive.file` scope) or the demo shelf.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.onGoogle, required this.onExplore});

  final Future<void> Function() onGoogle;
  final VoidCallback onExplore;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _busy = false;

  Future<void> _google() async {
    setState(() => _busy = true);
    try {
      await widget.onGoogle();
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal masuk. ${errorMessage(e)}')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('login'),
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 48, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  SvgPicture.asset(kBrandIconAsset, width: 64, height: 64),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFFD1FAE5)),
                    ),
                    child: Text(
                      'Bring Your Own Storage',
                      style: AppFonts.sans(
                        size: 11,
                        weight: FontWeight.w500,
                        color: const Color(0xFF047857),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Ruang baca ',
                          style: AppFonts.sans(
                            size: 30,
                            weight: FontWeight.w500,
                            height: 1.15,
                            letterSpacing: -0.8,
                          ),
                        ),
                        TextSpan(
                          text: 'tenang',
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
                  const SizedBox(height: 8),
                  Text(
                    'Masuk untuk menyinkronkan buku, progres baca, dan catatan langsung ke penyimpanan pribadimu.',
                    textAlign: TextAlign.center,
                    style: AppFonts.sans(
                      size: 12,
                      color: AppColors.muted,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 40),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      key: const Key('login-google'),
                      onPressed: _busy ? null : _google,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFE5E7EB)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: _busy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              'G',
                              style: AppFonts.sans(
                                size: 16,
                                weight: FontWeight.w700,
                                color: const Color(0xFF4285F4),
                              ),
                            ),
                      label: Text(
                        _busy
                            ? 'Menghubungkan ke penyimpananmu…'
                            : 'Lanjutkan dengan Google',
                        style: AppFonts.sans(weight: FontWeight.w500),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Expanded(child: Divider(color: Color(0xFFE5E7EB))),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'atau',
                          style: AppFonts.sans(
                            size: 11,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                      const Expanded(child: Divider(color: Color(0xFFE5E7EB))),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: TextButton.icon(
                      key: const Key('login-explore'),
                      onPressed: widget.onExplore,
                      style: TextButton.styleFrom(
                        backgroundColor: const Color(0xFFF8F9FA),
                        foregroundColor: AppColors.ink,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: Color(0xFFE5E7EB)),
                        ),
                      ),
                      icon: const Icon(Icons.menu_book_outlined, size: 16),
                      label: Text(
                        'Jelajahi Buku Demo',
                        style: AppFonts.sans(size: 12, weight: FontWeight.w500),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'Keeppage hanya meminta akses drive.file: file yang kamu pilih atau dibuat aplikasi ini. Tidak ada akses ke seluruh Drive-mu.',
                    textAlign: TextAlign.center,
                    style: AppFonts.sans(
                      size: 11,
                      color: AppColors.subtle,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const LegalLinks(center: true),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
