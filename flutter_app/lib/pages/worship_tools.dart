import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme.dart';
import '../ui_kit.dart';
import '../bidi.dart';

final _gold = NoorColors.accent;
final _cream = NoorColors.mutedFg;

String _arDigits(String s) {
  final d = '٠١٢٣٤٥٦٧٨٩';
  return s.replaceAllMapped(RegExp(r'\d'), (m) => d[int.parse(m[0]!)]);
}

double _num(String s) {
  final d = '٠١٢٣٤٥٦٧٨٩';
  var t = s.trim();
  for (var i = 0; i < 10; i++) {
    t = t.replaceAll(d[i], '$i');
  }
  t = t.replaceAll('٫', '.').replaceAll(',', '');
  return double.tryParse(t) ?? 0;
}

String _fmt(double v) {
  final s = v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2);
  final parts = s.split('.');
  final w = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
  return _arDigits(parts.length > 1 ? '$w.${parts[1]}' : w);
}

Widget _panel(Widget child, {EdgeInsets? padding}) => Container(
      padding: padding ?? const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        gradient:  LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: NoorColors.surfaceGradient),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color:  NoorColors.accentSoft.withValues(alpha: 0.25)),
        boxShadow: NoorTheme.current.dark
            ? [const BoxShadow(color: Color(0x55000000), blurRadius: 16, offset: Offset(0, 7))]
            : null,
      ),
      child: child,
    );



// ───────────────────────── Zakat ─────────────────────────

class ZakatPage extends StatefulWidget {
  const ZakatPage({super.key});
  @override
  State<ZakatPage> createState() => _ZakatPageState();
}

class _ZakatPageState extends State<ZakatPage> {
  static final _keys = ['cash', 'gold', 'goldPrice', 'silver', 'silverPrice', 'trade', 'owedToMe', 'debts'];
  static final _labels = {
    'cash': 'النقد والمدخرات (في اليد والبنك)',
    'gold': 'وزن الذهب (جرام)',
    'goldPrice': 'سعر جرام الذهب عيار ٢٤ اليوم',
    'silver': 'وزن الفضة (جرام)',
    'silverPrice': 'سعر جرام الفضة اليوم',
    'trade': 'عروض التجارة (قيمة البضاعة)',
    'owedToMe': 'ديون لك عند غيرك (مرجوّ السداد)',
    'debts': 'ديون عليك حالّة',
  };
  final Map<String, TextEditingController> _c = {for (final k in _keys) k: TextEditingController()};
  int _karat = 24;
  bool _byGold = true;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        for (final k in _keys) {
          _c[k]!.text = p.getString('noor_zakat_$k') ?? '';
        }
        _karat = p.getInt('noor_zakat_karat') ?? 24;
        _byGold = p.getBool('noor_zakat_bygold') ?? true;
      });
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    for (final k in _keys) {
      await p.setString('noor_zakat_$k', _c[k]!.text);
    }
    await p.setInt('noor_zakat_karat', _karat);
    await p.setBool('noor_zakat_bygold', _byGold);
  }

  double v(String k) => _num(_c[k]!.text);

  @override
  Widget build(BuildContext context) {
    final goldValue = v('gold') * (_karat / 24) * v('goldPrice');
    final silverValue = v('silver') * v('silverPrice');
    final total = v('cash') + goldValue + silverValue + v('trade') + v('owedToMe');
    final net = total - v('debts');
    final nisab = _byGold ? 85 * v('goldPrice') : 595 * v('silverPrice');
    final priceKnown = nisab > 0;
    final due = priceKnown && net >= nisab;
    final amount = due ? net * 0.025 : 0.0;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: noorPhotoBg(NoorColors.bgA),
        appBar: noorHeroBar(context, 'حاسبة الزكاة', subtitle: 'احسب زكاة مالك بالنصاب', icon: Icons.calculate_rounded),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 30), children: [
          _panel(Text(
              'اكتب ما تملكه الآن. الزكاة ٢٫٥٪ على المال الذي بلغ النصاب ومرّ عليه عام هجري كامل. الأسعار تكتبها أنت لأن التطبيق يعمل بلا إنترنت.',
              style: TextStyle(fontFamily: 'Tajawal', fontSize: 13, height: 1.7, color: context.noorMutedFg))),
          _head('المال والمدخرات'),
          _panel(Column(children: [_field('cash')])),
          _head('الذهب'),
          _panel(Column(children: [
            _field('gold'),
            Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(children: [
                     Text('عيار الذهب', style: TextStyle(fontFamily: 'Tajawal', color: _cream, fontSize: 13)),
                    const SizedBox(width: 12),
                    // Wrapped, not a fixed row: four chips and the label
                    // overflowed the card on a phone width.
                    Expanded(
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final kk in [24, 22, 21, 18])
                            ChoiceChip(
                              label: arDigitsRuns(_arDigits('$kk'),
                                  style: const TextStyle(fontFamily: 'Tajawal')),
                              selected: _karat == kk,
                              selectedColor: _gold,
                              side: BorderSide(
                                  color: NoorColors.accent
                                      .withValues(alpha: 0.4)),
                              backgroundColor: NoorColors.accent
                                  .withValues(alpha: 0.08),
                              checkmarkColor: NoorColors.bgA,
                              onSelected: (_) {
                                setState(() => _karat = kk);
                                _save();
                              },
                            ),
                        ],
                      ),
                    ),
                  ]),
                ),
            _field('goldPrice'),
          ])),
          _head('الفضة'),
          _panel(Column(children: [_field('silver'), _field('silverPrice')])),
          _head('التجارة والديون'),
          _panel(Column(children: [_field('trade'), _field('owedToMe'), _field('debts')])),
          _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
             Text('حساب النصاب بـ', style: TextStyle(fontFamily: 'Tajawal', color: _cream, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(children: [
              ChoiceChip(
                label: Text('الذهب (${arNum(85)} جرام)', style: const TextStyle(fontFamily: 'Tajawal')),
                selected: _byGold,
                selectedColor: _gold,
                          side:  BorderSide(color: NoorColors.accent.withValues(alpha: 0.4)),
                          backgroundColor:  NoorColors.accent.withValues(alpha: 0.08),
                          checkmarkColor:  NoorColors.bgA,
                onSelected: (_) {
                  setState(() => _byGold = true);
                  _save();
                },
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: Text('الفضة (${arNum(595)} جرام)', style: const TextStyle(fontFamily: 'Tajawal')),
                selected: !_byGold,
                selectedColor: _gold,
                          side:  BorderSide(color: NoorColors.accent.withValues(alpha: 0.4)),
                          backgroundColor:  NoorColors.accent.withValues(alpha: 0.08),
                          checkmarkColor:  NoorColors.bgA,
                onSelected: (_) {
                  setState(() => _byGold = false);
                  _save();
                },
              ),
            ]),
            const SizedBox(height: 6),
            Text('اختلف العلماء في ذلك. نصاب الفضة أقل فيدخل فيه أناس أكثر، فإن شككت فاسأل أهل العلم.',
                style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, height: 1.6, color: context.noorMutedFg)),
          ])),
          _panel(Column(children: [
            _row('إجمالي ما تملك', _fmt(total)),
            _row('الديون عليك', _fmt(v('debts'))),
            _row('الصافي', _fmt(net)),
            _row('النصاب', priceKnown ? _fmt(nisab) : 'اكتب سعر ${_byGold ? 'الذهب' : 'الفضة'}'),
             Divider(color: NoorColors.accent.withValues(alpha: 0.2), height: 22),
            Text(
                !priceKnown
                    ? 'اكتب سعر الجرام لحساب النصاب'
                    : due
                        ? 'زكاتك: ${_fmt(amount)}'
                        : 'لم تبلغ النصاب، لا زكاة عليك الآن',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: due ? _gold : _cream)),
          ])),
          Text('هذه الحاسبة للمساعدة فقط وليست فتوى. الدين على المدين يُحسب إذا كان مرجوّ السداد، وحلي الذهب المستعمل للزينة فيه خلاف فاسأل أهل العلم.',
              style: TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, height: 1.7, color: context.noorMutedFg)),
        ]),
      ),
    );
  }

  Widget _head(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
        child: Text(t, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 14, fontWeight: FontWeight.w800, color: kGold)),
      );

  Widget _row(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Expanded(child: Text(a, style:  TextStyle(fontFamily: 'Tajawal', color: _cream, fontSize: 14))),
          Text(b, style:  TextStyle(fontFamily: 'Tajawal', color: _gold, fontSize: 16, fontWeight: FontWeight.bold)),
        ]),
      );

  Widget _field(String k) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: _c[k],
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,٫]'))],
          onChanged: (_) {
            setState(() {});
            _save();
          },
          style:  TextStyle(fontFamily: 'Tajawal', color: _cream),
          decoration: InputDecoration(
            labelText: _labels[k],
            labelStyle: TextStyle(fontFamily: 'Tajawal', fontSize: 13, color: context.noorMutedFg),
            filled: true,
            fillColor:  NoorColors.accent.withValues(alpha: 0.08),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide:  BorderSide(color: NoorColors.accent.withValues(alpha: 0.2))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide:  BorderSide(color: _gold)),
          ),
        ),
      );
}

// ───────────────────────── Qada ─────────────────────────

class QadaPage extends StatefulWidget {
  const QadaPage({super.key});
  @override
  State<QadaPage> createState() => _QadaPageState();
}

class _QadaPageState extends State<QadaPage> {
  static final _items = [
    ('fajr', 'الفجر'),
    ('dhuhr', 'الظهر'),
    ('asr', 'العصر'),
    ('maghrib', 'المغرب'),
    ('isha', 'العشاء'),
    ('fast', 'أيام الصيام'),
  ];
  final Map<String, int> _n = {for (final i in _items) i.$1: 0};
  final Map<String, int> _done = {for (final i in _items) i.$1: 0};

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        for (final i in _items) {
          _n[i.$1] = p.getInt('noor_qada_${i.$1}') ?? 0;
          _done[i.$1] = p.getInt('noor_qada_done_${i.$1}') ?? 0;
        }
      });
    });
  }

  Future<void> _save(String k) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('noor_qada_$k', _n[k]!);
    await p.setInt('noor_qada_done_$k', _done[k]!);
  }

  Future<void> _setTotal(String k, String label) async {
    final c = TextEditingController(text: _n[k] == 0 ? '' : '${_n[k]}');
    final r = await showDialog<int>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: NoorColors.panel,
          title: Text('كم فاتك من $label؟', style:  TextStyle(fontFamily: 'Tajawal', color: _cream, fontSize: 16)),
          content: TextField(
            controller: c,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style:  TextStyle(fontFamily: 'Tajawal', color: _cream),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء', style: TextStyle(fontFamily: 'Tajawal'))),
            TextButton(
                onPressed: () => Navigator.pop(ctx, int.tryParse(c.text) ?? 0),
                child:  Text('حفظ', style: TextStyle(fontFamily: 'Tajawal', color: _gold))),
          ],
        ),
      ),
    );
    if (r != null) {
      setState(() {
        _n[k] = r;
        if (_done[k]! > r) _done[k] = r;
      });
      _save(k);
    }
  }

  @override
  Widget build(BuildContext context) {
    final remaining = _items.fold<int>(0, (a, i) => a + (_n[i.$1]! - _done[i.$1]!));
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: noorPhotoBg(NoorColors.bgA),
        appBar: noorHeroBar(context, 'قضاء الفوائت', subtitle: 'تتبّع صلواتك وصيامك وسدّدها', icon: Icons.event_repeat_rounded),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 30), children: [
          _panel(Column(children: [
            Text(remaining == 0 ? 'لا فوائت مسجلة' : 'المتبقي عليك',
                style: TextStyle(fontFamily: 'Tajawal', fontSize: 13, color: context.noorMutedFg)),
            if (remaining > 0)
              Text(_arDigits('$remaining'),
                  style:  TextStyle(fontFamily: 'Amiri', fontSize: 40, fontWeight: FontWeight.bold, color: _gold)),
            const SizedBox(height: 4),
            Text('سجّل عدد ما فاتك لكل صلاة، ثم اضغط "قضيت" مع كل فرض تقضيه.',
                textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: context.noorMutedFg)),
          ])),
          for (final i in _items) _card(i.$1, i.$2),
        ]),
      ),
    );
  }

  Widget _card(String k, String label) {
    final total = _n[k]!;
    final left = total - _done[k]!;
    final prog = total == 0 ? 0.0 : _done[k]! / total;
    final isFast = k == 'fast';
    return _panel(Column(children: [
      Row(children: [
        Expanded(child: Text(label, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 17, fontWeight: FontWeight.bold, color: _cream))),
        if (total > 0) ...[
          Text(_arDigits('$left'),
              style:  TextStyle(fontFamily: 'Amiri', fontSize: 26, fontWeight: FontWeight.bold, color: _gold)),
          const SizedBox(width: 6),
          Text('متبقي من ${_arDigits('$total')}',
              style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: context.noorMutedFg)),
          const SizedBox(width: 6),
          IconButton(
            tooltip: 'تعديل العدد',
            visualDensity: VisualDensity.compact,
            onPressed: () => _setTotal(k, label),
            icon:  Icon(Icons.edit_rounded, size: 18, color: _gold),
          ),
        ],
      ]),
      if (total == 0) ...[
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                foregroundColor: _gold, side:  BorderSide(color: NoorColors.accent.withValues(alpha: 0.53)), padding: const EdgeInsets.symmetric(vertical: 12)),
            onPressed: () => _setTotal(k, label),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(isFast ? 'سجّل أيام الصيام الفائتة' : 'سجّل عدد الفوائت', style: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
          ),
        ),
      ] else ...[
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(value: prog, minHeight: 6, backgroundColor:  NoorColors.accent.withValues(alpha: 0.13), color: _gold),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _gold, foregroundColor:  NoorColors.bgA, padding: const EdgeInsets.symmetric(vertical: 12)),
              onPressed: left <= 0
                  ? null
                  : () {
                      setState(() => _done[k] = _done[k]! + 1);
                      _save(k);
                    },
              child: Text(left <= 0 ? 'تم القضاء كاملاً' : (isFast ? 'صمت يوماً' : 'قضيت'), style: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'تراجع',
            onPressed: _done[k]! <= 0
                ? null
                : () {
                    setState(() => _done[k] = _done[k]! - 1);
                    _save(k);
                  },
            icon:  Icon(Icons.undo_rounded, color: _gold),
          ),
        ]),
      ],
    ]));
  }
}

// ───────────────────────── Reading plan (khatma) ─────────────────────────

class ReadingPlanPage extends StatefulWidget {
  const ReadingPlanPage({super.key});
  @override
  State<ReadingPlanPage> createState() => _ReadingPlanPageState();
}

class _ReadingPlanPageState extends State<ReadingPlanPage> {
  static const _total = 604;
  static const _options = [7, 15, 30, 60, 90, 180, 365];
  int _days = 30;
  int _read = 0; // pages read so far
  String _start = '';

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        _days = p.getInt('noor_plan_days') ?? 30;
        _read = p.getInt('noor_plan_read') ?? 0;
        _start = p.getString('noor_plan_start') ?? '';
      });
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('noor_plan_days', _days);
    await p.setInt('noor_plan_read', _read);
    await p.setString('noor_plan_start', _start);
  }

  String _today() => DateTime.now().toIso8601String().substring(0, 10);

  int get _perDay => (_total / _days).ceil();

  int get _dayNo {
    if (_start.isEmpty) return 1;
    final s = DateTime.parse(_start);
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day).difference(DateTime(s.year, s.month, s.day)).inDays + 1;
  }

  void _add(int n) {
    setState(() {
      if (_start.isEmpty) _start = _today();
      _read = (_read + n).clamp(0, _total);
    });
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final started = _start.isNotEmpty;
    final expected = started ? (_perDay * _dayNo).clamp(0, _total) : 0;
    final diff = _read - expected;
    final left = _total - _read;
    final daysLeft = started ? (_days - _dayNo + 1).clamp(1, 9999) : _days;
    final todayTarget = left == 0 ? 0 : (left / daysLeft).ceil();
    final pct = _read / _total;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: noorPhotoBg(NoorColors.bgA),
        appBar: noorHeroBar(context, 'خطة القراءة والختمة', subtitle: 'ورد يومي يوصلك لختمة القرآن', icon: Icons.auto_stories_rounded),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 30), children: [
          _panel(Column(children: [
            SizedBox(
              width: 130,
              height: 130,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox(
                    width: 130,
                    height: 130,
                    child: CircularProgressIndicator(
                        value: pct, strokeWidth: 9, backgroundColor:  NoorColors.accent.withValues(alpha: 0.13), color: _gold)),
                Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(pct == 0 ? '—' : '${_arDigits('${(pct * 100).round()}')}٪',
                      style:  TextStyle(fontFamily: 'Amiri', fontSize: 30, fontWeight: FontWeight.bold, color: _gold)),
                  Text('${_arDigits('$_read')} من ${_arDigits('$_total')} صفحة',
                      style: TextStyle(fontFamily: 'Tajawal', fontSize: 11, color: context.noorMutedFg)),
                ]),
              ]),
            ),
            const SizedBox(height: 12),
            Text(
                left == 0
                    ? 'ما شاء الله، ختمت القرآن. تقبّل الله منك'
                    : 'ورد اليوم: ${_arDigits('$todayTarget')} صفحة تقريباً',
                style:  TextStyle(fontFamily: 'Tajawal', fontSize: 17, fontWeight: FontWeight.bold, color: _cream)),
            if (started && left > 0)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                    diff >= 0 ? 'أنت متقدم بـ ${_arDigits('$diff')} صفحة عن الخطة' : 'متأخر ${_arDigits('${-diff}')} صفحة، ورد اليوم يعوّضها تدريجياً',
                    style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, color: context.noorMutedFg)),
              ),
          ])),
          _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
             Text('أنهي الختمة في', style: TextStyle(fontFamily: 'Tajawal', color: _cream, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final d in _options)
                ChoiceChip(
                  label: Text('${_arDigits('$d')} يوم', style: const TextStyle(fontFamily: 'Tajawal')),
                  selected: _days == d,
                  selectedColor: _gold,
                          side:  BorderSide(color: NoorColors.accent.withValues(alpha: 0.4)),
                          backgroundColor:  NoorColors.accent.withValues(alpha: 0.08),
                          checkmarkColor:  NoorColors.bgA,
                  onSelected: (_) {
                    setState(() => _days = d);
                    _save();
                  },
                ),
            ]),
            const SizedBox(height: 8),
            Text('${_arDigits('$_perDay')} صفحة في اليوم لتختم في ${_arDigits('$_days')} يوماً',
                style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, color: context.noorMutedFg)),
          ])),
          _panel(Column(children: [
            Row(children: [
              for (final n in [1, 5, 10])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          side: BorderSide(color: _gold.withValues(alpha: 0.55)),
                          foregroundColor: _gold),
                      onPressed: left == 0 ? null : () => _add(n),
                      child: Text('+${_arDigits('$n')} صفحة',
                          style: const TextStyle(
                              fontFamily: 'Tajawal',
                              fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _read == 0 ? null : () => _add(-1),
                  child:  Text('تراجع صفحة', style: TextStyle(fontFamily: 'Tajawal', color: _gold)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _read = 0;
                      _start = '';
                    });
                    _save();
                  },
                  child:  Text('ابدأ ختمة جديدة', style: TextStyle(fontFamily: 'Tajawal', color: _gold)),
                ),
              ),
            ]),
          ])),
        ]),
      ),
    );
  }
}
