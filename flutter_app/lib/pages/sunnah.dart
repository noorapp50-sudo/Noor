import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme.dart';
import '../ui_kit.dart';

/// سنن النبي ﷺ — category tiles, sub-category grid, expandable sunnah cards.
class SunnahPage extends StatefulWidget {
  const SunnahPage({super.key});

  @override
  State<SunnahPage> createState() => _SunnahPageState();
}

class _SunnahPageState extends State<SunnahPage> {
  static final _catGradients = <String, List<Color>>{
    'general': [NoorColors.accent, NoorColors.accentDeep],
    'mosque': [NoorColors.accentSoft, NoorColors.accentDeep],
    'adhkar': [NoorColors.accent, NoorColors.accent2],
    'sleep': [NoorColors.accentDeep, NoorColors.accent2],
    'travel': [NoorColors.accentSoft, NoorColors.accent],
  };
  static const _catIcons = <String, IconData>{
    'general': Icons.wb_sunny_rounded,
    'mosque': Icons.mosque_rounded,
    'adhkar': Icons.auto_stories_rounded,
    'sleep': Icons.nightlight_round,
    'travel': Icons.flight_takeoff_rounded,
  };
  static const _catContentKey = <String, String>{
    'general': 'عام',
    'mosque': 'المسجد',
    'adhkar': 'الأذكار',
    'sleep': 'النوم',
    'travel': 'السفر',
  };

  Map<String, dynamic>? _data;
  String _activeCat = 'general';
  String? _activeSubcat;

  @override
  void initState() {
    super.initState();
    rootBundle.loadString('assets/data/sunnah.json').then((raw) {
      if (mounted) setState(() => _data = jsonDecode(raw));
    });
  }

  static String _ar(int n) => n.toString().replaceAllMapped(RegExp(r'\d'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m.group(0)!)]);

  @override
  Widget build(BuildContext context) {
    final cats = (_data?['categories'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    final content = (_data?['content'] as Map?)?.cast<String, dynamic>() ?? const {};
    final catContent = (content[_catContentKey[_activeCat] ?? ''] as Map?)?.cast<String, dynamic>() ?? const {};
    final subcats = catContent.keys.toList();
    final sub = (_activeSubcat != null && catContent.containsKey(_activeSubcat)) ? _activeSubcat : (subcats.isNotEmpty ? subcats.first : null);
    final items = sub != null ? ((catContent[sub] as List?)?.cast<Map<String, dynamic>>() ?? const <Map<String, dynamic>>[]) : const <Map<String, dynamic>>[];
    final total = content.values.fold<int>(0, (a, c) => a + (c as Map).values.fold<int>(0, (b, l) => b + (l as List).length));
    final grad = _catGradients[_activeCat] ?? _catGradients['general']!;

    return Scaffold(
      backgroundColor: noorPhotoBg( NoorColors.bgA),
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          NoorHero(
            title: 'سنن النبي',
            subtitle: 'اقتداءً بهدي المصطفى، صلى الله عليه وسلم',
            icon: Icons.menu_book_rounded,
            chips: [if (total > 0) '${_ar(total)} سنة', '${_ar(cats.length)} أبواب'],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
              children: [
                SizedBox(
                  height: 104,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: cats.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, i) {
                      final c = cats[i];
                      final id = c['id'] as String;
                      final active = id == _activeCat;
                      return GestureDetector(
                        onTap: () => setState(() {
                          _activeCat = id;
                          _activeSubcat = null;
                        }),
                        child: SizedBox(
                          width: 86,
                          child: Column(children: [
                            Medallion(icon: _catIcons[id] ?? Icons.star_rounded, colors: _catGradients[id] ?? grad, size: active ? 66 : 58, selected: active),
                            const SizedBox(height: 8),
                            Text(c['label'] as String,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, fontWeight: active ? FontWeight.w800 : FontWeight.w500, color: active ? kGold : kMuted)),
                          ]),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                if (subcats.length > 1) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text('الأبواب', style: TextStyle(fontFamily: 'Amiri', fontSize: 20, fontWeight: FontWeight.bold, color: grad.first.withValues(alpha: 1) == grad.first ? kGold : kGold)),
                  ),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 2.7,
                    children: [
                      for (final s in subcats)
                        GestureDetector(
                          onTap: () => setState(() => _activeSubcat = s),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: noorCardDeco(radius: 16, active: s == sub),
                            child: Row(children: [
                              Expanded(
                                  child: Text(s,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontFamily: 'Tajawal', fontSize: 13.5, fontWeight: FontWeight.w800, color: s == sub ? kGold : kCream))),
                              Container(
                                width: 26,
                                height: 26,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: grad), border: Border.all(color:  NoorColors.accentSoft.withValues(alpha: 0.4))),
                                child: Text(_ar((catContent[s] as List).length), style:  TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, fontWeight: FontWeight.w800, color: Colors.white)),
                              ),
                            ]),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                ],
                if (sub != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(children: [
                      goldText(sub, const TextStyle(fontFamily: 'Amiri', fontSize: 24, fontWeight: FontWeight.bold)),
                      const Spacer(),
                      goldChip('${_ar(items.length)} سنة'),
                    ]),
                  ),
                for (var i = 0; i < items.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _SunnahCard(key: ValueKey('$_activeCat$sub$i'), item: items[i], index: i + 1, grad: grad),
                  ),
                if (_data == null)  Padding(padding: EdgeInsets.only(top: 60), child: Center(child: CircularProgressIndicator(color: kGold))),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

class _SunnahCard extends StatefulWidget {
  final Map<String, dynamic> item;
  final int index;
  final List<Color> grad;
  const _SunnahCard({super.key, required this.item, required this.index, required this.grad});

  @override
  State<_SunnahCard> createState() => _SunnahCardState();
}

class _SunnahCardState extends State<_SunnahCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: noorCardDeco(radius: 20, active: _open),
      child: Column(children: [
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: widget.grad), border: Border.all(color: kGold, width: 1.2)),
                child: Text('${widget.index}'.replaceAllMapped(RegExp(r'\d'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m.group(0)!)]),
                    style:  TextStyle(fontFamily: 'Tajawal', fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item['title'] as String, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 14.5, fontWeight: FontWeight.w800, height: 1.4, color: kCream)),
                  if (!_open)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(item['description'] as String, maxLines: 1, overflow: TextOverflow.ellipsis, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: kMuted)),
                    ),
                ]),
              ),
              AnimatedRotation(turns: _open ? 0.5 : 0, duration: const Duration(milliseconds: 220), child:  Icon(Icons.keyboard_arrow_down_rounded, size: 24, color: kGoldDeep)),
            ]),
          ),
        ),
        if (_open)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(height: 1, color:  NoorColors.accentSoft.withValues(alpha: 0.13)),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                decoration: BoxDecoration(
                  color:  NoorColors.accent.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(16),
                  border:  BorderDirectional(end: BorderSide(color: kGold, width: 3)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                   Text('❝', style: TextStyle(fontSize: 28, height: 1, color: kGold)),
                  Text(item['hadith'] as String, style:  TextStyle(fontFamily: 'Amiri', fontSize: 16.5, height: 1.9, color: NoorColors.fg)),
                  const SizedBox(height: 6),
                  Text('— ${item['source']}', style:  TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: kMuted)),
                ]),
              ),
              const SizedBox(height: 12),
               Text('كيف تطبّقها', style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, fontWeight: FontWeight.w800, color: kGoldDeep)),
              const SizedBox(height: 4),
              Text(item['description'] as String, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 13.5, height: 1.8, color: NoorColors.accentSoft)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(color: const Color(0x2622C55E), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0x5522C55E))),
                child: Row(children: [
                   Icon(Icons.star_rounded, size: 18, color: NoorColors.mutedFg),
                  const SizedBox(width: 8),
                  Expanded(child: Text(item['reward'] as String, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 13, fontWeight: FontWeight.w800, color: NoorColors.fg))),
                ]),
              ),
            ]),
          ),
      ]),
    );
  }
}
