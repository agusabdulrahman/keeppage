import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app/theme.dart';

/// Length of every splash motion.
const Duration kSplashMotion = Duration(seconds: 1);

/// Gap between the start of one part and the next.
const int _staggerMs = 150;

/// When the fade-out starts; the logo rests between the entrance and this.
const int _exitMs = 2100;

const int _totalMs = _exitMs + 400;

/// Signature sound: a page turn, then a two-note chime.
const String _soundAsset = 'sounds/splash.wav';

/// Follows the phone's silent switch and leaves other apps' audio playing.
final AudioContext _soundContext = AudioContext(
  android: const AudioContextAndroid(
    usageType: AndroidUsageType.notificationRingtone,
    contentType: AndroidContentType.sonification,
    audioFocus: AndroidAudioFocus.none,
  ),
  iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
);

const Curve _ease = Cubic(.16, 1, .3, 1);
const Curve _spring = Cubic(.34, 1.56, .64, 1);

/// Animated splash (design canvas artboard "0. Splash"), then [child].
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.child});

  final Widget child;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;
    return SplashPage(onDone: () => setState(() => _done = true));
  }
}

class SplashPage extends StatefulWidget {
  /// Tests turn this off: they have no audio plugin.
  static bool soundEnabled = true;

  const SplashPage({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  static const Color _paper = Color(0xFFF8F9FA);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _totalMs),
    // The sequence also sets how long the splash stays, so it keeps its
    // timing when the system asks for less motion.
    animationBehavior: AnimationBehavior.preserve,
  );

  AudioPlayer? _player;

  late final Animation<double> _tile = _part(0, _ease);
  late final Animation<double> _pages = _part(1, _ease);
  late final Animation<double> _shadow = _part(2, Curves.easeOut);
  late final Animation<double> _ribbon = _part(3, _spring);
  late final Animation<double> _word = _part(4, _ease);
  late final Animation<double> _exit = CurvedAnimation(
    parent: _controller,
    curve: const Interval(_exitMs / _totalMs, 1, curve: Curves.easeInOut),
  );

  Animation<double> _part(int order, Curve curve) {
    final start = order * _staggerMs;
    return CurvedAnimation(
      parent: _controller,
      curve: Interval(
        start / _totalMs,
        (start + kSplashMotion.inMilliseconds) / _totalMs,
        curve: curve,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _start();
  }

  /// Waits briefly for the fonts so the wordmark does not swap mid-animation.
  Future<void> _start() async {
    if (AppFonts.useGoogleFonts) {
      try {
        await GoogleFonts.pendingFonts([
          AppFonts.display(italic: true),
          AppFonts.sans(),
        ]).timeout(const Duration(seconds: 1));
      } on Exception catch (e) {
        debugPrint('Splash fonts unavailable: $e');
      }
    }
    if (!mounted) return;
    if (SplashPage.soundEnabled) _playSound();
    await _controller.forward();
    if (mounted) widget.onDone();
  }

  /// Not awaited by the animation: a blocked or failed sound never delays it.
  /// Browsers block audio until the visitor has interacted with the page.
  Future<void> _playSound() async {
    try {
      final player = _player = AudioPlayer();
      if (!kIsWeb) await player.setAudioContext(_soundContext);
      await player.play(AssetSource(_soundAsset));
    } catch (e) {
      debugPrint('Splash sound not played: $e');
    }
  }

  @override
  void dispose() {
    _player?.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    Animation<double> motion(Animation<double> a) =>
        still ? kAlwaysCompleteAnimation : a;

    return Scaffold(
      key: const Key('splash'),
      backgroundColor: _paper,
      body: FadeTransition(
        opacity: still
            ? kAlwaysCompleteAnimation
            : ReverseAnimation(_exit).drive(Tween(begin: 0, end: 1)),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FadeTransition(
                opacity: motion(_tile),
                child: ScaleTransition(
                  scale: motion(_tile).drive(Tween(begin: .8, end: 1)),
                  child: Container(
                    width: 128,
                    height: 128,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x26111827),
                          blurRadius: 15,
                          spreadRadius: -3,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(30),
                      child: CustomPaint(
                        painter: _LogoPainter(
                          pages: motion(_pages),
                          shadow: motion(_shadow),
                          ribbon: motion(_ribbon),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              AnimatedBuilder(
                animation: motion(_word),
                builder: (context, child) {
                  final t = motion(_word).value;
                  return Opacity(
                    opacity: t,
                    child: Transform.translate(
                      offset: Offset(0, 8 * (1 - t)),
                      child: child,
                    ),
                  );
                },
                child: Column(
                  children: [
                    Text(
                      'Keeppage',
                      style: AppFonts.display(
                        size: 44,
                        italic: true,
                        height: 1,
                        color: const Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Ruang baca tenang',
                      style: AppFonts.sans(
                        size: 13,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The app icon on a 100×100 grid, with the moving parts split out.
class _LogoPainter extends CustomPainter {
  _LogoPainter({
    required this.pages,
    required this.shadow,
    required this.ribbon,
  }) : super(repaint: Listenable.merge([pages, shadow, ribbon]));

  final Animation<double> pages;
  final Animation<double> shadow;
  final Animation<double> ribbon;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 100, 100),
      Paint()..color = const Color(0xFF111827),
    );

    final under = Path()
      ..moveTo(19, 38)
      ..quadraticBezierTo(35, 33, 50, 41)
      ..quadraticBezierTo(65, 33, 81, 38)
      ..lineTo(81, 76)
      ..quadraticBezierTo(65, 71, 50, 79)
      ..quadraticBezierTo(35, 71, 19, 76)
      ..close();
    canvas.drawPath(
      under,
      Paint()..color = Colors.white.withValues(alpha: .25 * shadow.value),
    );

    final left = Path()
      ..moveTo(17, 29)
      ..quadraticBezierTo(34, 24, 49, 32)
      ..lineTo(49, 70)
      ..quadraticBezierTo(34, 62, 17, 66)
      ..close();
    final right = Path()
      ..moveTo(51, 32)
      ..quadraticBezierTo(66, 24, 83, 29)
      ..lineTo(83, 66)
      ..quadraticBezierTo(66, 62, 51, 70)
      ..close();
    // Each page unfolds from the spine.
    _scaled(canvas, left, Colors.white, x: 49, sx: pages.value);
    _scaled(canvas, right, const Color(0xFFE5E7EB), x: 51, sx: pages.value);

    final mark = Path()
      ..addPolygon(const [
        Offset(61, 26),
        Offset(71, 26),
        Offset(71, 52),
        Offset(66, 47),
        Offset(61, 52),
      ], true);
    _scaled(canvas, mark, AppColors.emerald, y: 26, sy: ribbon.value);
  }

  void _scaled(
    Canvas canvas,
    Path path,
    Color color, {
    double x = 0,
    double y = 0,
    double sx = 1,
    double sy = 1,
  }) {
    canvas
      ..save()
      ..translate(x, y)
      ..scale(sx, sy)
      ..translate(-x, -y)
      ..drawPath(path, Paint()..color = color)
      ..restore();
  }

  @override
  bool shouldRepaint(_LogoPainter old) =>
      old.pages != pages || old.shadow != shadow || old.ribbon != ribbon;
}
