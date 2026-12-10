import 'dart:math';
import 'package:flutter/material.dart';
import 'theme.dart';
import 'ui_kit.dart';
import 'audio_service.dart';
import 'quran_meta.dart';
import 'pages/reciters.dart';

/// Three player styles, each with its own typographic voice and its own layout
/// logic. Studies only: nothing here is wired into the app yet.
class PlayerStudy extends StatefulWidget {
  final int style; // 1 mushaf, 2 kufi, 3 night
  const PlayerStudy({super.key, required this.style});
  @override
  State<PlayerStudy> createState() => _PlayerStudyState();
}

class _PlayerStudyState extends State<PlayerStudy> {
  static String _t(Duration d) {
    final s = d.inSeconds;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  static const _ar = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  static String ar(Object v) => '$v'.split('').map((c) {
        final i = int.tryParse(c);
        return i == null ? c : _ar[i];
      }).join();

  @override
  Widget build(BuildContext context) {
    final a = NoorAudio.instance;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: NoorColors.bg,
        body: SafeArea(
          // Live: the screen follows the player, not a frozen seed state.
          child: AnimatedBuilder(
            animation: a,
            builder: (context, _) {
              final prog = a.duration.inMilliseconds > 0
                  ? (a.position.inMilliseconds / a.duration.inMilliseconds)
                      .clamp(0.0, 1.0)
                  : 0.0;
              return widget.style == 1
                  ? _mushaf(a, prog)
                  : widget.style == 2
                      ? _kufi(a, prog)
                      : widget.style == 6
                          ? _final(a, prog)
                          : widget.style == 3
                              ? _night(a, prog)
                              : _overlay(a, prog,
                                  art: widget.style == 4
                                      ? 'assets/images/player/night_sky.webp'
                                      : 'assets/images/player/arabesque_gold.webp',
                                  font: widget.style == 4
                                      ? 'Amiri'
                                      : 'Scheherazade New',
                                  size: widget.style == 4 ? 58 : 62);
            },
          ),
        ),
      ),
    );
  }

  List<double> get _grade {
    final id = NoorTheme.current.images;
    if (id == 'green') {
      return <double>[
        0.44, 0.52, 0.08, 0, 2,
        0.19, 0.76, 0.11, 0, 5,
        0.18, 0.44, 0.40, 0, 0,
        0, 0, 0, 1, 0,
      ];
    }
    if (id == 'brown') {
      return <double>[
        0.60, 0.34, 0.05, 0, 12,
        0.20, 0.74, 0.06, 0, 3,
        0.15, 0.33, 0.33, 0, -12,
        0, 0, 0, 1, 0,
      ];
    }
    return <double>[
      0.50, 0.47, 0.09, 0, 14,
      0.22, 0.69, 0.09, 0, 4,
      0.19, 0.38, 0.29, 0, -8,
      0, 0, 0, 1, 0,
    ];
  }

  Widget _photo({double radius = 22, double? height, double? width}) {
    final dark = NoorTheme.current.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        height: height,
        width: width,
        child: Stack(fit: StackFit.expand, children: [
          ColorFiltered(
            colorFilter: ColorFilter.matrix(_grade),
            child: Image.asset('assets/images/bg/bg6.webp',
                fit: BoxFit.cover, alignment: Alignment.topCenter),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  NoorColors.bg.withValues(alpha: dark ? 0.20 : 0.06),
                  NoorColors.bg.withValues(alpha: dark ? 0.78 : 0.55),
                ],
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _seek(double prog, {double h = 4, void Function(double)? onSeek}) {
    return LayoutBuilder(builder: (ctx, box) {
      final w = box.maxWidth;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: onSeek == null
            ? null
            : (d) => onSeek((1 - d.localPosition.dx / w).clamp(0.0, 1.0)),
        onHorizontalDragUpdate: onSeek == null
            ? null
            : (d) => onSeek((1 - d.localPosition.dx / w).clamp(0.0, 1.0)),
        child: SizedBox(
          height: h,
          width: w,
          child: Stack(clipBehavior: Clip.none, children: [
            // The empty track has to be plainly empty: on the dark themes the
            // old border colour sat too close to the accent, so a bar 11% in
            // read as nearly full against the time under it.
            Container(
              decoration: BoxDecoration(
                  color: NoorColors.fg.withValues(
                      alpha: NoorTheme.current.dark ? 0.13 : 0.16),
                  borderRadius: BorderRadius.circular(h)),
            ),
            Positioned(
              right: 0,
              left: w * (1 - prog),
              top: 0,
              bottom: 0,
              child: Container(
                decoration: BoxDecoration(
                    color: NoorColors.accent,
                    borderRadius: BorderRadius.circular(h)),
              ),
            ),
            if (onSeek != null)
              Positioned(
                right: (w * prog - 5).clamp(0.0, w - 10),
                top: -(10 - h) / 2,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: NoorColors.accent,
                    border: Border.all(color: NoorColors.bg, width: 1.5),
                  ),
                ),
              ),
          ]),
        ),
      );
    });
  }

  // ------------------------------------------------------- 1: mushaf, calligraphic
  Widget _mushaf(NoorAudio a, double prog) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 18),
      child: Column(
        children: [
          Row(children: [
            Icon(Icons.keyboard_arrow_down_rounded,
                size: 28, color: NoorColors.mutedFg),
            const Spacer(),
            Text('يتم التشغيل الآن',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 11,
                    color: NoorColors.mutedFg)),
            const Spacer(),
            Icon(Icons.format_list_bulleted_rounded,
                size: 20, color: NoorColors.mutedFg),
          ]),
          const Spacer(flex: 3),
          _photo(radius: 24, width: 268, height: 268),
          const SizedBox(height: 26),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('سورة',
                  style: TextStyle(
                      fontFamily: 'NoorTitle',
                      fontSize: 34,
                      height: 1.5,
                      color: NoorColors.fg)),
              const SizedBox(width: 14),
              Text(a.surahName,
                  style: TextStyle(
                      fontFamily: 'NoorTitle',
                      fontSize: 34,
                      height: 1.5,
                      color: NoorColors.fg)),
            ],
          ),
          ),
          const SizedBox(height: 2),
          Text(a.reciterName,
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 13,
                  color: NoorColors.mutedFg)),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final t in ['مكية', '${ar(110)} آيات', 'الجزء ${ar(15)}'])
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 5),
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: NoorColors.border),
                ),
                child: Text(t,
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 10.5,
                        color: NoorColors.mutedFg)),
              ),
          ]),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26),
            child: _ornament(),
          ),
          const SizedBox(height: 16),
          Text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: 'AmiriQuran',
                  fontSize: 24,
                  height: 1.9,
                  color: NoorColors.mutedFg)),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26),
            child: _ornament(),
          ),
          const Spacer(),
          _seek(prog, h: 3),
          const SizedBox(height: 7),
          Row(children: [
            Text(_t(a.position),
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 11,
                    color: NoorColors.mutedFg)),
            const Spacer(),
            Text(_t(a.duration),
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 11,
                    color: NoorColors.mutedFg)),
          ]),
          const SizedBox(height: 26),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.skip_previous_rounded,
                size: 30, color: NoorColors.mutedFg),
            const SizedBox(width: 34),
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: NoorColors.accent, width: 1.6),
              ),
              child: Icon(Icons.pause_rounded,
                  size: 34, color: NoorColors.accent),
            ),
            const SizedBox(width: 34),
            Icon(Icons.skip_next_rounded, size: 30, color: NoorColors.mutedFg),
          ]),
          const SizedBox(height: 22),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 34,
              height: 19,
              padding: const EdgeInsets.all(2),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(99),
                color: NoorColors.accent.withValues(alpha: 0.9),
              ),
              child: Container(
                width: 15,
                height: 15,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: NoorColors.onAccent,
                ),
              ),
            ),
            const SizedBox(width: 9),
            Text('التشغيل التلقائي',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 11.5,
                    color: NoorColors.mutedFg)),
          ]),
        ],
      ),
    );
  }

  // ----------------------------------------------------------- 2: kufi, geometric
  Widget _kufi(NoorAudio a, double prog) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Container(
              width: 54,
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: NoorColors.accent.withValues(alpha: 0.14),
                border:
                    Border.all(color: NoorColors.accent.withValues(alpha: 0.45)),
              ),
              child: Text(ar(a.surahNum ?? 0),
                  style: TextStyle(
                      fontFamily: 'NoorDisplay',
                      fontSize: 24,
                      height: 1.35,
                      color: kGold)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text('سورة',
                            style: TextStyle(
                                fontFamily: 'NoorDisplay',
                                fontSize: 26,
                                height: 1.4,
                                fontWeight: FontWeight.w700,
                                color: NoorColors.fg)),
                        const SizedBox(width: 11),
                        Text(a.surahName,
                            style: TextStyle(
                                fontFamily: 'NoorDisplay',
                                fontSize: 26,
                                height: 1.4,
                                fontWeight: FontWeight.w700,
                                color: NoorColors.fg)),
                      ],
                    ),
                  ),
                  Text('${a.reciterName} · مكية',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 11.5,
                          color: NoorColors.mutedFg)),
                ],
              ),
            ),
            Icon(Icons.more_horiz_rounded, color: NoorColors.mutedFg),
          ]),
          const SizedBox(height: 18),
          Expanded(child: _photo(radius: 18)),
          const SizedBox(height: 18),
          // segmented progress: twelve blocks, filled from the right
          SizedBox(
            height: 26,
            child: LayoutBuilder(builder: (ctx, box) {
              const n = 12;
              final gap = 4.0;
              final w = (box.maxWidth - gap * (n - 1)) / n;
              final filled = (prog * n).ceil();
              return Row(
                children: [
                  for (var i = 0; i < n; i++)
                    Container(
                      width: w,
                      height: i < filled ? 22 : 8,
                      margin: EdgeInsets.only(left: i == n - 1 ? 0 : gap),
                      decoration: BoxDecoration(
                        color: i < filled
                            ? NoorColors.accent
                            : NoorColors.border,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                ],
              );
            }),
          ),
          const SizedBox(height: 6),
          Row(children: [
            Text(_t(a.position),
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 11,
                    color: NoorColors.mutedFg)),
            const Spacer(),
            Text(_t(a.duration),
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 11,
                    color: NoorColors.mutedFg)),
          ]),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
            decoration: BoxDecoration(
              color: NoorColors.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: NoorColors.border),
            ),
            child: Row(children: [
              Expanded(
                  child: Center(
                      child: Icon(Icons.skip_next_rounded,
                          size: 26, color: NoorColors.mutedFg))),
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: NoorColors.accent,
                ),
                child: Icon(Icons.pause_rounded,
                    size: 30, color: NoorColors.onAccent),
              ),
              Expanded(
                  child: Center(
                      child: Icon(Icons.skip_previous_rounded,
                          size: 26, color: NoorColors.mutedFg))),
            ]),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Text('التشغيل التلقائي',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 11.5,
                    color: NoorColors.mutedFg)),
            const Spacer(),
            Text('قائمة القراء',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 11.5,
                    color: NoorColors.mutedFg)),
          ]),
        ],
      ),
    );
  }

  // -------------------------------------------------------------- 3: night, over art
  Widget _night(NoorAudio a, double prog) {
    final dark = NoorTheme.current.dark;
    final ink = NoorColors.fg;
    return LayoutBuilder(builder: (ctx, box) {
      final photoH = box.maxHeight * 0.72;
      return Stack(children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: photoH,
          child: Stack(fit: StackFit.expand, children: [
            ColorFiltered(
              colorFilter: ColorFilter.matrix(_grade),
              child: Image.asset('assets/images/bg/bg6.webp',
                  fit: BoxFit.cover, alignment: Alignment.topCenter),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    NoorColors.bg.withValues(alpha: dark ? 0.55 : 0.45),
                    NoorColors.bg.withValues(alpha: 0.0),
                    NoorColors.bg.withValues(alpha: 0.0),
                    NoorColors.bg,
                  ],
                  stops: const [0.0, 0.35, 0.72, 1.0],
                ),
              ),
            ),
          ]),
        ),
        Positioned(
          top: photoH - 30,
          left: 0,
          right: 0,
          bottom: 0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  NoorColors.bg.withValues(alpha: 0.0),
                  NoorColors.bg.withValues(alpha: 0.0),
                  NoorColors.bg,
                ],
                stops: const [0.0, 0.12, 0.22],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(38, 10, 38, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(Icons.keyboard_arrow_down_rounded, size: 28, color: ink),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    color: NoorColors.bg.withValues(alpha: 0.45),
                    border: Border.all(
                        color: NoorColors.accent.withValues(alpha: 0.6)),
                  ),
                  child: Text('مكية · ${ar(a.surahNum ?? 0)}',
                      style: TextStyle(
                          fontFamily: 'Tajawal', fontSize: 10.5, color: ink)),
                ),
              ]),
              const Spacer(),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(a.surahName,
                    style: TextStyle(
                        fontFamily: 'NoorModern',
                        fontSize: 54,
                        height: 1.45,
                        fontWeight: FontWeight.w700,
                        color: ink)),
              ),
              Text(a.reciterName,
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 13,
                      color: NoorColors.mutedFg)),
              const SizedBox(height: 26),
              _seek(prog, h: 4, onSeek: a.seekFraction),
              const SizedBox(height: 6),
              Row(children: [
                Text(_t(a.position),
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 11,
                        color: NoorColors.mutedFg)),
                const Spacer(),
                Text(_t(a.duration),
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 11,
                        color: NoorColors.mutedFg)),
              ]),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _glass(Icons.repeat_rounded),
                  _glass(Icons.skip_next_rounded, size: 28),
                  Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: NoorColors.accent,
                    ),
                    child: Icon(Icons.pause_rounded,
                        size: 36, color: NoorColors.onAccent),
                  ),
                  _glass(Icons.skip_previous_rounded, size: 28),
                  _glass(Icons.queue_music_rounded),
                ],
              ),
            ],
          ),
        ),
      ]);
    });
  }


  List<double> get _gradeFinal {
    return <double>[
      1.06, -0.03, -0.03, 0, -4,
      -0.03, 1.06, -0.03, 0, -4,
      -0.03, -0.03, 1.06, 0, -4,
      0, 0, 0, 1, 0,
    ];
  }

  // ------------------------------------- 6: style 3 base, all Aref Ruqaa,
  // rosette badge. The one he chose.
  Widget _final(NoorAudio a, double prog) {
    final dark = NoorTheme.current.dark;
    final ink = NoorColors.fg;
    final num = a.surahNum ?? 1;
    final meta = num >= 1 && num <= kSurahs.length ? kSurahs[num - 1] : null;
    final ayahs = meta?.ayahs ?? 0;
    final kind = (meta?.revelation ?? '') == 'Meccan' ? 'مكية' : 'مدنية';
    return LayoutBuilder(builder: (ctx, box) {
      final photoH = box.maxHeight * 0.74;
      return Stack(children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: photoH,
          child: Stack(fit: StackFit.expand, children: [
            ColorFiltered(
              colorFilter: ColorFilter.matrix(_gradeFinal),
              child: Image.asset(
                  NoorTheme.current.images == 'beige'
                      ? 'assets/images/player/player_beige.webp'
                      : NoorTheme.current.images == 'green'
                          ? 'assets/images/player/player_green.webp'
                          : 'assets/images/player/player_brown.webp',
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    NoorColors.bg.withValues(alpha: dark ? 0.55 : 0.45),
                    NoorColors.bg.withValues(alpha: 0.0),
                    NoorColors.bg.withValues(alpha: 0.0),
                    NoorColors.bg,
                  ],
                  stops: const [0.0, 0.35, 0.72, 1.0],
                ),
              ),
            ),
          ]),
        ),
        Positioned(
          top: photoH - 30,
          left: 0,
          right: 0,
          bottom: 0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  NoorColors.bg.withValues(alpha: 0.0),
                  NoorColors.bg.withValues(alpha: 0.0),
                  NoorColors.bg,
                ],
                stops: const [0.0, 0.12, 0.22],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(38, 10, 38, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.maybePop(ctx),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 8, 12, 12),
                    child: Icon(Icons.keyboard_arrow_down_rounded,
                        size: 28, color: ink),
                  ),
                ),
                const Spacer(),
                _rosette(kind, ayahs),
              ]),
              Expanded(
                // The name block sits in the bottom-right corner of the
                // artwork, lifted clear of the seek bar. The screen is RTL, so
                // the cross-axis start edge is the right one.
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(a.surahName,
                          maxLines: 1,
                          textAlign: TextAlign.start,
                          style: TextStyle(
                              fontFamily: 'NoorTitle',
                              fontSize: 62,
                              height: 1.42,
                              fontWeight: FontWeight.w700,
                              color: ink)),
                    ),
                    const SizedBox(height: 2),
                    Text(a.reciterName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.start,
                        style: TextStyle(
                            fontFamily: 'NoorTitle',
                            fontSize: 27,
                            height: 1.5,
                            color: NoorColors.fg.withValues(alpha: 0.78))),
                    const SizedBox(height: 36),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              _seek(prog, h: 4),
              const SizedBox(height: 6),
              Row(children: [
                Text(_t(a.position),
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 11,
                        color: NoorColors.mutedFg)),
                const Spacer(),
                Text(_t(a.duration),
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 11,
                        color: NoorColors.mutedFg)),
              ]),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _glass(Icons.repeat_rounded,
                      onTap: a.toggleAutoPlay, active: a.autoPlay),
                  _glass(Icons.skip_next_rounded,
                      size: 28,
                      onTap: (a.surahNum ?? 1) < 114 ? () => a.seekNext() : null),
                  GestureDetector(
                    onTap: a.surahNum != null ? a.togglePlay : null,
                    child: Container(
                      width: 74,
                      height: 74,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: NoorColors.accent,
                      ),
                      child: a.isLoading
                          ? Padding(
                              padding: const EdgeInsets.all(23),
                              child: CircularProgressIndicator(
                                  strokeWidth: 3, color: NoorColors.onAccent),
                            )
                          : Icon(
                              a.isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              size: 36,
                              color: NoorColors.onAccent),
                    ),
                  ),
                  _glass(Icons.skip_previous_rounded,
                      size: 28, onTap: (a.surahNum ?? 1) > 1 ? () => a.seekPrev() : null),
                  _glass(Icons.queue_music_rounded,
                      onTap: () => Navigator.of(ctx).push(MaterialPageRoute(
                          builder: (_) => const RecitersPage()))),
                ],
              ),
            ],
          ),
        ),
      ]);
    });
  }

  Widget _rosette(String kind, int ayahs) {
    final id = NoorTheme.current.images;
    final gold = id == 'beige';
    final fillTop = gold
        ? const Color(0xFF6E4E16)
        : id == 'green'
            ? const Color(0xFF14291C)
            : const Color(0xFF1E130A);
    final fillBottom = gold
        ? const Color(0xFF3E2A0A)
        : id == 'green'
            ? const Color(0xFF08120C)
            : const Color(0xFF0C0704);
    final ring = gold ? const Color(0xFFF3E6C8) : const Color(0xFFCFA757);
    final ink = gold ? const Color(0xFFFFFFFF) : const Color(0xFFFBF1DA);
    final word = gold ? const Color(0xFFF9ECCD) : const Color(0xFFE4C88F);
    return SizedBox(
      width: 134,
      height: 134,
      child: CustomPaint(
        painter:
            _StarPainter(fillTop: fillTop, fillBottom: fillBottom, ring: ring),
        child: Padding(
          padding: const EdgeInsets.only(left: 7),
          child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(ar(ayahs),
                    style: TextStyle(
                        fontFamily: 'NoorTitle',
                        fontSize: 41,
                        height: 1.3,
                        fontWeight: FontWeight.w700,
                        color: ink)),
                Text(kind,
                    style: TextStyle(
                        fontFamily: 'NoorTitle',
                        fontSize: 19,
                        height: 1.3,
                        fontWeight: FontWeight.w700,
                        color: word)),
              ]),
        ),
      ),
    );
  }

  // ------------------------------------- 4/5: name inside the picture
  Widget _overlay(NoorAudio a, double prog,
      {required String art, required String font, required double size}) {
    const ink = Color(0xFFF3EADA);
    return LayoutBuilder(builder: (ctx, box) {
      final photoH = box.maxHeight * 0.78;
      return Column(children: [
        SizedBox(
          height: photoH,
          width: double.infinity,
          child: Stack(fit: StackFit.expand, children: [
            Image.asset(art, fit: BoxFit.cover, alignment: Alignment.topCenter),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xCC0A0E14),
                    const Color(0x260A0E14),
                    const Color(0x8C0A0E14),
                    const Color(0xEE0A0E14),
                    const Color(0xFA0A0E14),
                  ],
                  stops: const [0.0, 0.18, 0.45, 0.70, 1.0],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(38, 12, 38, 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(Icons.keyboard_arrow_down_rounded,
                        size: 28, color: ink),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(99),
                        color: const Color(0x660A0E14),
                        border: Border.all(
                            color: const Color(0x99C9A24A)),
                      ),
                      child: Text('مكية · ${ar(a.surahNum ?? 0)}',
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 10.5,
                              color: ink)),
                    ),
                  ]),
                  const Spacer(),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(a.surahName,
                        style: TextStyle(
                            fontFamily: font,
                            fontSize: size,
                            height: 1.5,
                            fontWeight: FontWeight.w700,
                            color: ink,
                            shadows: const [
                              Shadow(
                                  color: Color(0x66000000),
                                  blurRadius: 18,
                                  offset: Offset(0, 3)),
                            ])),
                  ),
                  const SizedBox(height: 4),
                  Text(a.reciterName,
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 12.5,
                          color: ink.withValues(alpha: 0.85))),
                ],
              ),
            ),
          ]),
        ),
        Expanded(
          child: Container(
            color: NoorColors.bg,
            padding: const EdgeInsets.fromLTRB(38, 18, 38, 22),
            child: Column(children: [
              _seek(prog, h: 4),
              const SizedBox(height: 6),
              Row(children: [
                Text(_t(a.position),
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 11,
                        color: NoorColors.mutedFg)),
                const Spacer(),
                Text(_t(a.duration),
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 11,
                        color: NoorColors.mutedFg)),
              ]),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _glass(Icons.repeat_rounded),
                  _glass(Icons.skip_next_rounded, size: 28),
                  Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: NoorColors.accent,
                    ),
                    child: Icon(Icons.pause_rounded,
                        size: 36, color: NoorColors.onAccent),
                  ),
                  _glass(Icons.skip_previous_rounded, size: 28),
                  _glass(Icons.queue_music_rounded),
                ],
              ),
            ]),
          ),
        ),
      ]);
    });
  }

  Widget _ornament() {
    return Row(children: [
      Expanded(
        child: Container(
            height: 1,
            color: NoorColors.accent.withValues(alpha: 0.55)),
      ),
      const SizedBox(width: 8),
      Transform.rotate(
        angle: pi / 4,
        child: Container(
          width: 6,
          height: 6,
          color: NoorColors.accent.withValues(alpha: 0.75),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Container(
            height: 1,
            color: NoorColors.accent.withValues(alpha: 0.55)),
      ),
    ]);
  }

  Widget _glass(IconData icon,
      {double size = 22, VoidCallback? onTap, bool active = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active
              ? NoorColors.accent.withValues(alpha: 0.16)
              : NoorColors.card,
          border: Border.all(
              color: active ? NoorColors.accent : NoorColors.border),
        ),
        child: Icon(icon,
            size: size,
            color: onTap == null
                ? NoorColors.mutedFg.withValues(alpha: 0.45)
                : active
                    ? NoorColors.accent
                    : NoorColors.fg.withValues(alpha: 0.75)),
      ),
    );
  }
}


class _StarPainter extends CustomPainter {
  final Color fillTop, fillBottom, ring;
  const _StarPainter({
    required this.fillTop,
    required this.fillBottom,
    required this.ring,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final a = pi / 8 * i - pi / 2;
      final rr = i.isEven ? r : r * 0.74;
      final p = Offset(c.dx + rr * cos(a), c.dy + rr * sin(a));
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [fillTop, fillBottom],
          ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)));
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = ring);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
