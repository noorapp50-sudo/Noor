import 'dart:math';
import 'package:flutter/material.dart';
import 'theme.dart';
import 'audio_service.dart';
import 'pages/reciters.dart';

/// Full-screen player, rebuilt: a themed cover plate, a real seek bar, and
/// controls sized for a thumb. Every colour comes from the theme, so the same
/// screen works in light, green and dark.
class NowPlayingPage extends StatefulWidget {
  const NowPlayingPage({super.key});
  @override
  State<NowPlayingPage> createState() => _NowPlayingPageState();
}

class _NowPlayingPageState extends State<NowPlayingPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2600))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  static String _t(Duration d) {
    final s = d.inSeconds;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  static String _ar(int n) => '$n'.split('').map((c) {
        const d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
        final i = int.tryParse(c);
        return i == null ? c : d[i];
      }).join();

  @override
  Widget build(BuildContext context) {
    final a = NoorAudio.instance;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: NoorColors.bg,
        body: SafeArea(
          child: AnimatedBuilder(
            animation: Listenable.merge([a, _breath]),
            builder: (context, _) {
              final prog = a.duration.inMilliseconds > 0
                  ? (a.position.inMilliseconds / a.duration.inMilliseconds)
                      .clamp(0.0, 1.0)
                  : 0.0;
              final has = a.surahNum != null;
              final glow = a.isPlaying ? 0.10 + 0.10 * _breath.value : 0.06;
              return LayoutBuilder(builder: (ctx, box) {
                final art = min(min(box.maxWidth - 88, box.maxHeight * 0.40), 300.0);
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _header(context),
                        SizedBox(height: max(10, box.maxHeight * 0.02)),
                        SizedBox(
                          width: art,
                          height: art,
                          child: _Cover(
                            number: has ? _ar(a.surahNum!) : null,
                            playing: a.isPlaying,
                            glow: glow,
                          ),
                        ),
                        SizedBox(height: max(18, box.maxHeight * 0.035)),
                        Text(has ? 'سورة ${a.surahName}' : 'لم تختر سورة بعد',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 30,
                                height: 1.35,
                                fontWeight: FontWeight.bold,
                                color: NoorColors.fg)),
                        const SizedBox(height: 4),
                        Text(has ? a.reciterName : 'اختر قارئا وسورة للبدء',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontFamily: 'Tajawal',
                                fontSize: 14.5,
                                color: NoorColors.mutedFg)),
                        SizedBox(height: max(14, box.maxHeight * 0.03)),
                        _progress(context, a, prog, has),
                        SizedBox(height: max(6, box.maxHeight * 0.015)),
                        _controls(context, a, has),
                        SizedBox(height: max(12, box.maxHeight * 0.025)),
                        _chips(context, a),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                );
              });
            },
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.keyboard_arrow_down_rounded,
                color: NoorColors.fg, size: 30),
            onPressed: () => Navigator.maybePop(context),
          ),
          Expanded(
            child: Text('يتم التشغيل الآن',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 12.5,
                    letterSpacing: 2,
                    color: NoorColors.mutedFg)),
          ),
          IconButton(
            icon: Icon(Icons.format_list_bulleted_rounded,
                color: NoorColors.fg, size: 22),
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const RecitersPage())),
          ),
        ],
      ),
    );
  }

  Widget _progress(BuildContext context, NoorAudio a, double prog, bool has) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 26),
      child: Column(
        children: [
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              activeTrackColor: NoorColors.accent,
              inactiveTrackColor: NoorColors.border,
              thumbColor: NoorColors.accent,
              overlayColor: NoorColors.accent.withValues(alpha: 0.12),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
              trackShape: const RoundedRectSliderTrackShape(),
            ),
            child: Slider(
              value: prog,
              onChanged: has ? a.seekFraction : null,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                Text(_t(a.position),
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 12.5,
                        color: NoorColors.mutedFg)),
                const Spacer(),
                Text(_t(a.duration),
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 12.5,
                        color: NoorColors.mutedFg)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _controls(BuildContext context, NoorAudio a, bool has) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _sideBtn(Icons.skip_previous_rounded, has ? a.seekPrev : null),
        const SizedBox(width: 26),
        GestureDetector(
          onTap: has ? a.togglePlay : null,
          child: Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [NoorColors.accent, NoorColors.accentDeep],
              ),
              boxShadow: [
                BoxShadow(
                    color: NoorColors.accent.withValues(alpha: 0.34),
                    blurRadius: 26,
                    offset: const Offset(0, 10)),
              ],
            ),
            child: a.isLoading
                ? Padding(
                    padding: const EdgeInsets.all(26),
                    child: CircularProgressIndicator(
                        strokeWidth: 3, color: NoorColors.onAccent))
                : Icon(
                    a.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 46,
                    color: NoorColors.onAccent,
                  ),
          ),
        ),
        const SizedBox(width: 26),
        _sideBtn(Icons.skip_next_rounded, has ? a.seekNext : null),
      ],
    );
  }

  Widget _sideBtn(IconData icon, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: NoorColors.card,
          border: Border.all(color: NoorColors.border),
        ),
        child: Icon(icon,
            size: 28,
            color: onTap == null
                ? NoorColors.mutedFg
                : NoorColors.fg.withValues(alpha: 0.85)),
      ),
    );
  }

  Widget _chips(BuildContext context, NoorAudio a) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _chip(
          icon: Icons.repeat_rounded,
          label: 'التشغيل التلقائي',
          on: a.autoPlay,
          onTap: a.toggleAutoPlay,
        ),
        const SizedBox(width: 10),
        _chip(
          icon: Icons.queue_music_rounded,
          label: 'القراء',
          on: false,
          onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const RecitersPage())),
        ),
      ],
    );
  }

  Widget _chip(
      {required IconData icon,
      required String label,
      required bool on,
      required VoidCallback onTap}) {
    final c = on ? NoorColors.accent : NoorColors.mutedFg;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: on ? NoorColors.accent.withValues(alpha: 0.14) : NoorColors.card,
          border: Border.all(
              color: on
                  ? NoorColors.accent.withValues(alpha: 0.45)
                  : NoorColors.border),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: c),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(
                  fontFamily: 'Tajawal', fontSize: 12.5, color: c)),
        ]),
      ),
    );
  }
}

/// The cover plate: a soft gradient card, a fine star ornament, and the surah
/// number in a medallion. It breathes while the recitation plays.
class _Cover extends StatelessWidget {
  const _Cover({required this.number, required this.playing, required this.glow});
  final String? number;
  final bool playing;
  final double glow;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            NoorColors.accentSoft.withValues(alpha: 0.30),
            NoorColors.card,
          ],
        ),
        border: Border.all(color: NoorColors.accent.withValues(alpha: 0.20)),
        boxShadow: [
          BoxShadow(
              color: NoorColors.accent.withValues(alpha: glow),
              blurRadius: 44,
              spreadRadius: 2,
              offset: const Offset(0, 18)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: Stack(
          children: [
            Positioned.fill(
                child: CustomPaint(
                    painter: _OrnamentPainter(playing ? 1.0 : 0.0))),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: NoorColors.accent.withValues(alpha: 0.10),
                      border: Border.all(
                          color: NoorColors.accent.withValues(alpha: 0.35)),
                    ),
                    child: Text(number ?? '﷽',
                        style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: number == null ? 34 : 40,
                            height: 1.2,
                            fontWeight: FontWeight.bold,
                            color: NoorColors.accent)),
                  ),
                  const SizedBox(height: 16),
                  Text('نور',
                      style: TextStyle(
                          fontFamily: 'NoorTitle',
                          fontSize: 22,
                          color: NoorColors.mutedFg)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrnamentPainter extends CustomPainter {
  _OrnamentPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.width / 2;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = NoorColors.accent.withValues(alpha: 0.16);

    canvas.drawCircle(c, r * 0.92, line);
    canvas.drawCircle(c, r * 0.80,
        line..color = NoorColors.accent.withValues(alpha: 0.15));

    // sixteen point star, faint
    for (var layer = 0; layer < 2; layer++) {
      final path = Path();
      final R = r * (layer == 0 ? 0.74 : 0.62);
      for (var i = 0; i < 16; i++) {
        final ang = i * pi / 8 + layer * pi / 16;
        final rad = i.isEven ? R : R * 0.78;
        final p = Offset(cos(ang) * rad, sin(ang) * rad) + c;
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      path.close();
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1
            ..color = NoorColors.accent.withValues(alpha: 0.19));
    }

    // tick ring
    for (var i = 0; i < 48; i++) {
      final ang = i * pi / 24;
      final long = i % 4 == 0;
      final p1 = Offset(cos(ang), sin(ang)) * (r * 0.86) + c;
      final p2 = Offset(cos(ang), sin(ang)) * (r * (long ? 0.79 : 0.825)) + c;
      canvas.drawLine(
          p1,
          p2,
          Paint()
            ..strokeWidth = long ? 1.4 : 0.9
            ..color = NoorColors.accent.withValues(alpha: long ? 0.32 : 0.17));
    }
  }

  @override
  bool shouldRepaint(_OrnamentPainter o) => o.t != t;
}
