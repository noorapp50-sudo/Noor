import 'dart:async';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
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
    final linePaint = Paint()..color = const Color(0xFF8B5E2A);
    final knotPaint = Paint()
      ..color = const Color(0xFF7A4F1E)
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
      ..color = const Color(0xFFC8991A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    final circlePaint = Paint()
      ..color = const Color(0xFFC8991A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.4;
    final dotPaint = Paint()
      ..color = const Color(0xFFC8991A).withValues(alpha: 0.3);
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
              ? const [Color(0xFF0A1F0A), Color(0xFF0D2A0D)]
              : const [Color(0xFF0D2A0D), Color(0xFF0A1F0A)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isDark ? const Color(0xFF2A4A1A) : const Color(0xFF1A3A10),
            width: 2),
        boxShadow: const [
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
                    const Color(0xFF50C850).withValues(alpha: 0.06),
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
                              const Color(0xFF2A5A2A),
                              green.withValues(alpha: 0.33),
                              const Color(0xFF2A5A2A),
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
                                  color: const Color(0xFF3A7A3A)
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
                              boxShadow: const [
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
                          ? const Color(0xFF4ADE80)
                          : const Color(0xFF1A4A1A),
                      boxShadow: activeId != null
                          ? const [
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
                            ? const Color(0xFF4ADE80)
                            : const Color(0xFF2A4A2A)),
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
              gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1A0A00), Color(0xFF2D1500)]),
              border: Border.all(color: const Color(0xFF4A2A00)),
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
                        color: const Color(0xFFFFC864)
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
              gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF8B4513), Color(0xFFD2691E)]),
              border: Border.all(
                  color: const Color(0xFFFFC864).withValues(alpha: 0.3)),
            ),
            alignment: Alignment.center,
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF1A0A00),
                border: Border.all(color: const Color(0xFF4A2A00)),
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
        child = const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: Color(0xFFFCD34D)));
      case _Status.error:
        child = const Icon(Icons.refresh, size: 16, color: Color(0xFFFCD34D));
      case _Status.playing:
        child = const Icon(Icons.pause, size: 16, color: Color(0xFFFCD34D));
      default:
        child = const Padding(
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
              ? const [Color(0xFF8B4513), Color(0xFF5C2C00)]
              : const [Color(0xFFC8860A), Color(0xFF8B5E00)],
        ),
        border: Border.all(
            color: isActive
                ? const Color(0xFF3A1A00)
                : const Color(0xFF6B4500)),
        boxShadow: isActive
            ? const [
                BoxShadow(
                    color: Color(0x80000000),
                    offset: Offset(2, 2),
                    blurRadius: 6,
                    spreadRadius: -3),
              ]
            : const [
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
      if (mounted) setState(() => _status = _Status.error);
      return;
    }
    if (mounted) setState(() => _status = _Status.loading);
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
    final isDark = context.isDark;
    final pageBg = isDark
        ? const [Color(0xFF2C1A06), Color(0xFF1A0D02), Color(0xFF0F0800)]
        : const [Color(0xFFFAF4E4), Color(0xFFF5EDD5), const Color(0xFFEDE2C4)];

    Color cardBorder(bool active) => isDark
        ? Color(0xFFC8991A).withValues(alpha: active ? 0.5 : 0.15)
        : Color(0xFFC19A6B).withValues(alpha: active ? 0.7 : 0.3);
    Color nameColor(bool active) => isDark
        ? (active ? const Color(0xFFE8C060) : const Color(0xFFC8991A))
        : (active ? const Color(0xFF8B6340) : const Color(0xFF6B4A20));
    Color subColor(bool active) => isDark
        ? (active ? const Color(0xFFA08040) : const Color(0xFF5A4020))
        : (active ? const Color(0xFF7A5A30) : const Color(0xFF9A7A50));
    final freqColor =
        isDark ? const Color(0xFF6B4500) : const Color(0xFFB08050);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: const Alignment(0.3, -1),
            end: const Alignment(-0.3, 1),
            colors: pageBg,
            stops: isDark ? const [0.0, 0.4, 1.0] : const [0.0, 0.5, 1.0],
          ),
        ),
        child: Stack(
          children: [
            Opacity(
                opacity: 0.04,
                child: CustomPaint(
                    painter: _WoodPainter(),
                    size: Size.infinite,
                    child: const SizedBox.expand())),
            Opacity(
                opacity: 0.035,
                child: CustomPaint(
                    painter: _IslamicPainter(),
                    size: Size.infinite,
                    child: const SizedBox.expand())),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 512),
                  child: Column(
                    children: [
                      // Top bar: back + brand plate
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: () => Navigator.of(context).maybePop(),
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isDark
                                      ? const Color(0xFFC8991A)
                                          .withValues(alpha: 0.15)
                                      : const Color(0xFFC19A6B)
                                          .withValues(alpha: 0.12),
                                  border: Border.all(
                                      color: isDark
                                          ? const Color(0xFFC8991A)
                                              .withValues(alpha: 0.3)
                                          : const Color(0xFFC19A6B)
                                              .withValues(alpha: 0.35)),
                                ),
                                child: Icon(Icons.arrow_back,
                                    size: 20,
                                    color: isDark
                                        ? const Color(0xFFC8991A)
                                        : const Color(0xFF8B6340)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: isDark
                                        ? const [
                                            Color(0xFF2A1500),
                                            Color(0xFF1A0D00)
                                          ]
                                        : const [
                                            Color(0xFFFFFFFF),
                                            Color(0xFFEBE6E0)
                                          ],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: isDark
                                          ? const Color(0xFFC8991A)
                                              .withValues(alpha: 0.25)
                                          : const Color(0xFFC19A6B)
                                              .withValues(alpha: 0.35)),
                                  boxShadow: [
                                    BoxShadow(
                                        color: Colors.black.withValues(
                                            alpha: isDark ? 0.4 : 0.08),
                                        offset: const Offset(0, 2),
                                        blurRadius: 8),
                                  ],
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('الإذاعات الإسلامية',
                                            style: TextStyle(
                                                fontFamily: NoorFonts.sans,
                                                fontWeight: FontWeight.w900,
                                                fontSize: 16,
                                                height: 1.2,
                                                color: isDark
                                                    ? const Color(0xFFE8C060)
                                                    : const Color(
                                                        0xFF6B4A20),
                                                shadows: isDark
                                                    ? const [
                                                        Shadow(
                                                            color: Color(
                                                                0x80E8C060),
                                                            blurRadius: 8)
                                                      ]
                                                    : null)),
                                        const SizedBox(height: 2),
                                        Text('ISLAMIC RADIO · استمع واخشع',
                                            style: TextStyle(
                                                fontSize: 10,
                                                letterSpacing: 1,
                                                color: isDark
                                                    ? const Color(0xFF7A6030)
                                                    : const Color(
                                                        0xFF9A7050))),
                                      ],
                                    ),
                                    NoorIcon('radio_speaker',
                                        size: 32,
                                        color: (isDark
                                                ? const Color(0xFFC8991A)
                                                : const Color(0xFF8B6340))
                                            .withValues(alpha: 0.7)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      _FrequencyDisplay(
                          activeId: _activeId, isDark: isDark),
                      // Section label
                      Padding(
                        padding:
                            const EdgeInsets.fromLTRB(20, 0, 20, 8),
                        child: Row(
                          children: [
                            Expanded(
                                child: Container(
                                    height: 1,
                                    decoration: const BoxDecoration(
                                        gradient: LinearGradient(colors: [
                                      Colors.transparent,
                                      Color(0x4DC8991A),
                                    ])))),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12),
                              child: Text('اختر المحطة',
                                  style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 3,
                                      color: isDark
                                          ? const Color(0xFF7A6030)
                                          : const Color(0xFF8B6340))),
                            ),
                            Expanded(
                                child: Container(
                                    height: 1,
                                    decoration: const BoxDecoration(
                                        gradient: LinearGradient(colors: [
                                      Color(0x4DC8991A),
                                      Colors.transparent,
                                    ])))),
                          ],
                        ),
                      ),
                      // Station cards
                      Expanded(
                        child: ListView(
                          padding:
                              const EdgeInsets.fromLTRB(16, 0, 16, 28),
                          children: [
                            for (final s in _stations) ...[
                              Builder(builder: (_) {
                                final isActive = _activeId == s.id;
                                final stStatus =
                                    isActive ? _status : null;
                                final isPlaying = isActive &&
                                    _status == _Status.playing;
                                return GestureDetector(
                                  onTap: () => _toggle(s),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: isDark
                                            ? (isActive
                                                ? const [
                                                    Color(0xFF3A1F00),
                                                    Color(0xFF2A1500),
                                                    Color(0xFF1F0F00)
                                                  ]
                                                : const [
                                                    Color(0xFF2A1500),
                                                    Color(0xFF1E0E00)
                                                  ])
                                            : (isActive
                                                ? const [
                                                    Color(0xFFFFF8E8),
                                                    Color(0xFFFDF2D4)
                                                  ]
                                                : const [
                                                    Color(0xFFFDFBF0),
                                                    Color(0xFFF8F2DC)
                                                  ]),
                                        stops: isDark && isActive
                                            ? const [0.0, 0.5, 1.0]
                                            : null,
                                      ),
                                      borderRadius:
                                          BorderRadius.circular(18),
                                      border: Border.all(
                                          color: cardBorder(isActive)),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                              alpha: isDark
                                                  ? (isActive
                                                      ? 0.5
                                                      : 0.3)
                                                  : (isActive
                                                      ? 0.12
                                                      : 0.07)),
                                          offset: Offset(
                                              0, isActive ? 4 : 2),
                                          blurRadius:
                                              isActive ? 16 : 8,
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      children: [
                                        Padding(
                                          padding:
                                              const EdgeInsets.all(14),
                                          child: Row(
                                            children: [
                                              _VintageBtn(
                                                  status: stStatus),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .start,
                                                  children: [
                                                    Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .end,
                                                      children: [
                                                        if (isPlaying)
                                                          const Padding(
                                                            padding: EdgeInsets
                                                                .only(
                                                                    right:
                                                                        8),
                                                            child:
                                                                _AnalogEq(),
                                                          ),
                                                        Flexible(
                                                          child: Text(
                                                            s.name,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style: TextStyle(
                                                                fontFamily:
                                                                    NoorFonts
                                                                        .sans,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                fontSize:
                                                                    16,
                                                                height:
                                                                    1.2,
                                                                color: nameColor(
                                                                    isActive)),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(
                                                        height: 2),
                                                    Text(s.subtitle,
                                                        style: TextStyle(
                                                            fontFamily:
                                                                NoorFonts
                                                                    .sans,
                                                            fontSize: 12,
                                                            color: subColor(
                                                                    isActive)
                                                                .withValues(
                                                                    alpha:
                                                                        0.9))),
                                                    const SizedBox(
                                                        height: 4),
                                                    Text(s.freq,
                                                        style: TextStyle(
                                                            fontSize: 9,
                                                            letterSpacing:
                                                                1,
                                                            color: freqColor
                                                                .withValues(
                                                                    alpha: isActive
                                                                        ? 0.85
                                                                        : 0.5))),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              _VinylDisc(
                                                  spinning: isPlaying),
                                            ],
                                          ),
                                        ),
                                        if (isActive)
                                          Container(
                                            height: 1,
                                            margin: const EdgeInsets
                                                .fromLTRB(
                                                12, 0, 12, 4),
                                            decoration:
                                                const BoxDecoration(
                                              gradient: LinearGradient(
                                                  colors: [
                                                    Colors.transparent,
                                                    Color(0x66C8991A),
                                                    Colors.transparent,
                                                  ]),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                              const SizedBox(height: 12),
                            ],
                            // Footer
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              children: [
                                Container(
                                    width: 64,
                                    height: 1,
                                    color: const Color(0x33C8991A)),
                                const Padding(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 12),
                                  child: NoorIcon('radio_mosque_sm',
                                      size: 16,
                                      color: Color(0xFF7A6030)),
                                ),
                                Container(
                                    width: 64,
                                    height: 1,
                                    color: const Color(0x33C8991A)),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text('QURAN RADIO · بث مستمر ٢٤/٧',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 10,
                                    letterSpacing: 1,
                                    color: const Color(0xFF5A4020)
                                        .withValues(alpha: 0.6))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
