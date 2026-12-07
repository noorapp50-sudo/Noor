import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../guard_bridge.dart';
import '../app_scope.dart';
import '../hisn_data.dart';
import '../icons.dart';
import '../quran_meta.dart';
import '../theme.dart';

/// المتتبع اليومي — 1:1 port of HomeTracker.tsx.
/// 9 tasks: 5 prayers + morning azkar + evening azkar + quran wird + 500 tasbih.
class HomeTracker extends StatefulWidget {
  const HomeTracker({super.key});

  static const _morningCat = 27;
  static const _eveningCat = 9001;
  static const _tasbihGoal = 500;

  @override
  State<HomeTracker> createState() => _HomeTrackerState();
}

class _HomeTrackerState extends State<HomeTracker> {
  static const _prayers = <(String, String)>[
    ('fajr', 'الفجر'),
    ('dhuhr', 'الظهر'),
    ('asr', 'العصر'),
    ('maghrib', 'المغرب'),
    ('isha', 'العشاء'),
  ];

  String _dateKey = _todayKey();
  Map<String, bool> _prayerDone = {
    for (final p in _prayers) p.$1: false,
  };
  bool _quranWird = false;
  int _morningDone = 0, _eveningDone = 0, _tasbihDaily = 0;
  (int, int)? _bookmark; // (surah, ayah)
  Timer? _rollover;

  static String _todayKey() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _load();
    _rollover = Timer.periodic(const Duration(seconds: 30), (_) {
      final k = _todayKey();
      if (k != _dateKey) {
        _dateKey = k;
        _load();
      }
    });
  }

  @override
  void dispose() {
    _rollover?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('noor_tracker_$_dateKey');
    if (raw != null) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        final pr = (m['prayers'] as Map?)?.cast<String, dynamic>() ?? {};
        _prayerDone = {
          for (final x in _prayers) x.$1: pr[x.$1] == true,
        };
        _quranWird = m['quranWird'] == true;
      } catch (_) {}
    } else {
      _prayerDone = {for (final x in _prayers) x.$1: false};
      _quranWird = false;
    }
    // Azkar progress (shared with the Azkar screen's storage).
    final azraw = p.getString('noor_azkar_$_dateKey');
    if (azraw != null) {
      try {
        final prog = (jsonDecode(azraw) as Map<String, dynamic>)
            .map((k, v) => MapEntry(k, (v as num).toInt()));
        _morningDone = _countDone(prog, HomeTracker._morningCat);
        _eveningDone = _countDone(prog, HomeTracker._eveningCat);
      } catch (_) {}
    } else {
      _morningDone = 0;
      _eveningDone = 0;
    }
    _tasbihDaily = p.getInt('noor_tasbih_daily/$_dateKey') ?? 0;
    final bm = p.getString('quran_bookmark');
    if (bm != null) {
      try {
        final m = jsonDecode(bm) as Map<String, dynamic>;
        _bookmark = ((m['surah'] as num).toInt(), (m['ayah'] as num).toInt());
      } catch (_) {}
    }
    if (mounted) setState(() {});
  }

  int _countDone(Map<String, int> prog, int catId) {
    final items = kHisnItems[catId] ?? [];
    var n = 0;
    for (var i = 0; i < items.length; i++) {
      if ((prog['$catId/$i'] ?? 0) >= items[i].count) n++;
    }
    return n;
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        'noor_tracker_$_dateKey',
        jsonEncode({'prayers': _prayerDone, 'quranWird': _quranWird}));
  }

  void _togglePrayer(String key) {
    HapticFeedback.lightImpact();
    setState(() => _prayerDone[key] = !(_prayerDone[key] ?? false));
    NoorGuard.setPrayedStatus(_dateKey, key, _prayerDone[key] ?? false);
    _save();
  }

  void _toggleWird() {
    HapticFeedback.lightImpact();
    setState(() => _quranWird = !_quranWird);
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final morningItems = kHisnItems[HomeTracker._morningCat] ?? [];
    final eveningItems = kHisnItems[HomeTracker._eveningCat] ?? [];
    final morningDone =
        morningItems.isNotEmpty && _morningDone == morningItems.length;
    final eveningDone =
        eveningItems.isNotEmpty && _eveningDone == eveningItems.length;
    final tasbihDone = _tasbihDaily >= HomeTracker._tasbihGoal;
    final tasbihPct =
        (100 * _tasbihDaily / HomeTracker._tasbihGoal).clamp(0, 100).round();
    final prayersDone = _prayerDone.values.where((v) => v).length;
    final doneTasks = prayersDone +
        (morningDone ? 1 : 0) +
        (eveningDone ? 1 : 0) +
        (_quranWird ? 1 : 0) +
        (tasbihDone ? 1 : 0);
    final pct = (doneTasks / 9 * 100).round();
    final progressColor = pct == 100
        ? const Color(0xFF22C55E)
        : pct >= 60
            ? const Color(0xFFC5A059)
            : const Color(0xFFA07A3A);

    return Column(children: [
      _progressHeader(pct, doneTasks, progressColor),
      const SizedBox(height: 16),
      _prayerCard(prayersDone),
      const SizedBox(height: 12),
      _azkarCard('أذكار الصباح', _morningDone, morningItems.length,
          morningDone, 2),
      const SizedBox(height: 12),
      _azkarCard('أذكار المساء', _eveningDone, eveningItems.length,
          eveningDone, 2),
      const SizedBox(height: 12),
      _quranCard(),
      const SizedBox(height: 12),
      _tasbihCard(tasbihDone, tasbihPct),
    ]);
  }

  Widget _progressHeader(int pct, int doneTasks, Color progressColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.noorCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: NoorColors.primary.withValues(alpha: 0.2)),
        boxShadow: const [
          BoxShadow(color: Color(0x0FC5A059), blurRadius: 6, offset: Offset(0, 1))
        ],
      ),
      child: Column(children: [
        Row(children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFFC5A059).withValues(alpha: 0.2),
                  const Color(0xFFC5A059).withValues(alpha: 0.08),
                ],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.star,
                size: 16, color: Color(0xD9C5A059)),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text('المتتبع اليومي',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: NoorColors.primary)),
          ),
          Text('$pct%',
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                  color: progressColor)),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: SizedBox(
            height: 10,
            child: Stack(children: [
              Container(color: const Color(0x1FC5A059)),
              AnimatedFractionallySizedBox(
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeOut,
                widthFactor: pct / 100,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      progressColor.withValues(alpha: 0.53),
                      progressColor
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 4),
        Row(children: [
          Text('$doneTasks / 9 مهام',
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 12,
                  color: context.noorMutedFg)),
          const Spacer(),
          if (pct == 100)
            const Row(children: [
              Icon(Icons.check, size: 12, color: Color(0xFF22C55E)),
              SizedBox(width: 4),
              Text('يوم مثالي!',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF22C55E))),
            ]),
        ]),
      ]),
    );
  }

  Widget _prayerCard(int prayersDone) {
    return Container(
      decoration: BoxDecoration(
        color: context.noorCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: NoorColors.primary.withValues(alpha: 0.15)),
        boxShadow: const [
          BoxShadow(color: Color(0x0A000000), blurRadius: 4)
        ],
      ),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0x1FC5A059),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(
                  child: NoorIcon('trk_mosque',
                      size: 20, color: NoorColors.primary)),
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('الصلوات الخمس',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontWeight: FontWeight.bold,
                      fontSize: 14)),
            ),
            ..._prayers.map((p) => AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (_prayerDone[p.$1] ?? false)
                        ? const Color(0xFFC5A059)
                        : const Color(0x33C5A059),
                  ),
                )),
            const SizedBox(width: 4),
            Text('$prayersDone/5',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 12,
                    color: context.noorMutedFg)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Row(
            children: _prayers.map((p) {
              final done = _prayerDone[p.$1] ?? false;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: InkWell(
                    onTap: () => _togglePrayer(p.$1),
                    borderRadius: BorderRadius.circular(16),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: done
                            ? const Color(0x21C5A059)
                            : const Color(0x0AC5A059),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: done
                              ? const Color(0x66C5A059)
                              : const Color(0x1AC5A059),
                          width: 1.5,
                        ),
                      ),
                      child: Column(children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            gradient: done
                                ? LinearGradient(
                                    begin: Alignment.topRight,
                                    end: Alignment.bottomLeft,
                                    colors: [
                                      const Color(0xFFC5A059)
                                          .withValues(alpha: 0.25),
                                      const Color(0xFFC5A059)
                                          .withValues(alpha: 0.1),
                                    ],
                                  )
                                : null,
                            color: done ? null : const Color(0x14C5A059),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: done
                                ? const [
                                    BoxShadow(
                                        color: Color(0x40C5A059),
                                        blurRadius: 8,
                                        offset: Offset(0, 2))
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: NoorIcon(
                                'trk_${p.$1}_${done ? 'on' : 'off'}',
                                size: 28,
                                color: NoorColors.primary),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(p.$2,
                            style: TextStyle(
                                fontFamily: 'Tajawal',
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                                height: 1.2,
                                color: done
                                    ? const Color(0xFFC5A059)
                                    : context.noorFg)),
                        const SizedBox(height: 6),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: done
                                ? const LinearGradient(
                                    begin: Alignment.topRight,
                                    end: Alignment.bottomLeft,
                                    colors: [
                                      Color(0xFFC5A059),
                                      Color(0xFF9A7430)
                                    ],
                                  )
                                : null,
                            border: done
                                ? null
                                : Border.all(
                                    color: const Color(0x4DC5A059),
                                    width: 1.5),
                            boxShadow: done
                                ? const [
                                    BoxShadow(
                                        color: Color(0x66C5A059),
                                        blurRadius: 6,
                                        offset: Offset(0, 2))
                                  ]
                                : null,
                          ),
                          child: done
                              ? const Icon(Icons.check,
                                  size: 12, color: Colors.white)
                              : null,
                        ),
                      ]),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ]),
    );
  }

  Widget _azkarCard(
      String title, int doneCount, int total, bool done, int tab) {
    final card = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: done ? const Color(0x0D22C55E) : context.noorCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: done
              ? const Color(0x5922C55E)
              : const Color(0x2EC5A059),
        ),
      ),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: done ? const Color(0x1F22C55E) : const Color(0x1AC5A059),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Center(
              child: NoorIcon('trk_dua', size: 20, color: NoorColors.primary)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontWeight: FontWeight.bold,
                    fontSize: 14)),
            const SizedBox(height: 2),
            Text(
              done
                  ? 'مكتمل ✓'
                  : doneCount > 0
                      ? '$doneCount / $total ذكر'
                      : 'لم يبدأ بعد',
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 12,
                  color: context.noorMutedFg),
            ),
          ]),
        ),
        if (done)
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
                shape: BoxShape.circle, color: Color(0xFF22C55E)),
            child: const Icon(Icons.check, size: 20, color: Colors.white),
          )
        else
          InkWell(
            onTap: () => AppScope.of(context).tabSwitch.value = tab,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [Color(0xFFC5A059), Color(0xFF9A7430)],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text('ابدأ',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white)),
            ),
          ),
      ]),
    );
    return card;
  }

  Widget _quranCard() {
    final done = _quranWird;
    return Container(
      decoration: BoxDecoration(
        color: done ? const Color(0x0D22C55E) : context.noorCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: done
              ? const Color(0x5922C55E)
              : const Color(0x2EC5A059),
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color:
                  done ? const Color(0x1F22C55E) : const Color(0x1AC5A059),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
                child: NoorIcon('trk_quranbook',
                    size: 20, color: NoorColors.primary)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('الورد القرآني',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontWeight: FontWeight.bold,
                          fontSize: 14)),
                  const SizedBox(height: 2),
                  if (_bookmark != null)
                    Text(
                      'من: ${kSurahs[_bookmark!.$1 - 1].name} آية ${_bookmark!.$2}',
                      style: const TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 12,
                          color: NoorColors.primary),
                    )
                  else
                    Text('ضع علامة حفظ في المصحف أولاً',
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 12,
                            color: context.noorMutedFg)),
                ]),
          ),
          InkWell(
            onTap: _toggleWird,
            customBorder: const CircleBorder(),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? const Color(0xFF22C55E) : Colors.transparent,
                border: Border.all(
                  color: done
                      ? const Color(0xFF22C55E)
                      : const Color(0x59C5A059),
                  width: 2,
                ),
              ),
              child: done
                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                  : null,
            ),
          ),
        ]),
        if (!done) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: InkWell(
              onTap: _toggleWird,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [Color(0xFFC5A059), Color(0xFF9A7430)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('أكملت وردي ✓',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
              ),
            ),
          ),
        ],
        if (_bookmark == null) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: InkWell(
              onTap: () => AppScope.of(context).tabSwitch.value = 1,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0x1AC5A059),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0x40C5A059)),
                ),
                child: const Text('اذهب للمصحف وضع علامة حفظ ←',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFC5A059))),
              ),
            ),
          ),
        ],
      ]),
    );
  }

  Widget _tasbihCard(bool done, int pct) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: done ? const Color(0x0D22C55E) : context.noorCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: done
              ? const Color(0x5922C55E)
              : const Color(0x2EC5A059),
        ),
      ),
      child: Column(children: [
        Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color:
                  done ? const Color(0x1F22C55E) : const Color(0x1AC5A059),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
                child: NoorIcon('trk_tasbih',
                    size: 20, color: NoorColors.primary)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('٥٠٠ تسبيحة يومياً',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontWeight: FontWeight.bold,
                          fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(
                    done ? 'مكتمل ✓' : '$_tasbihDaily / ٥٠٠ تسبيحة',
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 12,
                        color: context.noorMutedFg),
                  ),
                ]),
          ),
          if (done)
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                  shape: BoxShape.circle, color: Color(0xFF22C55E)),
              child:
                  const Icon(Icons.check, size: 20, color: Colors.white),
            )
          else
            InkWell(
              onTap: () => AppScope.of(context).tabSwitch.value = 3,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [Color(0xFFC5A059), Color(0xFF9A7430)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('سبّح',
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
              ),
            ),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: SizedBox(
            height: 6,
            child: Stack(children: [
              Container(color: const Color(0x1FC5A059)),
              AnimatedFractionallySizedBox(
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOut,
                widthFactor: pct / 100,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: done
                        ? const [Color(0x9922C55E), Color(0xFF22C55E)]
                        : const [Color(0x99C5A059), Color(0xFFC5A059)]),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// Animated fractional box (helper missing from Flutter SDK).
class AnimatedFractionallySizedBox extends ImplicitlyAnimatedWidget {
  final double widthFactor;
  final Widget child;
  const AnimatedFractionallySizedBox({
    super.key,
    required this.widthFactor,
    required this.child,
    required super.duration,
    super.curve,
  });

  @override
  AnimatedWidgetBaseState<AnimatedFractionallySizedBox> createState() =>
      _AnimatedFractionallySizedBoxState();
}

class _AnimatedFractionallySizedBoxState
    extends AnimatedWidgetBaseState<AnimatedFractionallySizedBox> {
  Tween<double>? _factor;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _factor = visitor(_factor, widget.widthFactor,
            (dynamic v) => Tween<double>(begin: v as double))
        as Tween<double>?;
  }

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: _factor!.evaluate(animation),
      alignment: Alignment.centerRight,
      child: widget.child,
    );
  }
}
