import 'dart:async';
import 'package:flutter/material.dart';
import '../ui_kit.dart';
import 'package:audioplayers/audioplayers.dart';
import '../character.dart';
import '../character_coach.dart';
import '../theme.dart';
import '../icons.dart';

/// الإذاعات الإسلامية — port of EgyptianRadio.tsx (vintage radio UI).

class _Station {
  final int id;
  final String name, subtitle, freq, icon;
  final List<String> urls;
  const _Station(this.id, this.name, this.subtitle, this.freq, this.icon,
      this.urls);
}

const _stations = <_Station>[
  _Station(1, 'إذاعة القرآن الكريم', 'الإذاعة المصرية', '98.8 FM',
      'radio_quran', [
    'https://stream.radiojar.com/8s5u5tpdtwzuv',
    'https://n01.radiojar.com/8s5u5tpdtwzuv',
    'https://radio.mp3islam.com/listen/quran_radio/radio.mp3',
    'https://n03.radiojar.com/8s5u5tpdtwzuv',
  ]),
  _Station(2, 'ماهر المعيقلي', 'تلاوات خاشعة مؤثرة', '92.4 FM', 'radio_mic', [
    'https://stream.zeno.fm/xqcd0h4fp9zuv',
    'https://n01.radiojar.com/maher',
    'https://stream.zeno.fm/0r0xa792kwzuv',
  ]),
  _Station(3, 'مشاري العفاسي', 'تلاوات وأناشيد إسلامية', '95.1 FM',
      'radio_star', [
    'https://stream.zeno.fm/ud3z16g0hkquv',
    'https://n01.radiojar.com/mishary',
    'https://stream.zeno.fm/4d6rdunvgn8uv',
  ]),
  _Station(4, 'محمد صديق المنشاوي', 'التلاوة الكلاسيكية الأصيلة', '100.6 FM',
      'radio_mosque', [
    'https://radio.mp3islam.com/listen/minshawi/radio.mp3',
    'https://n01.radiojar.com/minshawi',
    'https://stream.zeno.fm/yn60hqkp6yzuv',
  ]),
  _Station(5, 'ياسر الدوسري', 'صوت يخشع له القلب', '103.7 FM', 'radio_moon', [
    'https://radio.mp3islam.com/listen/yaser/radio.mp3',
    'https://n01.radiojar.com/yasser',
    'https://stream.zeno.fm/2uvzm99qf08uv',
  ]),
  _Station(6, 'إذاعة مكة المكرمة', 'بث مباشر من الحرم المكي الشريف', '107.9 FM',
      'radio_kaaba', [
    'https://stream.radiojar.com/0tpy1h0kxtzuv',
    'https://n01.radiojar.com/0tpy1h0kxtzuv',
    'https://edge.mixlr.com/channel/rwumx',
  ]),
];

enum _Status { idle, loading, playing, error }

/// Woodgrain pattern overlay (port of WoodBg, opacity 0.04).
class _WoodPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const tile = 60.0;
    final linePaint = Paint()..color =  NoorColors.accentDeep;
    final knotPaint = Paint()
      ..color =  NoorColors.border
      ..style = PaintingStyle.stroke;
    for (var x = 0.0; x < size.width; x += tile) {
      for (var y = 0.0; y < size.height; y += tile) {
        canvas.save();
        canvas.translate(x, y);
        for (var ly = 5; ly <= 55; ly += 5) {
          linePaint.strokeWidth = ly % 10 == 5 ? 0.4 : 0.8;
          // original: y % 5 === 0 ? 0.8 : 0.4 with y in [5,10,...] → even rows thick
          linePaint.strokeWidth = (ly % 5 == 0 && ly % 10 == 0) ? 0.8 : 0.4;
          final dy = ly % 3 == 0 ? 2.0 : -1.0;
          canvas.drawLine(Offset(0, ly.toDouble()),
              Offset(tile, ly + dy), linePaint..strokeWidth = linePaint.strokeWidth);
        }
        knotPaint.strokeWidth = 0.5;
        canvas.drawOval(
            Rect.fromCenter(
                center: const Offset(30, 30), width: 24, height: 16),
            knotPaint);
        knotPaint.strokeWidth = 0.4;
        canvas.drawOval(
            Rect.fromCenter(
                center: const Offset(30, 30), width: 12, height: 8),
            knotPaint);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Islamic geometric tile overlay (port of IslamicOverlay, opacity 0.035).
class _IslamicPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const tile = 80.0;
    final starPaint = Paint()
      ..color =  NoorColors.accent2
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    final circlePaint = Paint()
      ..color =  NoorColors.accent2
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.4;
    final dotPaint = Paint()
      ..color =  NoorColors.accent2.withValues(alpha: 0.3);
    final star = Path()
      ..moveTo(40, 4)..lineTo(44, 20)..lineTo(60, 16)..lineTo(56, 32)
      ..lineTo(72, 36)..lineTo(56, 40)..lineTo(60, 56)..lineTo(44, 52)
      ..lineTo(40, 68)..lineTo(36, 52)..lineTo(20, 56)..lineTo(24, 40)
      ..lineTo(8, 36)..lineTo(24, 32)..lineTo(20, 16)..lineTo(36, 20)
      ..close();
    for (var x = 0.0; x < size.width; x += tile) {
      for (var y = 0.0; y < size.height; y += tile) {
        canvas.save();
        canvas.translate(x, y);
        canvas.drawPath(star, starPaint);
        canvas.drawCircle(const Offset(40, 40), 8, circlePaint);
        canvas.drawCircle(const Offset(40, 40), 2, dotPaint);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// VFD-style frequency display (port of FrequencyDisplay).
class _FrequencyDisplay extends StatelessWidget {
  final int? activeId;
  final bool isDark;
  const _FrequencyDisplay({required this.activeId, required this.isDark});

  @override
  Widget build(BuildContext context) {
    const freqs = [88, 92, 96, 100, 104, 108];
    final green =
        isDark ? const Color(0xFF4ADE80) : const Color(0xFF22C55E);
    final activePos =
        activeId != null ? ((activeId! - 1) / 5) : null;
    final mono = TextStyle(fontSize: 9, color: green, letterSpacing: 2);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ?  [NoorColors.bg, NoorColors.bg]
              :  [NoorColors.bg, NoorColors.bg],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isDark ?  NoorColors.border :  NoorColors.card,
            width: 2),
        boxShadow:  [
          BoxShadow(
              color: Color(0x99000000),
              offset: Offset(0, 2),
              blurRadius: 8,
              spreadRadius: -4),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                     NoorColors.border.withValues(alpha: 0.06),
                    Colors.transparent,
                  ],
                  radius: 0.9,
                ),
              ),
            ),
          ),
          Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('FM RADIO · قرآن كريم',
                      style: mono.copyWith(
                          fontSize: 9, color: green.withValues(alpha: 0.75))),
                  Text('MHz',
                      style: mono.copyWith(
                          fontSize: 9, color: green.withValues(alpha: 0.5))),
                ],
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 22,
                child: LayoutBuilder(builder: (_, c) {
                  return Stack(
                    children: [
                      Positioned(
                        top: 10,
                        left: 0,
                        right: 0,
                        child: Container(
                          height: 1,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [
                              Colors.transparent,
                               NoorColors.border,
                              green.withValues(alpha: 0.33),
                               NoorColors.border,
                              Colors.transparent,
                            ]),
                          ),
                        ),
                      ),
                      for (var i = 0; i < freqs.length; i++)
                        Positioned(
                          left: c.maxWidth * (i / 5) - 12,
                          top: 0,
                          width: 24,
                          child: Column(
                            children: [
                              Container(
                                  width: 1,
                                  height: 6,
                                  color:  NoorColors.border
                                      .withValues(alpha: 0.7)),
                              const SizedBox(height: 2),
                              Text('${freqs[i]}',
                                  style: mono.copyWith(
                                      fontSize: 7,
                                      letterSpacing: 0,
                                      color:
                                          green.withValues(alpha: 0.45))),
                            ],
                          ),
                        ),
                      if (activePos != null)
                        Positioned(
                          left: c.maxWidth * activePos - 1,
                          top: 0,
                          bottom: 0,
                          child: Container(
                            width: 2,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B),
                              borderRadius: BorderRadius.circular(1),
                              boxShadow:  [
                                BoxShadow(
                                    color: Color(0xFFF59E0B), blurRadius: 4)
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                }),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: activeId != null
                          ?  Color(0xFF4ADE80)
                          :  NoorColors.secondary,
                      boxShadow: activeId != null
                          ?  [
                              BoxShadow(
                                  color: Color(0xFF4ADE80), blurRadius: 6)
                            ]
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    activeId != null
                        ? 'ON AIR · بث مباشر'
                        : 'STANDBY · في الانتظار',
                    style: mono.copyWith(
                        fontSize: 8,
                        letterSpacing: 1,
                        color: activeId != null
                            ?  Color(0xFF4ADE80)
                            :  NoorColors.border),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Animated EQ bars shown while a station plays.
class _AnalogEq extends StatefulWidget {
  const _AnalogEq();
  @override
  State<_AnalogEq> createState() => _AnalogEqState();
}

class _AnalogEqState extends State<_AnalogEq>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 440))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 1; i <= 5; i++)
            AnimatedBuilder(
              animation: _c,
              builder: (_, __) {
                final phase = ((_c.value + i * 0.17) % 1.0);
                final h = 6.0 + (10 + (i % 3) * 6) * phase;
                return Container(
                  width: 3,
                  height: h,
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Color(0xFFF59E0B), Color(0xFFFCD34D)]),
                    borderRadius: BorderRadius.circular(1),
                    boxShadow: [
                      BoxShadow(
                          color: const Color(0xFFF59E0B)
                              .withValues(alpha: 0.6),
                          blurRadius: 3)
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

/// Spinning vinyl disc (port of VinylDisc).
class _VinylDisc extends StatefulWidget {
  final bool spinning;
  const _VinylDisc({required this.spinning});
  @override
  State<_VinylDisc> createState() => _VinylDiscState();
}

class _VinylDiscState extends State<_VinylDisc>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 3));

  @override
  void didUpdateWidget(covariant _VinylDisc oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.spinning) {
      _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disc = SizedBox(
      width: 48,
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient:  LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [NoorColors.bgA, NoorColors.panel2]),
              border: Border.all(color:  NoorColors.panel2),
            ),
          ),
          for (final inset in [10.0, 6.0, 2.0])
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.all(inset),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color:  NoorColors.mutedFg
                            .withValues(alpha: 0.12)),
                  ),
                ),
              ),
            ),
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient:  LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [NoorColors.border, NoorColors.border]),
              border: Border.all(
                  color:  NoorColors.mutedFg.withValues(alpha: 0.3)),
            ),
            alignment: Alignment.center,
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color:  NoorColors.bgA,
                border: Border.all(color:  NoorColors.panel2),
              ),
            ),
          ),
        ],
      ),
    );
    if (!widget.spinning) return disc;
    return RotationTransition(turns: _c, child: disc);
  }
}

/// Vintage round play/stop button (port of VintageBtn).
class _VintageBtn extends StatelessWidget {
  final _Status? status; // null = inactive
  const _VintageBtn({required this.status});

  @override
  Widget build(BuildContext context) {
    final isActive = status != null;
    Widget child;
    switch (status) {
      case _Status.loading:
        child =  SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: Color(0xFFFCD34D)));
      case _Status.error:
        child =  Icon(Icons.refresh, size: 16, color: Color(0xFFFCD34D));
      case _Status.playing:
        child =  Icon(Icons.pause, size: 16, color: Color(0xFFFCD34D));
      default:
        child =  Padding(
            padding: EdgeInsets.only(left: 2),
            child:
                Icon(Icons.play_arrow, size: 16, color: Color(0xFFFCD34D)));
    }
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.3, -0.3),
          colors: isActive
              ?  [NoorColors.border, NoorColors.panel2]
              :  [NoorColors.accent2, NoorColors.border],
        ),
        border: Border.all(
            color: isActive
                ?  NoorColors.panel2
                :  NoorColors.border),
        boxShadow: isActive
            ?  [
                BoxShadow(
                    color: Color(0x80000000),
                    offset: Offset(2, 2),
                    blurRadius: 6,
                    spreadRadius: -3),
              ]
            :  [
                BoxShadow(
                    color: Color(0x66000000),
                    offset: Offset(3, 3),
                    blurRadius: 8),
              ],
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}

class RadioPage extends StatefulWidget {
  const RadioPage({super.key});
  @override
  State<RadioPage> createState() => _RadioPageState();
}

class _RadioPageState extends State<RadioPage> {

  /// The pale gold is a fill, not an ink: on the light themes the deep gold
  /// carries the same role so labels and glyphs stay legible.
  Color get _goldInk =>
      context.isDark ? NoorColors.accentSoft : NoorColors.accentDeep;
  final _player = AudioPlayer();
  StreamSubscription<PlayerState>? _sub;
  int? _activeId;
  _Status _status = _Status.idle;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _sub = _player.onPlayerStateChanged.listen((s) {
      if (!mounted) return;
      if (s == PlayerState.playing) {
        setState(() => _status = _Status.playing);
        CharacterController.instance.rest();
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _playStation(_Station s, int idx) async {
    if (_disposed) return;
    if (idx >= s.urls.length) {
      if (mounted) {
        setState(() => _status = _Status.error);
        CharacterController.instance.show(CharacterState.netError);
      }
      return;
    }
    if (mounted) {
      setState(() => _status = _Status.loading);
      // Only a stream that takes its time earns the line; a quick connect
      // never shows it.
      Future.delayed(const Duration(seconds: 4), () {
        if (mounted && _status == _Status.loading) {
          CharacterController.instance.show(CharacterState.loadingSlow);
        }
      });
    }
    try {
      await _player.play(UrlSource(s.urls[idx]));
    } catch (_) {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (_disposed || _activeId != s.id || !mounted) return;
      await _playStation(s, idx + 1);
    }
  }

  Future<void> _toggle(_Station s) async {
    if (_activeId == s.id) {
      if (_status == _Status.playing || _status == _Status.loading) {
        await _player.stop();
        setState(() {
          _status = _Status.idle;
          _activeId = null;
        });
      } else {
        await _playStation(s, 0);
      }
      return;
    }
    setState(() => _activeId = s.id);
    await _player.stop();
    await _playStation(s, 0);
  }

  @override
  Widget build(BuildContext context) {
    _Station? active;
    for (final st in _stations) {
      if (st.id == _activeId) active = st;
    }
    final playing = _status == _Status.playing;
    final statusText = active == null
        ? 'اضغط أي محطة للبدء'
        : _status == _Status.loading
            ? 'جارٍ الاتصال بالبث...'
            : _status == _Status.error
                ? 'تعذّر الاتصال، جرّب محطة أخرى'
                : 'بث مباشر الآن';
    return Scaffold(
      backgroundColor: noorPhotoBg( NoorColors.bgA),
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: CharacterLine(title: 'الإذاعة'),
          ),
          NoorHero(
            title: 'الإذاعات الإسلامية',
            subtitle: 'استمع واخشع',
            icon: Icons.radio_rounded,
            chips: const ['٦ محطات', 'بث على مدار الساعة'],
            onBack: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
              children: [
                // now playing panel
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: noorCardDeco(active: true, radius: 28),
                  child: Row(children: [
                    Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient:  LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [NoorColors.accentSoft, NoorColors.accent]),
                        boxShadow:  [
                          BoxShadow(color: NoorColors.accent.withValues(alpha: 0.4), blurRadius: 16)
                        ],
                      ),
                      child: Icon(
                          playing ? Icons.graphic_eq_rounded : Icons.radio_rounded,
                          size: 30,
                          color:  NoorColors.panel2),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(active?.name ?? 'اختر محطة للاستماع',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:  TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: NoorColors.fg)),
                            const SizedBox(height: 4),
                            Row(children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: playing
                                        ?  Color(0xFF22C55E)
                                        : _status == _Status.error
                                            ?  Color(0xFFEF4444)
                                            :  NoorColors.accentDeep),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(statusText,
                                    style:  TextStyle(
                                        fontFamily: 'Tajawal',
                                        fontSize: 13,
                                        color: _goldInk)),
                              ),
                            ]),
                          ]),
                    ),
                    if (playing) const _AnalogEq(),
                  ]),
                ),
                const SizedBox(height: 18),
                for (final st in _stations) ...[
                  Builder(builder: (_) {
                    final isActive = _activeId == st.id;
                    final isPlaying = isActive && _status == _Status.playing;
                    final isLoading = isActive && _status == _Status.loading;
                    return GestureDetector(
                      onTap: () => _toggle(st),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: noorCardDeco(active: isActive, radius: 22),
                        child: Row(children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: isActive
                                  ?  LinearGradient(colors: [
                                      NoorColors.accentSoft,
                                      NoorColors.accent
                                    ])
                                  :  LinearGradient(colors: [
                                      context.isDark
                                          ? NoorColors.border
                                          : NoorColors.accentDeep
                                              .withValues(alpha: 0.16),
                                      NoorColors.panel2
                                    ]),
                              border: Border.all(
                                  color:  NoorColors.accentSoft.withValues(alpha: 0.5), width: 1.2),
                            ),
                            child: isLoading
                                ?  Padding(
                                    padding: EdgeInsets.all(16),
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: NoorColors.onAccent))
                                : Icon(
                                    isPlaying
                                        ? Icons.stop_rounded
                                        : Icons.play_arrow_rounded,
                                    size: 30,
                                    color: isActive
                                        ? (context.isDark
                                            ? NoorColors.panel2
                                            : const Color(0xFF2A1A08))
                                        :  _goldInk),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(st.name,
                                      style: TextStyle(
                                          fontFamily: 'Tajawal',
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w800,
                                          color: isActive
                                              ? _goldInk
                                              :  NoorColors.fg)),
                                  const SizedBox(height: 3),
                                  Text(st.subtitle,
                                      style:  TextStyle(
                                          fontFamily: 'Tajawal',
                                          fontSize: 13,
                                          color: _goldInk)),
                                ]),
                          ),
                          if (isPlaying) const _AnalogEq(),
                        ]),
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ]),
      ),
    );
  }
}
