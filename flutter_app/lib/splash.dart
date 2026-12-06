import 'dart:async';
import 'package:flutter/material.dart';

/// Splash screen — 1:1 port of SplashScreen.tsx:
/// dark dome photo with slow zoom, golden divider + basmala in Amiri,
/// then app tagline; exits after ~5.3s with a fade.
class SplashScreen extends StatefulWidget {
  final VoidCallback onDone;
  const SplashScreen({super.key, required this.onDone});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  int _phase = 0; // 0 enter, 1 text, 2 full, 3 out
  late final AnimationController _zoom;
  final List<Timer> _timers = [];

  @override
  void initState() {
    super.initState();
    _zoom = AnimationController(vsync: this, duration: const Duration(seconds: 6));
    _zoom.value = 0.0;
    _zoom.forward();
    _timers.addAll([
      Timer(const Duration(milliseconds: 900), () => setState(() => _phase = 1)),
      Timer(const Duration(milliseconds: 1800), () => setState(() => _phase = 2)),
      Timer(const Duration(milliseconds: 4600), () => setState(() => _phase = 3)),
      Timer(const Duration(milliseconds: 5300), widget.onDone),
    ]);
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _zoom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showText = _phase == 1 || _phase == 2;
    final showTagline = _phase == 2;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 750),
      opacity: _phase == 3 ? 0 : 1,
      child: Container(
        color: const Color(0xFF060810),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Photo with Ken Burns zoom (1.08 -> 1.0)
            AnimatedBuilder(
              animation: _zoom,
              builder: (_, __) {
                final scale = 1.08 - 0.08 * Curves.easeOut.transform(_zoom.value);
                return Transform.scale(
                  scale: scale,
                  child: Image.asset(
                    'assets/images/splash_dome.webp',
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                  ),
                );
              },
            ),
            // Vertical dark fade
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x8C060810),
                    Color(0x00060810),
                    Color(0x00060810),
                    Color(0xB8060810),
                    Color(0xF7060810),
                  ],
                  stops: [0.0, 0.35, 0.40, 0.68, 1.0],
                ),
              ),
            ),
            // Golden ambient glow
            AnimatedOpacity(
              opacity: showTagline ? 0.18 : 0,
              duration: const Duration(seconds: 2),
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, -0.16),
                    radius: 0.65,
                    colors: [Color(0x66C19A6B), Color(0x00C19A6B)],
                  ),
                ),
              ),
            ),
            // Bottom text overlay
            Positioned(
              left: 16,
              right: 16,
              bottom: 64,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Golden divider
                  AnimatedOpacity(
                    opacity: showText ? 1 : 0,
                    duration: const Duration(milliseconds: 700),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 100,
                          height: 1,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(colors: [
                              Color(0xE6C19A6B),
                              Color(0x00C19A6B)
                            ]),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Icon(Icons.star, color: Color(0xFFC19A6B), size: 18),
                        const SizedBox(width: 12),
                        Container(
                          width: 100,
                          height: 1,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(colors: [
                              Color(0x00C19A6B),
                              Color(0xE6C19A6B)
                            ]),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Basmala
                  AnimatedOpacity(
                    opacity: showText ? 1 : 0,
                    duration: const Duration(milliseconds: 900),
                    child: AnimatedSlide(
                      offset: showText ? Offset.zero : const Offset(0, 0.3),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOut,
                      child: const Text(
                        'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 27.2, // 1.7rem
                          height: 1.8,
                          color: Color(0xFFF5E6C8),
                          letterSpacing: 0.05 * 27.2,
                          shadows: [
                            Shadow(color: Color(0xE6C19A6B), blurRadius: 30),
                            Shadow(color: Color(0x73000000), blurRadius: 12, offset: Offset(0, 2)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  AnimatedOpacity(
                    opacity: showTagline ? 0.7 : 0,
                    duration: const Duration(seconds: 1),
                    child: const Text(
                      'رفيقك الإسلامي الشامل',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 11.5, // 0.72rem
                        color: Color(0xE6C19A6B),
                        letterSpacing: 0.26 * 11.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
