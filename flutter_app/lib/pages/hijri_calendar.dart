import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme.dart';
import '../ui_kit.dart';

/// (hijri month, hijri day, title, note). Fixed dates widely agreed on.
const _occasions = <(int, int, String, String)>[
  (1, 1, 'رأس السنة الهجرية', 'بداية العام الهجري'),
  (1, 9, 'تاسوعاء', 'يُستحب صيامه مع عاشوراء'),
  (1, 10, 'عاشوراء', 'يُستحب صيامه، ويكفّر السنة الماضية'),
  (3, 12, 'المولد النبوي', 'ذكرى مولد النبي ﷺ على المشهور'),
  (7, 27, 'الإسراء والمعراج', 'ذكرى الإسراء والمعراج على المشهور'),
  (8, 15, 'ليلة النصف من شعبان', 'الاختلاف في فضلها مشهور بين أهل العلم'),
  (9, 1, 'أول رمضان', 'بداية شهر الصيام'),
  (9, 27, 'ليلة القدر المرجّحة', 'تُلتمس في الوتر من العشر الأواخر'),
  (10, 1, 'عيد الفطر', 'لا يجوز صيامه'),
  (12, 8, 'يوم التروية', 'بداية مناسك الحج'),
  (12, 9, 'يوم عرفة', 'يُستحب صيامه لغير الحاج'),
  (12, 10, 'عيد الأضحى', 'يوم النحر'),
];

/// Next occasion from today: (title, note, days away). Used by the home card.
(String, String, int)? nextHijriOccasion(int adj) {
  final now = DateTime.now();
  final base = DateTime(now.year, now.month, now.day);
  HijriCalendar.language = 'ar';
  final hy = HijriCalendar.fromDate(base.add(Duration(days: adj))).hYear;
  (String, String, int)? best;
  for (var yy = hy; yy <= hy + 1; yy++) {
    for (final o in _occasions) {
      final g = HijriCalendar().hijriToGregorian(yy, o.$1, o.$2).subtract(Duration(days: adj));
      final diff = DateTime(g.year, g.month, g.day).difference(base).inDays;
      if (diff >= 0 && (best == null || diff < best.$3)) best = (o.$3, o.$4, diff);
    }
  }
  return best;
}

String _ad(int n) {
  final d = '٠١٢٣٤٥٦٧٨٩';
  return n.toString().split('').map((c) => d[int.parse(c)]).join();
}

class HijriCalendarPage extends StatefulWidget {
  const HijriCalendarPage({super.key});
  @override
  State<HijriCalendarPage> createState() => _HijriCalendarPageState();
}

class _HijriCalendarPageState extends State<HijriCalendarPage> {
  int _adj = 0;
  late int _y, _m;
  late HijriCalendar _today;

  @override
  void initState() {
    super.initState();
    HijriCalendar.language = 'ar';
    _today = HijriCalendar.now();
    _y = _today.hYear;
    _m = _today.hMonth;
    SharedPreferences.getInstance().then((p) {
      final v = p.getInt('noor_hijri_adjust') ?? 0;
      if (mounted && v != 0) {
        setState(() {
          _adj = v;
          _today = HijriCalendar.fromDate(DateTime.now().add(Duration(days: v)));
          _y = _today.hYear;
          _m = _today.hMonth;
        });
      }
    });
  }

  void _shift(int d) {
    setState(() {
      _m += d;
      if (_m > 12) {
        _m = 1;
        _y++;
      }
      if (_m < 1) {
        _m = 12;
        _y--;
      }
    });
  }

  DateTime _greg(int y, int m, int d) =>
      HijriCalendar().hijriToGregorian(y, m, d).subtract(Duration(days: _adj));

  /// Days until the next occurrence list (up to 4), from today.
  List<(String, String, int)> _upcoming() {
    final out = <(String, String, int)>[];
    final now = DateTime.now();
    final base = DateTime(now.year, now.month, now.day);
    for (var yy = _today.hYear; yy <= _today.hYear + 1; yy++) {
      for (final o in _occasions) {
        final g = _greg(yy, o.$1, o.$2);
        final diff = DateTime(g.year, g.month, g.day).difference(base).inDays;
        if (diff >= 0) out.add((o.$3, o.$4, diff));
      }
    }
    out.sort((a, b) => a.$3.compareTo(b.$3));
    return out.take(4).toList();
  }

  @override
  Widget build(BuildContext context) {
    final gold = NoorColors.accent;
    final cal = HijriCalendar();
    final len = cal.getDaysInMonth(_y, _m);
    final first = _greg(_y, _m, 1);
    // Saturday-first week: Dart weekday Mon=1..Sun=7 -> Sat=0
    final lead = (first.weekday + 1) % 7;
    const names = ['محرم','صفر','ربيع الأول','ربيع الآخر','جمادى الأولى','جمادى الآخرة','رجب','شعبان','رمضان','شوال','ذو القعدة','ذو الحجة'];
    final monthName = names[_m - 1];
    const dows = ['س', 'ح', 'ن', 'ث', 'ر', 'خ', 'ج'];
    final up = _upcoming();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: noorPhotoBg(NoorColors.bgA),
        appBar: noorHeroBar(context, 'التقويم الهجري', subtitle: 'الشهور والمناسبات والأيام البيض', icon: Icons.nightlight_round),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [NoorColors.panel, NoorColors.panel2]),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color:  NoorColors.accent.withValues(alpha: 0.33)),
            ),
            child: Column(children: [
              Row(children: [
                IconButton(
                    icon:  Icon(Icons.chevron_left, color: gold),
                    onPressed: () => _shift(-1)),
                Expanded(
                  child: Text('$monthName ${_ad(_y)} هـ',
                      textAlign: TextAlign.center,
                      style:  TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: NoorColors.mutedFg)),
                ),
                IconButton(
                    icon:  Icon(Icons.chevron_right, color: gold),
                    onPressed: () => _shift(1)),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                // gild today's column so the header agrees with the highlighted
                // day cell; Friday keeps a softer gold as the week's marker
                for (var i = 0; i < dows.length; i++)
                  Expanded(
                      child: Center(
                          child: Text(dows[i],
                              style: TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontWeight: FontWeight.bold,
                                  color: i == (DateTime.now().weekday + 1) % 7
                                      ? gold
                                      // a translucent gold vanishes on the
                                      // pale panel: quiet ink instead, Friday
                                      // keeping the warmer accent
                                      : NoorTheme.current.dark
                                          ? NoorColors.accent.withValues(
                                              alpha: i == 6 ? 0.55 : 0.42)
                                          : (i == 6
                                              ? NoorColors.accent
                                              : NoorColors.mutedFg))))),
              ]),
              const SizedBox(height: 6),
              GridView.count(
                crossAxisCount: 7,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 0.95,
                children: [
                  for (var i = 0; i < lead; i++) const SizedBox(),
                  for (var d = 1; d <= len; d++) _day(d, gold),
                ],
              ),
            ]),
          ),
          const SizedBox(height: 18),
           Text('أقرب المناسبات',
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: NoorColors.mutedFg)),
          const SizedBox(height: 8),
          for (final u in up)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: NoorColors.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color:  NoorColors.accent.withValues(alpha: 0.2)),
              ),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(u.$1,
                        style:  TextStyle(
                            fontFamily: 'Tajawal',
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: NoorColors.mutedFg)),
                    const SizedBox(height: 2),
                    Text(u.$2,
                        style:  TextStyle(
                            fontFamily: 'Tajawal', fontSize: 12, color: NoorColors.mutedFg)),
                  ]),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                      gradient:  LinearGradient(
                          colors: [NoorColors.accentSoft, NoorColors.border]),
                      borderRadius: BorderRadius.circular(12)),
                  child: Text(u.$3 == 0 ? 'اليوم' : '${_ad(u.$3)} يوم',
                      style:  TextStyle(
                          fontFamily: 'Tajawal',
                          fontWeight: FontWeight.bold,
                          color: NoorColors.bgA)),
                ),
              ]),
            ),
          const SizedBox(height: 10),
           Text(
              'التواريخ محسوبة بالتقويم الهجري المحلي وقد تختلف يوماً حسب رؤية الهلال. يمكنك ضبط الفرق من الصفحة الرئيسية. الأيام البيض: ١٣ و١٤ و١٥ من كل شهر. الإثنين والخميس مظللان للصيام المستحب.',
              style: TextStyle(
                  fontFamily: 'Tajawal', fontSize: 12, height: 1.7, color: NoorColors.mutedFg)),
        ]),
      ),
    );
  }

  Widget _day(int d, Color gold) {
    final g = _greg(_y, _m, d);
    final isToday = _y == _today.hYear && _m == _today.hMonth && d == _today.hDay;
    final occ = _occasions.any((o) => o.$1 == _m && o.$2 == d);
    final white = d >= 13 && d <= 15;
    final fast = g.weekday == DateTime.monday || g.weekday == DateTime.thursday;
    return Container(
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        gradient: isToday
            ?  LinearGradient(colors: [NoorColors.accentSoft, NoorColors.border])
            : null,
        color: isToday ? null : (white ?  NoorColors.accent.withValues(alpha: 0.13) : (fast ?  NoorColors.accent.withValues(alpha: 0.05) : null)),
        borderRadius: BorderRadius.circular(12),
        border: occ && !isToday ? Border.all(color: gold, width: 1.2) : null,
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(_ad(d),
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: isToday ?  NoorColors.bgA :  NoorColors.mutedFg)),
        Text('${g.day}',
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 9,
                color: isToday
                    ?  Color(0xAA1A1208)
                    : (NoorTheme.current.dark
                        ?  NoorColors.accent.withValues(alpha: 0.5)
                        :  NoorColors.accentDeep))),
      ]),
    );
  }
}
