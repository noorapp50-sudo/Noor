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
                            surahName: has ? a.surahName : '',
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
          LayoutBuilder(builder: (ctx, box) {
            void seek(double dx) {
              final f = 1 - (dx / box.maxWidth).clamp(0.0, 1.0);
              a.seekFraction(f);
            }

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: has ? (d) => seek(d.localPosition.dx) : null,
              onHorizontalDragUpdate:
                  has ? (d) => seek(d.localPosition.dx) : null,
              child: SizedBox(
                height: 30,
                width: double.infinity,
                child: CustomPaint(painter: _SeekPainter(prog)),
              ),
            );
          }),
          Row(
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


/// Grades the plate photo into the page's own palette: warm sepia in light,
/// teal-green in green, warm low-chroma in dark. Desaturate toward luma, then
/// tint, so the tower and the crescent keep their shape and their gold.
List<double> _plateGrade() {
  final id = NoorTheme.current.id;
  final w = id == 'beige' ? 0.72 : (id == 'green' ? 0.58 : 0.84);
  final kr = id == 'beige' ? 1.12 : (id == 'green' ? 0.74 : 1.07);
  final kg = id == 'beige' ? 0.97 : (id == 'green' ? 1.10 : 0.98);
  final kb = id == 'beige' ? 0.76 : (id == 'green' ? 0.95 : 0.88);
  final or = id == 'beige' ? 10.0 : (id == 'green' ? -2.0 : 6.0);
  final og = id == 'beige' ? 3.0 : (id == 'green' ? 2.0 : 1.0);
  final ob = id == 'beige' ? -8.0 : (id == 'green' ? 4.0 : -5.0);
  const lr = 0.2126, lg = 0.7152, lb = 0.0722;
  final inv = 1 - w;
  return <double>[
    kr * (w * lr + inv), kr * (w * lg), kr * (w * lb), 0, or,
    kg * (w * lr), kg * (w * lg + inv), kg * (w * lb), 0, og,
    kb * (w * lr), kb * (w * lg), kb * (w * lb + inv), 0, ob,
    0, 0, 0, 1, 0,
  ];
}

/// The cover plate: a photograph scrimmed in the page colour, with the surah
/// name in a pill over the lower third and the number under it.
class _Cover extends StatelessWidget {
  const _Cover(
      {required this.number, required this.surahName, required this.glow});
  final String? number;
  final String surahName;
  final double glow;

  @override
  Widget build(BuildContext context) {
    final dark = NoorTheme.current.dark;
    final has = number != null;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
              color: NoorColors.accent.withValues(alpha: glow),
              blurRadius: 42,
              spreadRadius: 1,
              offset: const Offset(0, 16)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Stack(fit: StackFit.expand, children: [
          ColorFiltered(
            colorFilter: ColorFilter.matrix(_plateGrade()),
            child: Image.asset('assets/images/bg/bg6.webp',
                fit: BoxFit.cover, alignment: Alignment.topCenter),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  NoorColors.bg.withValues(alpha: dark ? 0.14 : 0.02),
                  NoorColors.bg.withValues(alpha: dark ? 0.70 : 0.38),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                    color: NoorColors.accent.withValues(alpha: 0.45)),
              ),
            ),
          ),
          Align(
            alignment: const Alignment(0, 0.55),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: NoorColors.bg.withValues(alpha: 0.55),
                  border: Border.all(
                      color: NoorColors.accent.withValues(alpha: 0.55)),
                ),
                child: Text(has ? 'سورة $surahName' : 'اختر سورة للبدء',
                    style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 20,
                        height: 1.5,
                        fontWeight: FontWeight.bold,
                        color: NoorColors.fg)),
              ),
              if (has) ...[
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: NoorColors.bg.withValues(alpha: 0.45),
                    border: Border.all(
                        color: NoorColors.accent.withValues(alpha: 0.35)),
                  ),
                  child: Text('$number • مكية',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 11,
                          color: NoorColors.fg)),
                ),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}


/// Seek bar drawn by hand: the track runs edge to edge inside the label inset,
/// fills from the right for Arabic, and the thumb sits at exactly that fraction.
class _SeekPainter extends CustomPainter {
  _SeekPainter(this.prog);
  final double prog;

  @override
  void paint(Canvas canvas, Size s) {
    const h = 4.0;
    final y = s.height / 2;
    final w = s.width;
    final r = Radius.circular(h / 2);
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(0, y - h / 2, w, h), r),
        Paint()..color = NoorColors.border);
    final filled = w * prog.clamp(0.0, 1.0);
    if (filled > 0) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(w - filled, y - h / 2, filled, h), r),
          Paint()..color = NoorColors.accent);
    }
    final tx = w - filled;
    canvas.drawCircle(Offset(tx, y), 7, Paint()..color = NoorColors.accent);
    canvas.drawCircle(
        Offset(tx, y),
        7,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = NoorColors.card);
  }

  @override
  bool shouldRepaint(_SeekPainter o) => o.prog != prog;
}
