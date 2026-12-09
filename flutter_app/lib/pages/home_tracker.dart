import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../app_scope.dart';
import '../hisn_data.dart';
import '../theme.dart';

/// مهام اليوم: new daily tracker (redesigned). 5 prayers + 9 daily tasks in
/// four groups. Storage stays compatible with the stats/rankings readers
/// (`prayers`, `quranWird` keys of noor_tracker_{date}); new tasks live under
/// `extra`.
class HomeTracker extends StatefulWidget {
  /// Golden tests set this so the rollover ticker does not outlive the test.
  @visibleForTesting
  static bool testMode = false;

  const HomeTracker({super.key});
  static const _morningCat = 27;
  static const _eveningCat = 9001;
  static const _tasbihGoal = 500;
  @override
  State<HomeTracker> createState() => _HomeTrackerState();
}

class _Task {
  final String id, title, desc;
  final IconData icon;
  final int goal; // 1 = simple check
  final int tab; // jump target when tapping the arrow (-1 none)
  const _Task(this.id, this.title, this.desc, this.icon, {this.goal = 1, this.tab = -1});
}

const _gold = Color(0xFFE8C98A);
const _green = Color(0xFF4ADE80);

const _prayers = <(String, String)>[
  ('fajr', 'الفجر'),
  ('dhuhr', 'الظهر'),
  ('asr', 'العصر'),
  ('maghrib', 'المغرب'),
  ('isha', 'العشاء'),
];

const _groups = <(String, String, List<_Task>)>[
  ('النوافل', 'ما يزيدك قربًا بعد الفرض', [
    _Task('sunan', 'السنن الرواتب', 'ركعتان قبل الفجر، و4 قبل الظهر وركعتان بعده، وركعتان بعد المغرب والعشاء', Icons.mosque_outlined),
    _Task('duha', 'صلاة الضحى', 'ركعتان أو أكثر بعد شروق الشمس بربع ساعة', Icons.wb_sunny_outlined),
    _Task('witr', 'الوتر وقيام الليل', 'ختم يومك بالوتر، ولو ركعة واحدة', Icons.nightlight_outlined),
  ]),
  ('الذكر', 'لسانك رطب بذكر الله', [
    _Task('morning', 'أذكار الصباح', 'تكتمل تلقائيًا عند إنهاء كل الأذكار', Icons.light_mode_outlined, tab: 2),
    _Task('evening', 'أذكار المساء', 'تكتمل تلقائيًا عند إنهاء كل الأذكار', Icons.dark_mode_outlined, tab: 2),
    _Task('salawat', 'الصلاة على النبي ﷺ', 'مائة مرة اليوم. اضغط للعدّ', Icons.favorite_border, goal: 100),
    _Task('istighfar', 'الاستغفار', 'مائة مرة اليوم. اضغط للعدّ', Icons.spa_outlined, goal: 100),
    _Task('tasbih', 'التسبيح', '500 تسبيحة من شاشة التسبيح', Icons.blur_circular, goal: 500, tab: 3),
  ]),
  ('القرآن', 'وردك مع كتاب الله', [
    _Task('wird', 'الورد القرآني', 'اقرأ وردك اليوم، ولو صفحة واحدة', Icons.menu_book_outlined, tab: 1),
  ]),
  ('الخير', 'عمل صغير يدوم أثره', [
    _Task('charity', 'صدقة اليوم', 'ولو بشق تمرة، أو ابتسامة في وجه أخيك', Icons.volunteer_activism_outlined),
    _Task('family', 'بر الوالدين وصلة الرحم', 'اتصال أو زيارة أو دعوة صادقة', Icons.family_restroom_outlined),
  ]),
];

int get _totalTasks => 5 + _groups.fold(0, (a, g) => a + g.$3.length);

class _HomeTrackerState extends State<HomeTracker> {
  String _dateKey = _todayKey();
  Map<String, bool> _prayerDone = {for (final p in _prayers) p.$1: false};
  bool _quranWird = false;
  Map<String, int> _extra = {};
  int _morningDone = 0, _eveningDone = 0, _tasbihDaily = 0;
  Timer? _rollover;

  static String _todayKey() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _load();
    if (!HomeTracker.testMode) {
      _rollover = Timer.periodic(const Duration(seconds: 20), (_) {
        final k = _todayKey();
        if (k != _dateKey) {
          _dateKey = k;
        }
        _load();
      });
    }
  }

  @override
  void dispose() {
    _rollover?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('noor_tracker_$_dateKey');
    var pd = {for (final x in _prayers) x.$1: false};
    var wird = false;
    var extra = <String, int>{};
    if (raw != null) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        final pr = (m['prayers'] as Map?)?.cast<String, dynamic>() ?? {};
        pd = {for (final x in _prayers) x.$1: pr[x.$1] == true};
        wird = m['quranWird'] == true;
        extra = ((m['extra'] as Map?) ?? {}).map((k, v) => MapEntry('$k', (v as num).toInt()));
      } catch (_) {}
    }
    var mo = 0, ev = 0;
    final azraw = p.getString('noor_azkar_$_dateKey');
    if (azraw != null) {
      try {
        final prog = (jsonDecode(azraw) as Map<String, dynamic>).map((k, v) => MapEntry(k, (v as num).toInt()));
        mo = _countDone(prog, HomeTracker._morningCat);
        ev = _countDone(prog, HomeTracker._eveningCat);
      } catch (_) {}
    }
    final tas = p.getInt('noor_tasbih_daily/$_dateKey') ?? 0;
    if (!mounted) return;
    setState(() {
      _prayerDone = pd;
      _quranWird = wird;
      _extra = extra;
      _morningDone = mo;
      _eveningDone = ev;
      _tasbihDaily = tas;
    });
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
    await p.setString('noor_tracker_$_dateKey',
        jsonEncode({'prayers': _prayerDone, 'quranWird': _quranWird, 'extra': _extra}));
  }

  // ---- state per task
  int _value(_Task t) {
    switch (t.id) {
      case 'morning':
        final n = (kHisnItems[HomeTracker._morningCat] ?? []).length;
        return n > 0 && _morningDone >= n ? 1 : 0;
      case 'evening':
        final n = (kHisnItems[HomeTracker._eveningCat] ?? []).length;
        return n > 0 && _eveningDone >= n ? 1 : 0;
      case 'tasbih':
        return math.min(_tasbihDaily, t.goal);
      case 'wird':
        return _quranWird ? 1 : 0;
      default:
        return math.min(_extra[t.id] ?? 0, t.goal);
    }
  }

  bool _isDone(_Task t) => _value(t) >= t.goal;

  int get _doneCount {
    var n = _prayerDone.values.where((v) => v).length;
    for (final g in _groups) {
      for (final t in g.$3) {
        if (_isDone(t)) n++;
      }
    }
    return n;
  }

  void _togglePrayer(String key) {
    HapticFeedback.lightImpact();
    setState(() => _prayerDone[key] = !(_prayerDone[key] ?? false));
    _save();
  }

  void _tap(_Task t) {
    if (t.id == 'morning' || t.id == 'evening' || t.id == 'tasbih') {
      if (t.tab >= 0) AppScope.of(context).tabSwitch.value = t.tab;
      return;
    }
    HapticFeedback.lightImpact();
    setState(() {
      if (t.id == 'wird') {
        _quranWird = !_quranWird;
      } else if (t.goal > 1) {
        final v = (_extra[t.id] ?? 0) + 1;
        _extra[t.id] = v > t.goal ? 0 : v;
        if (_extra[t.id] == t.goal) HapticFeedback.mediumImpact();
      } else {
        _extra[t.id] = (_extra[t.id] ?? 0) == 0 ? 1 : 0;
      }
    });
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final done = _doneCount;
    final total = _totalTasks;
    return Column(children: [
      _header(done, total),
      const SizedBox(height: 14),
      _prayersCard(),
      for (final g in _groups) ...[
        const SizedBox(height: 14),
        _groupCard(g.$1, g.$2, g.$3),
      ],
    ]);
  }

  BoxDecoration _cardDeco() => BoxDecoration(
        color: context.noorCard,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: _gold.withValues(alpha: 0.14)),
      );

  Widget _header(int done, int total) {
    final pct = done / total;
    final msg = pct == 0
        ? 'ابدأ يومك بنية خالصة'
        : pct < 0.5
            ? 'بداية طيبة، واصل'
            : pct < 1
                ? 'أحسنت، اقتربت من الإتمام'
                : 'يوم مكتمل، تقبّل الله منك';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [NoorColors.primary.withValues(alpha: 0.28), context.noorCard],
        ),
        border: Border.all(color: _gold.withValues(alpha: 0.3)),
      ),
      child: Row(children: [
        SizedBox(
          width: 92,
          height: 92,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: pct),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => CustomPaint(
              painter: _RingPainter(v, pct >= 1 ? _green : _gold, 9),
              child: Center(
                child: Text('${(v * 100).round()}%',
                    style: const TextStyle(fontFamily: 'NoorDisplay', fontSize: 24)),
              ),
            ),
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('مهام اليوم',
                style: TextStyle(fontFamily: 'NoorTitle', fontWeight: FontWeight.bold, fontSize: 26, color: _gold)),
            const SizedBox(height: 2),
            Text('$done من $total مهمة',
                style: TextStyle(fontFamily: 'Tajawal', fontSize: 14, color: context.noorMutedFg)),
            const SizedBox(height: 6),
            Text(msg, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 13, fontWeight: FontWeight.w500)),
          ]),
        ),
      ]),
    );
  }

  Widget _sectionTitle(String t, String sub, String trailing) {
    return Row(children: [
      Container(width: 4, height: 34, decoration: BoxDecoration(color: _gold, borderRadius: BorderRadius.circular(9))),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t, style: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 17)),
          Text(sub, style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: context.noorMutedFg)),
        ]),
      ),
      Text(trailing, style: const TextStyle(fontFamily: 'NoorDisplay', fontSize: 17, color: _gold)),
    ]);
  }

  Widget _prayersCard() {
    final n = _prayerDone.values.where((v) => v).length;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDeco(),
      child: Column(children: [
        _sectionTitle('الصلوات الخمس', 'اضغط على الصلاة بعد أدائها', '$n/5'),
        const SizedBox(height: 16),
        Row(children: [
          for (final p in _prayers)
            Expanded(
              child: GestureDetector(
                onTap: () => _togglePrayer(p.$1),
                behavior: HitTestBehavior.opaque,
                child: Column(children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutBack,
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: (_prayerDone[p.$1] ?? false)
                          ? const LinearGradient(colors: [Color(0xFFF4DDA8), Color(0xFFC19A6B)])
                          : null,
                      border: Border.all(color: _gold.withValues(alpha: (_prayerDone[p.$1] ?? false) ? 0 : 0.35), width: 1.5),
                    ),
                    child: (_prayerDone[p.$1] ?? false)
                        ? Icon(Icons.check_rounded, color: NoorColors.panel2, size: 26)
                        : Icon(Icons.circle_outlined, color: _gold.withValues(alpha: 0.25), size: 22),
                  ),
                  const SizedBox(height: 8),
                  Text(p.$2,
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 13,
                          fontWeight: (_prayerDone[p.$1] ?? false) ? FontWeight.bold : FontWeight.w500,
                          color: (_prayerDone[p.$1] ?? false) ? _gold : context.noorMutedFg)),
                ]),
              ),
            ),
        ]),
      ]),
    );
  }

  Widget _groupCard(String title, String sub, List<_Task> tasks) {
    final n = tasks.where(_isDone).length;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
      decoration: _cardDeco(),
      child: Column(children: [
        _sectionTitle(title, sub, '$n/${tasks.length}'),
        const SizedBox(height: 10),
        for (int i = 0; i < tasks.length; i++) ...[
          if (i > 0) Divider(height: 1, color: _gold.withValues(alpha: 0.08)),
          _taskRow(tasks[i]),
        ],
      ]),
    );
  }

  Widget _taskRow(_Task t) {
    final v = _value(t);
    final done = v >= t.goal;
    final isCounter = t.goal > 1;
    final auto = t.id == 'morning' || t.id == 'evening' || t.id == 'tasbih';
    return InkWell(
      onTap: () => _tap(t),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: (done ? _green : _gold).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(t.icon, size: 21, color: done ? _green : _gold),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.title,
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      decoration: done ? TextDecoration.lineThrough : null,
                      decorationColor: context.noorMutedFg,
                      color: done ? context.noorMutedFg : null)),
              const SizedBox(height: 2),
              Text(t.desc, style: TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, height: 1.4, color: context.noorMutedFg)),
              if (isCounter) ...[
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: LinearProgressIndicator(
                    value: v / t.goal,
                    minHeight: 5,
                    backgroundColor: _gold.withValues(alpha: 0.12),
                    valueColor: AlwaysStoppedAnimation(done ? _green : _gold),
                  ),
                ),
              ],
            ]),
          ),
          const SizedBox(width: 10),
          if (isCounter && !done)
            Text('$v/${t.goal}', style: const TextStyle(fontFamily: 'NoorDisplay', fontSize: 15, color: _gold))
          else if (auto && !done)
            Icon(Icons.arrow_back_ios_new_rounded, size: 15, color: context.noorMutedFg)
          else
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? _green : Colors.transparent,
                border: Border.all(color: done ? _green : _gold.withValues(alpha: 0.4), width: 1.8),
              ),
              child: done ? const Icon(Icons.check_rounded, size: 18, color: Color(0xFF0A2012)) : null,
            ),
        ]),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double v;
  final Color color;
  final double w;
  _RingPainter(this.v, this.color, this.w);
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTWH(w / 2, w / 2, s.width - w, s.height - w);
    c.drawArc(r, 0, 2 * math.pi, false,
        Paint()..style = PaintingStyle.stroke..strokeWidth = w..color = color.withValues(alpha: 0.15));
    c.drawArc(r, -math.pi / 2, 2 * math.pi * v, false,
        Paint()..style = PaintingStyle.stroke..strokeWidth = w..strokeCap = StrokeCap.round..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.v != v || o.color != color;
}
