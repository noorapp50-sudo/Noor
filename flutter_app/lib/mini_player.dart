import 'dart:math';
import 'package:flutter/material.dart';
import 'theme.dart';
import 'audio_service.dart';
import 'pages/reciters.dart';

/// Global mini player — 1:1 port of MiniPlayer.tsx. Sits above the bottom
/// nav and reflects the app-global NoorAudio service; tapping it opens the
/// Reciters player.
class MiniPlayerBar extends StatelessWidget {
  const MiniPlayerBar({super.key});

  static String _fmtTime(Duration d) {
    final s = d.inSeconds;
    if (s <= 0) return '0:00';
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: NoorAudio.instance,
      builder: (context, _) {
        final audio = NoorAudio.instance;
        if (audio.surahNum == null) return const SizedBox.shrink();
        final progress = audio.duration.inMilliseconds > 0
            ? (audio.position.inMilliseconds / audio.duration.inMilliseconds)
                .clamp(0.0, 1.0)
            : 0.0;
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
          child: GestureDetector(
            onTap: () {
              Navigator.of(context, rootNavigator: true).push(
                  MaterialPageRoute(builder: (_) => const RecitersPage()));
            },
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [NoorColors.bgA, Color(0xFF130E06)],
                ),
                borderRadius: BorderRadius.circular(16),
                border:
                    Border.all(color: const Color(0x4DC19A6B)),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x80000000),
                      blurRadius: 24,
                      offset: Offset(0, 4))
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // RTL progress bar — fills right to left.
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16)),
                    child: SizedBox(
                      height: 2,
                      child: Stack(
                        children: [
                          Container(color: const Color(0x26C19A6B)),
                          Align(
                            alignment: Alignment.centerRight,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              width: MediaQuery.of(context).size.width *
                                  progress,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(colors: [
                                  Color(0xFF8A6A3A),
                                  Color(0xFFC19A6B)
                                ]),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        // Mini Islamic disc icon
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: const Color(0x1FC19A6B),
                            borderRadius: BorderRadius.circular(12),
                            border:
                                Border.all(color: const Color(0x40C19A6B)),
                          ),
                          alignment: Alignment.center,
                          child: CustomPaint(
                            size: const Size(28, 28),
                            painter: _DiscPainter(),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'سورة ${audio.surahName}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFE8D9B8),
                                ),
                              ),
                              Text(
                                audio.reciterName,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 12,
                                  color: Color(0x99C19A6B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _fmtTime(audio.position),
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 12,
                            color: Color(0x80C19A6B),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => audio.togglePlay(),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topRight,
                                end: Alignment.bottomLeft,
                                colors: [
                                  Color(0xFFC19A6B),
                                  Color(0xFF7A5020)
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                    color: Color(0x4DC19A6B),
                                    blurRadius: 8,
                                    offset: Offset(0, 2))
                              ],
                            ),
                            alignment: Alignment.center,
                            child: audio.isLoading
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white))
                                : Icon(
                                    audio.isPlaying
                                        ? Icons.pause
                                        : Icons.play_arrow,
                                    size: 16,
                                    color: Colors.white),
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
      },
    );
  }
}

/// The 8-pointed star disc from MiniPlayer.tsx (40x40 viewBox).
class _DiscPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 40;
    canvas.save();
    canvas.scale(scale);
    const stroke = Color(0xFFC19A6B);
    canvas.drawCircle(
        const Offset(20, 20), 20, Paint()..color = NoorColors.bgA);
    canvas.drawCircle(
        const Offset(20, 20),
        18,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = stroke.withValues(alpha: 0.4));
    final star = Path();
    for (var i = 0; i < 16; i++) {
      final r = i.isEven ? 12.0 : 7.0;
      final a = (i * 22.5 - 90) * pi / 180;
      final x = 20 + r * cos(a), y = 20 + r * sin(a);
      if (i == 0) {
        star.moveTo(x, y);
      } else {
        star.lineTo(x, y);
      }
    }
    star.close();
    canvas.drawPath(
        star, Paint()..color = stroke.withValues(alpha: 0.15));
    canvas.drawPath(
        star,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = stroke.withValues(alpha: 0.7));
    canvas.drawCircle(
        const Offset(20, 20), 6, Paint()..color = stroke.withValues(alpha: 0.2));
    canvas.drawCircle(
        const Offset(20, 20),
        6,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = stroke);
    final tp = TextPainter(
      text: const TextSpan(
        text: 'ق',
        style: TextStyle(
            fontFamily: 'serif', fontSize: 10, color: Color(0xFFD4B483)),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(canvas, Offset(20 - tp.width / 2, 20 - tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DiscPainter old) => false;
}
