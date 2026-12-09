import 'dart:math';
import 'package:flutter/material.dart';
import 'theme.dart';
import 'audio_service.dart';
import 'pages/reciters.dart';

/// Full-screen player: ornate medallion, animated wave, big controls.
class NowPlayingPage extends StatefulWidget {
  const NowPlayingPage({super.key});
  @override
  State<NowPlayingPage> createState() => _NowPlayingPageState();
}

class _NowPlayingPageState extends State<NowPlayingPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 4))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static String _t(Duration d) {
    final s = d.inSeconds;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final gold = NoorColors.accent;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: NoorColors.bgA,
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [NoorColors.bgB, NoorColors.bgA,  NoorColors.bgC],
            ),
          ),
          child: SafeArea(
            child: AnimatedBuilder(
              animation: Listenable.merge([NoorAudio.instance, _c]),
              builder: (context, _) {
                final a = NoorAudio.instance;
                final prog = a.duration.inMilliseconds > 0
                    ? (a.position.inMilliseconds / a.duration.inMilliseconds)
                        .clamp(0.0, 1.0)
                    : 0.0;
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                      child: Row(
                        children: [
                          IconButton(
                              icon:  Icon(Icons.keyboard_arrow_down,
                                  color: gold, size: 32),
                              onPressed: () => Navigator.pop(context)),
                           Expanded(
                              child: Text('يتم التشغيل الآن',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      fontFamily: 'Tajawal',
                                      color: NoorColors.accent.withValues(alpha: 0.6),
                                      fontSize: 14))),
                          IconButton(
                              icon:  Icon(Icons.people_alt_outlined,
                                  color: gold),
                              onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                      builder: (_) => const RecitersPage()))),
                        ],
                      ),
                    ),
                    const Spacer(flex: 2),
                    SizedBox(
                      width: 280,
                      height: 280,
                      child: CustomPaint(
                          painter: _MedallionPainter(_c.value, a.isPlaying)),
                    ),
                    const SizedBox(height: 28),
                    Text(a.surahNum == null ? '' : 'سورة ${a.surahName}',
                        style:  TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 34,
                            fontWeight: FontWeight.bold,
                            color: NoorColors.mutedFg)),
                    const SizedBox(height: 6),
                    Text(a.reciterName,
                        style:  TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 16,
                            color: NoorColors.accent.withValues(alpha: 0.8))),
                    const SizedBox(height: 24),
                    LayoutBuilder(builder: (ctx, box) {
                      void seek(double dx) {
                        final w = box.maxWidth - 56;
                        final f = 1 - ((dx - 28) / w).clamp(0.0, 1.0);
                        a.seekFraction(f);
                      }
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (d) => seek(d.localPosition.dx),
                        onHorizontalDragUpdate: (d) => seek(d.localPosition.dx),
                        child: SizedBox(
                          height: 64,
                          width: double.infinity,
                          child: CustomPaint(
                              painter: _WavePainter(_c.value, a.isPlaying, prog)),
                        ),
                      );
                    }),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Row(children: [
                        Text(_t(a.position),
                            style:  TextStyle(
                                fontFamily: 'Tajawal', color: gold)),
                        const Spacer(),
                        Text(_t(a.duration),
                            style:  TextStyle(
                                fontFamily: 'Tajawal', color: gold)),
                      ]),
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                            iconSize: 38,
                            color: gold,
                            icon: const Icon(Icons.skip_next_rounded),
                            onPressed: a.seekPrev),
                        const SizedBox(width: 18),
                        GestureDetector(
                          onTap: a.togglePlay,
                          child: Container(
                            width: 76,
                            height: 76,
                            decoration:  BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                  begin: Alignment.topRight,
                                  end: Alignment.bottomLeft,
                                  colors: [NoorColors.accentSoft, NoorColors.border]),
                              boxShadow: [
                                BoxShadow(
                                    color: NoorColors.accent.withValues(alpha: 0.4),
                                    blurRadius: 24,
                                    offset: Offset(0, 6))
                              ],
                            ),
                            child: a.isLoading
                                ?  Padding(
                                    padding: EdgeInsets.all(24),
                                    child: CircularProgressIndicator(
                                        strokeWidth: 3, color: Colors.white))
                                : Icon(
                                    a.isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    size: 44,
                                    color:  NoorColors.bgA),
                          ),
                        ),
                        const SizedBox(width: 18),
                        IconButton(
                            iconSize: 38,
                            color: gold,
                            icon: const Icon(Icons.skip_previous_rounded),
                            onPressed: a.seekNext),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextButton.icon(
                      onPressed: a.toggleAutoPlay,
                      icon: Icon(Icons.repeat_rounded,
                          color: a.autoPlay ? gold :  NoorColors.accent.withValues(alpha: 0.33),
                          size: 20),
                      label: Text('تشغيل السورة التالية تلقائيا',
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 13,
                              color: a.autoPlay
                                  ? gold
                                  :  NoorColors.accent.withValues(alpha: 0.33))),
                    ),
                    const SizedBox(height: 18),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _MedallionPainter extends CustomPainter {
  final double t;
  final bool playing;
  _MedallionPainter(this.t, this.playing);
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.width / 2;
    // glow
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(colors: [
             NoorColors.accent.withValues(alpha: 0.33),
             Color(0x00C19A6B)
          ]).createShader(Rect.fromCircle(center: c, radius: r)));
    // pulsing rings
    for (var i = 0; i < 3; i++) {
      final k = playing ? ((t + i / 3) % 1.0) : 0.0;
      canvas.drawCircle(
          c,
          r * (0.62 + 0.38 * k),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = Color.fromRGBO(193, 154, 107, playing ? 0.5 * (1 - k) : 0.15));
    }
    // rotating star
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(playing ? t * 2 * pi / 4 : 0);
    for (var layer = 0; layer < 2; layer++) {
      final path = Path();
      final R = r * (layer == 0 ? 0.58 : 0.46);
      for (var i = 0; i < 16; i++) {
        final ang = i * pi / 8 + layer * pi / 8;
        final rad = i.isEven ? R : R * 0.74;
        final p = Offset(cos(ang) * rad, sin(ang) * rad);
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      path.close();
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color =  NoorColors.accent);
    }
    canvas.restore();
    // core disc
    canvas.drawCircle(
        c,
        r * 0.30,
        Paint()
          ..shader =  LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [NoorColors.accentSoft, NoorColors.border])
              .createShader(Rect.fromCircle(center: c, radius: r * 0.3)));
    final tp = TextPainter(
        text:  TextSpan(
            text: 'نور',
            style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 40,
                fontWeight: FontWeight.bold,
                color: NoorColors.bgA)),
        textDirection: TextDirection.rtl)
      ..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_MedallionPainter o) => true;
}

class _WavePainter extends CustomPainter {
  final double t;
  final bool playing;
  final double prog;
  _WavePainter(this.t, this.playing, this.prog);
  @override
  void paint(Canvas canvas, Size s) {
    const n = 52;
    final w = (s.width - 56) / n;
    for (var i = 0; i < n; i++) {
      final x = 28 + i * w + w / 2;
      final amp = playing
          ? (0.25 + 0.75 * (0.5 + 0.5 * sin(t * 2 * pi * 2 + i * 0.55))) *
              (0.4 + 0.6 * (0.5 + 0.5 * sin(i * 0.9 + t * 2 * pi)))
          : 0.18;
      final h = max(4.0, s.height * amp);
      // RTL: progress fills from the right
      final played = (n - 1 - i) / n <= prog;
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(x, s.height / 2), width: w * 0.55, height: h),
              const Radius.circular(3)),
          Paint()
            ..color = played ?  NoorColors.accentSoft :  NoorColors.accent.withValues(alpha: 0.27));
    }
  }

  @override
  bool shouldRepaint(_WavePainter o) => true;
}
