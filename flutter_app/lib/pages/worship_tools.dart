import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme.dart';

const _gold = Color(0xFFC19A6B);
const _cream = Color(0xFFE8D9B8);

String _arDigits(String s) {
  const d = '٠١٢٣٤٥٦٧٨٩';
  return s.replaceAllMapped(RegExp(r'\d'), (m) => d[int.parse(m[0]!)]);
}

double _num(String s) {
  const d = '٠١٢٣٤٥٦٧٨٩';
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
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [NoorColors.panel, NoorColors.panel2]),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x55C19A6B)),
      ),
      child: child,
    );

PreferredSizeWidget _bar(String t) => AppBar(
      backgroundColor: NoorColors.bgA,
      foregroundColor: _cream,
      title: Text(t, style: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
    );

// ───────────────────────── Zakat ─────────────────────────

class ZakatPage extends StatefulWidget {
  const ZakatPage({super.key});
  @override
  State<ZakatPage> createState() => _ZakatPageState();
}

class _ZakatPageState extends State<ZakatPage> {
  static const _keys = ['cash', 'gold', 'goldPrice', 'silver', 'silverPrice', 'trade', 'owedToMe', 'debts'];
  static const _labels = {
    'cash': 'النقد والمدخرات (في اليد والبنك)',
    'gold': 'وزن الذهب (جرام)',
    'goldPrice': 'سعر جرام الذهب عيار 24 اليوم',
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
        backgroundColor: NoorColors.bgA,
        appBar: _bar('حاسبة الزكاة'),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 30), children: [
          _panel(Text(
              'اكتب ما تملكه الآن. الزكاة 2.5٪ على المال الذي بلغ النصاب ومرّ عليه عام هجري كامل. الأسعار تكتبها أنت لأن التطبيق يعمل بلا إنترنت.',
              style: TextStyle(fontFamily: 'Tajawal', fontSize: 13, height: 1.7, color: context.noorMutedFg))),
          _panel(Column(children: [
            for (final k in _keys) ...[
              _field(k),
              if (k == 'gold')
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(children: [
                    const Text('عيار الذهب', style: TextStyle(fontFamily: 'Tajawal', color: _cream, fontSize: 13)),
                    const SizedBox(width: 12),
                    for (final kk in [24, 22, 21, 18])
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          label: Text(_arDigits('$kk'), style: const TextStyle(fontFamily: 'Tajawal')),
                          selected: _karat == kk,
                          selectedColor: _gold,
                          onSelected: (_) {
                            setState(() => _karat = kk);
                            _save();
                          },
                        ),
                      ),
                  ]),
                ),
            ],
          ])),
          _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('حساب النصاب بـ', style: TextStyle(fontFamily: 'Tajawal', color: _cream, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(children: [
              ChoiceChip(
                label: const Text('الذهب (85 جرام)', style: TextStyle(fontFamily: 'Tajawal')),
                selected: _byGold,
                selectedColor: _gold,
                onSelected: (_) {
                  setState(() => _byGold = true);
                  _save();
                },
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('الفضة (595 جرام)', style: TextStyle(fontFamily: 'Tajawal')),
                selected: !_byGold,
                selectedColor: _gold,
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
            const Divider(color: Color(0x33C19A6B), height: 22),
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

  Widget _row(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Expanded(child: Text(a, style: const TextStyle(fontFamily: 'Tajawal', color: _cream, fontSize: 14))),
          Text(b, style: const TextStyle(fontFamily: 'Tajawal', color: _gold, fontSize: 16, fontWeight: FontWeight.bold)),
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
          style: const TextStyle(fontFamily: 'Tajawal', color: _cream),
          decoration: InputDecoration(
            labelText: _labels[k],
            labelStyle: TextStyle(fontFamily: 'Tajawal', fontSize: 13, color: context.noorMutedFg),
            filled: true,
            fillColor: const Color(0x14C19A6B),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0x33C19A6B))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _gold)),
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
  static const _items = [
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
          title: Text('كم فاتك من $label؟', style: const TextStyle(fontFamily: 'Tajawal', color: _cream, fontSize: 16)),
          content: TextField(
            controller: c,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(fontFamily: 'Tajawal', color: _cream),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء', style: TextStyle(fontFamily: 'Tajawal'))),
            TextButton(
                onPressed: () => Navigator.pop(ctx, int.tryParse(c.text) ?? 0),
                child: const Text('حفظ', style: TextStyle(fontFamily: 'Tajawal', color: _gold))),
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
        backgroundColor: NoorColors.bgA,
        appBar: _bar('قضاء الفوائت'),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 30), children: [
          _panel(Column(children: [
            Text(remaining == 0 ? 'لا فوائت مسجلة' : 'المتبقي عليك',
                style: TextStyle(fontFamily: 'Tajawal', fontSize: 13, color: context.noorMutedFg)),
            if (remaining > 0)
              Text(_arDigits('$remaining'),
                  style: const TextStyle(fontFamily: 'Amiri', fontSize: 40, fontWeight: FontWeight.bold, color: _gold)),
            const SizedBox(height: 4),
            Text('اضغط على الرقم لتكتب عدد ما فاتك، ثم اضغط "قضيت" مع كل فرض تقضيه.',
                textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: context.noorMutedFg)),
          ])),
          for (final i in _items) _card(i.$1, i.$2),
        ]),
      ),
    );
  }

  Widget _card(String k, String label) {
    final left = _n[k]! - _done[k]!;
    final prog = _n[k] == 0 ? 0.0 : _done[k]! / _n[k]!;
    return _panel(Column(children: [
      Row(children: [
        Expanded(child: Text(label, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 16, fontWeight: FontWeight.bold, color: _cream))),
        InkWell(
          onTap: () => _setTotal(k, label),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(color: const Color(0x1FC19A6B), borderRadius: BorderRadius.circular(10)),
            child: Text(_arDigits('$left'),
                style: const TextStyle(fontFamily: 'Amiri', fontSize: 22, fontWeight: FontWeight.bold, color: _gold)),
          ),
        ),
      ]),
      const SizedBox(height: 10),
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(value: prog, minHeight: 5, backgroundColor: const Color(0x22C19A6B), color: _gold),
      ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _gold, foregroundColor: const Color(0xFF1A140C)),
            onPressed: left <= 0
                ? null
                : () {
                    setState(() => _done[k] = _done[k]! + 1);
                    _save(k);
                  },
            child: Text(k == 'fast' ? 'صمت يوماً' : 'قضيت', style: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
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
          icon: const Icon(Icons.undo_rounded, color: _gold),
        ),
      ]),
    ]));
  }
}
