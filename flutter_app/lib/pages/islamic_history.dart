import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../pack_audio.dart';
import '../theme.dart';
import '../ui_kit.dart';
import 'story_viewer.dart';

/// التاريخ الإسلامي — port of IslamicHistory.tsx.
class IslamicHistoryPage extends StatefulWidget {
  const IslamicHistoryPage({super.key});

  @override
  State<IslamicHistoryPage> createState() => _IslamicHistoryPageState();
}

class _EraCfg {
  final String id, label, sub;
  final List<Color> grad;
  final int chunks, total;
  const _EraCfg(this.id, this.label, this.sub, this.grad, this.chunks, this.total);
}

class _IslamicHistoryPageState extends State<IslamicHistoryPage> {
  static final _eras = <_EraCfg>[
    _EraCfg('seerah', 'السيرة النبوية', 'من المولد الشريف حتى الوفاة الشريفة',
        [NoorColors.border, NoorColors.card], 1, 142),
    _EraCfg('rashidun', 'الخلفاء الراشدون', 'من ١١ إلى ٤٠ هـ',
        [NoorColors.border, NoorColors.secondary], 1, 118),
    _EraCfg('umayyad', 'الدولة الأموية', 'من ٤١ إلى ١٣٢ هـ',
        [NoorColors.border, NoorColors.panel2], 1, 217),
    _EraCfg('abbasid', 'الدولة العباسية', 'من ١٣٢ إلى ٦٥٦ هـ',
        [Color(0xFF3A1A5C), NoorColors.card], 4, 1932),
    _EraCfg('ayyubid', 'الدولة الأيوبية', 'من ٥٦٧ إلى ٦٤٨ هـ',
        [NoorColors.border, NoorColors.panel2], 1, 207),
    _EraCfg('mamluk', 'دولة المماليك', 'من ٦٤٨ إلى ٩٢٣ هـ',
        [NoorColors.border, NoorColors.panel2], 2, 870),
    _EraCfg('ottoman', 'الدولة العثمانية', 'من ٦٩٩ إلى ١٣٤٢ هـ',
        [NoorColors.secondary, NoorColors.bg], 3, 1489),
  ];
  static const _pageSize = 50;
  static const _dhikr =
      'إِنَّ فِي ذَٰلِكَ لَذِكْرَىٰ لِمَن كَانَ لَهُ قَلْبٌ أَوْ أَلْقَى السَّمْعَ وَهُوَ شَهِيدٌ ۝ ق: ٣٧';

  _EraCfg _era = _eras.first;
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  bool _loadingMore = false;
  String _search = '';
  int _page = 1;
  int _chunk = 1;
  final _sc = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadEra();
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  /// Screenshot helper (web): ?scroll=420 opens the page already scrolled, so a
  /// render can show that the top block travels with the page.
  void _demoScroll() {
    final px = double.tryParse(Uri.base.queryParameters['scroll'] ?? '');
    if (px == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_sc.hasClients) return;
      _sc.jumpTo(px.clamp(0, _sc.position.maxScrollExtent));
    });
  }

  String _eraUrl(_EraCfg era, int chunk) => era.chunks == 1
      ? 'assets/data/history-${era.id}.json'
      : 'assets/data/history-${era.id}-$chunk.json';

  Future<void> _loadEra() async {
    setState(() {
      _loading = true;
      _items = [];
      _page = 1;
      _chunk = 1;
    });
    try {
      final raw = await rootBundle.loadString(_eraUrl(_era, 1));
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      if (mounted) {
        setState(() {
          _items = list;
          _loading = false;
        });
        final dv = int.tryParse(Uri.base.queryParameters['viewer'] ?? '');
        if (dv != null) WidgetsBinding.instance.addPostFrameCallback((_) => _open(_items, dv));
        _demoScroll();
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadNextChunk() async {
    final next = _chunk + 1;
    if (next > _era.chunks) return;
    setState(() => _loadingMore = true);
    try {
      final raw = await rootBundle.loadString(_eraUrl(_era, next));
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      if (mounted) {
        setState(() {
          _items = [..._items, ...list];
          _chunk = next;
          _loadingMore = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  static String _ar(int n) => n.toString().replaceAllMapped(RegExp(r'\d'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m.group(0)!)]);

  String _img(Map<String, dynamic> e) => '${_era.id}_${1 + ((e['id'] as num).toInt().abs() % 6)}';

  void _open(List<Map<String, dynamic>> list, int i) {
    final seerah = _era.id == 'seerah';
    Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, a, __) => FadeTransition(
          opacity: a,
          child: StoryViewerPage(
            prophetId: _era.id,
            prophetName: _era.label,
            events: list,
            start: i,
            audioDir: 'audio/seerah',
            audioKey: (e) => 'audio/seerah/s${(e['id'] as num).toInt()}_01.ogg',
            imageKey: _img,
            readPrefix: 'noor_hist_read_${_era.id}',
            imageDir: 'assets/images/history',
            chipSuffix: '',
            showDock: false,
            footer: (e) => seerah
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: AudioClipButton(
                        keys: [for (var n = 1; n <= 16; n++) 'audio/seerah/s${(e['id'] as num).toInt()}_${n.toString().padLeft(2, '0')}.ogg'],
                        label: 'استمع للحدث'),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.trim();
    final filtered = q.isEmpty
        ? _items
        : _items.where((i) => (i['title'] as String).contains(q) || (i['text'] as String).contains(q)).toList();
    final visible = filtered.take(_page * _pageSize).toList();
    final hasMoreInMemory = visible.length < filtered.length;
    final hasMoreChunks = q.isEmpty && _chunk < _era.chunks;
    final hasMore = hasMoreInMemory || hasMoreChunks;
    final remaining = hasMoreInMemory ? filtered.length - visible.length : (hasMoreChunks ? _era.total - _items.length : 0);

    return Scaffold(
      backgroundColor: noorPhotoBg( NoorColors.bgA),
      body: SafeArea(
        bottom: false,
        // One continuous page: the eras carousel, the era line and the search
        // field scroll away with the timeline instead of being pinned above it.
        child: ListView(
          controller: _sc,
          padding: EdgeInsets.zero,
          children: [
            NoorHero(
              title: 'التاريخ الإسلامي',
              subtitle: 'من المولد النبوي إلى الخلافة العثمانية',
              icon: Icons.account_balance_rounded,
              chips: ['${_ar(_eras.length)} عصور', '${_ar(_eras.fold<int>(0, (a, e) => a + e.total))} حدثاً'],
            ),
            SizedBox(
              height: 128,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                itemCount: _eras.length,
                separatorBuilder: (_, __) => const SizedBox(width: kEraCardGap),
                itemBuilder: (_, i) {
                  final e = _eras[i];
                  final active = e.id == _era.id;
                  return GestureDetector(
                    onTap: () {
                      if (active) return;
                      setState(() => _era = e);
                      _loadEra();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: active ? 150 : 120,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(kEraCardRadius),
                        boxShadow: [if (active)  BoxShadow(color: NoorColors.accent.withValues(alpha: 0.4), blurRadius: 16)],
                      ),
                      // The border rides on top of the clipped image at the same
                      // radius, so the picture edge and the card edge are one line.
                      foregroundDecoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(kEraCardRadius),
                        border: Border.all(
                            color: active ? kGold :  NoorColors.accentSoft.withValues(alpha: 0.33),
                            width: kEraCardBorder),
                      ),
                      child: Stack(fit: StackFit.expand, children: [
                        Image.asset('assets/images/history/${e.id}_1.webp',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => ColoredBox(color: e.grad.first)),
                        DecoratedBox(
                            decoration: BoxDecoration(
                                gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: active ? 0.7 : 0.85)
                                ]))),
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(e.label,
                                    maxLines: 2,
                                    style: TextStyle(
                                        fontFamily: 'Amiri',
                                        fontSize: active ? 18 : 16,
                                        fontWeight: FontWeight.bold,
                                        height: 1.2,
                                        color: active ? kGold : kCream)),
                                Text('${_ar(e.total)} حدث',
                                    style:  TextStyle(fontFamily: 'Tajawal', fontSize: 10.5, color: kMuted)),
                              ]),
                        ),
                      ]),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
              child: Row(children: [
                Expanded(child: Text(_era.sub, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, color: kMuted))),
                goldChip(_loading ? '...' : '${_ar(filtered.length)} محمّل'),
              ]),
            ),
            Padding(padding: const EdgeInsets.fromLTRB(16, 6, 16, 8), child: noorSearch('ابحث في ${_era.label}...', (v) => setState(() { _search = v; _page = 1; }))),
            if (_loading)
               Padding(
                  padding: EdgeInsets.symmetric(vertical: 60),
                  child: Center(child: CircularProgressIndicator(color: kGold)))
            else if (filtered.isEmpty)
               Padding(
                  padding: EdgeInsets.symmetric(vertical: 60),
                  child: Center(
                      child: Text('لا توجد نتائج',
                          style: TextStyle(fontFamily: 'Tajawal', color: kMuted))))
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 16, 0),
                child: Column(children: [
                  for (var i = 0; i < visible.length; i++)
                    TimelineRow(
                      first: i == 0,
                      last: i == visible.length - 1 && !hasMore,
                      badge: timelineDot(_ar(i + 1)),
                      child: _card(visible, i),
                    ),
                  if (hasMore)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Center(
                        child: OutlinedButton(
                          onPressed: _loadingMore
                              ? null
                              : () {
                                  if (hasMoreInMemory) {
                                    setState(() => _page++);
                                  } else {
                                    _loadNextChunk();
                                  }
                                },
                          style: OutlinedButton.styleFrom(
                              side:  BorderSide(color: kGoldDeep),
                              shape: const StadiumBorder()),
                          child: Text(_loadingMore ? 'جارٍ التحميل...' : 'عرض المزيد (${_ar(remaining)})',
                              style:  TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, color: kGold)),
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                   Text(_dhikr,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontFamily: 'Amiri', fontSize: 15, height: 2, color: kMuted)),
                ]),
              ),
            const SizedBox(height: 110),
          ],
        ),
      ),
    );
  }

  Widget _card(List<Map<String, dynamic>> list, int i) {
    final item = list[i];
    final text = item['text'] as String;
    return GestureDetector(
      onTap: () => _open(list, i),
      child: Container(
        height: 112,
        decoration: noorCardDeco(radius: 20),
        clipBehavior: Clip.antiAlias,
        child: Row(children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                if ((item['date'] as String).isNotEmpty)
                  Text(_fmtDate(item['date'] as String),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:  TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, fontWeight: FontWeight.w800, color: kGold)),
                const SizedBox(height: 5),
                Text(item['title'] as String,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style:  TextStyle(fontFamily: 'Tajawal', fontSize: 14.5, fontWeight: FontWeight.w800, height: 1.4, color: kCream)),
                Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: kMuted)),
              ]),
            ),
          ),
          SizedBox(
            width: 104,
            child: Stack(fit: StackFit.expand, children: [
              Image.asset('assets/images/history/${_img(item)}.webp', fit: BoxFit.cover, errorBuilder: (_, __, ___) =>  ColoredBox(color: NoorColors.panel)),
               DecoratedBox(
                  decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.centerRight, end: Alignment.centerLeft, colors: [
                    Color(0x00000000),
                    (context.isDark ? NoorColors.card : NoorColors.panel2)
                        .withValues(alpha: context.isDark ? 0.8 : 0.35)
                  ]))),
            ]),
          ),
        ]),
      ),
    );
  }
}


/// "العام الهجري :53ق ه | الشهر القمري : صفر | العام الميلادي :571" -> "53 ق.هـ · صفر · 571 م"
String _fmtDate(String raw) {
  String? hy, mo, gy;
  for (final part in raw.split('|')) {
    final i = part.indexOf(':');
    if (i < 0) continue;
    final k = part.substring(0, i).trim();
    final v = part.substring(i + 1).trim();
    if (k.contains('الهجري')) hy = v;
    else if (k.contains('القمري')) mo = v;
    else if (k.contains('الميلادي')) gy = v;
  }
  if (hy == null && gy == null) return raw;
  final out = <String>[];
  if (hy != null) {
    final before = hy.contains('ق');
    final n = hy.replaceAll(RegExp(r'[^0-9]'), '');
    out.add(before ? '${arNum(n)} ق.هـ' : '${arNum(n)} هـ');
  }
  if (mo != null && mo.isNotEmpty) out.add(mo);
  if (gy != null) out.add('${arNum(gy.replaceAll(RegExp(r'[^0-9]'), ''))} م');
  return out.join(' · ');
}
