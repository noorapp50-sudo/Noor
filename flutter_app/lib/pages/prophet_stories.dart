import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../clip_button.dart';
import '../theme.dart';
import '../ui_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'story_viewer.dart';

/// قصص الأنبياء — port of ProphetStories.tsx.
class ProphetStoriesPage extends StatefulWidget {
  const ProphetStoriesPage({super.key});

  @override
  State<ProphetStoriesPage> createState() => _ProphetStoriesPageState();
}

class _ProphetStoriesPageState extends State<ProphetStoriesPage> {
  static const _dhikr =
      'لَقَدْ كَانَ فِي قَصَصِهِمْ عِبْرَةٌ لِّأُولِي الْأَلْبَابِ ۝ يوسف: ١١١';

  List<Map<String, dynamic>> _prophets = [];
  Map<String, dynamic>? _selected;
  List<Map<String, dynamic>> _events = [];
  bool _metaLoading = true;
  bool _loading = false;
  String _search = '';
  Set<int> _read = {};

  final _sc = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadMeta();
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  /// Screenshot helper (web): ?scroll=420 opens the page already scrolled.
  void _demoScroll() {
    final px = double.tryParse(Uri.base.queryParameters['scroll'] ?? '');
    if (px == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_sc.hasClients) return;
      _sc.jumpTo(px.clamp(0, _sc.position.maxScrollExtent));
    });
  }

  Future<void> _loadMeta() async {
    try {
      final raw =
          await rootBundle.loadString('assets/data/prophets-meta.json');
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      list.sort(
          (a, b) => (a['order'] as int).compareTo(b['order'] as int));
      setState(() {
        _prophets = list;
        _selected = list.isNotEmpty ? list.first : null;
        _metaLoading = false;
      });
      _loadEvents();
    } catch (_) {
      if (mounted) setState(() => _metaLoading = false);
    }
  }

  Future<void> _loadEvents() async {
    final p = _selected;
    if (p == null) return;
    setState(() {
      _loading = true;
      _events = [];
      _search = '';
    });
    try {
      final raw = await rootBundle
          .loadString('assets/data/prophet-${p['id']}.json');
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      if (mounted) {
        setState(() {
          _events = list;
          _loading = false;
        });
        _loadRead();
        final dv = int.tryParse(Uri.base.queryParameters['viewer'] ?? '');
        if (dv != null) WidgetsBinding.instance.addPostFrameCallback((_) => _open(dv));
        _demoScroll();
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadRead() async {
    final sp = await SharedPreferences.getInstance();
    final id = _selected?['id'];
    final r = <int>{};
    for (final e in _events) {
      if (sp.getBool('noor_story_read_${id}_${e['id']}') == true) r.add((e['id'] as num).toInt());
    }
    if (mounted) setState(() => _read = r);
  }

  static String _ar(int n) => n.toString().replaceAllMapped(RegExp(r'\d'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m.group(0)!)]);

  String _img(Map<String, dynamic> e) {
    final n = (e['id'] as num).toInt();
    return '${e['prophet']}_${(n == 1 ? 2 : n).toString().padLeft(2, '0')}';
  }

  List<Color> _gradient(String css) {
    final m = RegExp(r'#([0-9a-fA-F]{6})')
        .allMatches(css)
        .map((e) => Color(0xFF000000 + int.parse(e.group(1)!, radix: 16)))
        .toList();
    return m.length >= 2 ? m : [ NoorColors.border,  NoorColors.card];
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.trim();
    final filtered = q.isEmpty
        ? _events
        : _events.where((e) => (e['title'] as String).contains(q) || (e['text'] as String).contains(q)).toList();
    final sel = _selected;

    return Scaffold(
      backgroundColor: noorPhotoBg( NoorColors.bgA),
      body: SafeArea(
        bottom: false,
        // Same rule as التاريخ الإسلامي: one continuous page, the prophet row
        // and the search field travel with the story timeline.
        child: ListView(
          controller: _sc,
          padding: EdgeInsets.zero,
          children: [
            NoorHero(
              title: 'قصص الأنبياء',
              subtitle: 'ابن كثير • تحقيق د. مصطفى عبد الواحد',
              icon: Icons.auto_stories_rounded,
              chips: _metaLoading ? const [] : ['${_ar(_prophets.length)} نبياً', 'نصوص كاملة بلا إنترنت'],
            ),
            if (!_metaLoading)
              SizedBox(
                height: 128,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                  itemCount: _prophets.length,
                  separatorBuilder: (_, __) => const SizedBox(width: kEraCardGap),
                  itemBuilder: (_, i) {
                    final p = _prophets[i];
                    final active = sel?['id'] == p['id'];
                    final name = p['name'] as String;
                    return GestureDetector(
                      onTap: () {
                        if (active) return;
                        setState(() => _selected = p);
                        _loadEvents();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: active ? 150 : 120,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(kEraCardRadius),
                          boxShadow: [if (active)  BoxShadow(color: NoorColors.accent.withValues(alpha: 0.4), blurRadius: 16)],
                        ),
                        foregroundDecoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(kEraCardRadius),
                          border: Border.all(
                              color: active ? kGold :  NoorColors.accentSoft.withValues(alpha: 0.33),
                              width: kEraCardBorder),
                        ),
                        child: Stack(fit: StackFit.expand, children: [
                          Image.asset('assets/images/stories/${p['id']}_02.webp',
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => DecoratedBox(
                                  decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: _gradient(p['color'] as String))))),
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
                                  Text(name,
                                      maxLines: 2,
                                      style: TextStyle(
                                          fontFamily: 'Amiri',
                                          fontSize: active ? 18 : 16,
                                          fontWeight: FontWeight.bold,
                                          height: 1.2,
                                          color: active
                                              ? (context.isDark
                                                  ? kGold
                                                  : const Color(0xFFE9CE93))
                                              : const Color(0xFFF4EBD9))),
                                  Text(p['title'] as String,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:  TextStyle(
                                          fontFamily: 'Tajawal', fontSize: 10.5, color: const Color(0xD9E3D6BC))),
                                ]),
                          ),
                        ]),
                      ),
                    );
                  },
                ),
              ),
            if (sel != null && !_loading)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(kEraCardRadius + 6),
                  child: Container(
                    height: 150,
                    decoration: BoxDecoration(
                        border: Border.all(color:  NoorColors.accentSoft.withValues(alpha: 0.4)),
                        borderRadius: BorderRadius.circular(kEraCardRadius + 6)),
                    child: Stack(fit: StackFit.expand, children: [
                      if (_events.length > 1)
                        Image.asset('assets/images/stories/${_img(_events[1])}.webp',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const SizedBox()),
                       DecoratedBox(
                          decoration: BoxDecoration(
                              gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: context.isDark
                                      ? [const Color(0x33000000), NoorColors.card.withValues(alpha: 0.9)]
                                      : [const Color(0xB3160F07), const Color(0xE6160F07)]))),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                goldChip('${_ar(_read.length)} / ${_ar(_events.length)} مقروءة',
                                    ink: context.isDark
                                        ? null
                                        : const Color(0xFFE9CE93)),
                                const SizedBox(height: 6),
                                Text('ذُكر في القرآن ${_ar((sel['quranCount'] as num).toInt())} مرة',
                                    style:  TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: const Color(0xFFF1E7D3))),
                              ]),
                          const Spacer(),
                          Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text('${sel['name']}  عليه السلام',
                                    style:  TextStyle(
                                        fontFamily: 'Amiri',
                                        fontSize: 28,
                                        fontWeight: FontWeight.bold,
                                        color: context.isDark ? kGold : const Color(0xFFE9CE93),
                                        shadows: [Shadow(color: Colors.black87, blurRadius: 10)])),
                                Text(sel['title'] as String,
                                    style:  TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, color: const Color(0xFFE9DFC9))),
                                const SizedBox(height: 6),
                                InkWell(
                                  onTap: () => _open(_events.length > 1 ? 1 : 0),
                                  borderRadius: BorderRadius.circular(18),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                    decoration: BoxDecoration(
                                        gradient:  LinearGradient(
                                            colors: [NoorColors.accentSoft, NoorColors.border]),
                                        borderRadius: BorderRadius.circular(18)),
                                    child:  Row(mainAxisSize: MainAxisSize.min, children: [
                                      Icon(Icons.play_arrow_rounded,
                                          size: 18,
                                          color: const Color(0xFF2A1A08)),
                                      SizedBox(width: 4),
                                      Text('ابدأ القصة',
                                          style: TextStyle(
                                              fontFamily: 'Tajawal',
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w800,
                                              color: const Color(0xFF2A1A08))),
                                    ]),
                                  ),
                                ),
                              ]),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: noorSearch('ابحث في القصة...', (v) => setState(() => _search = v)),
            ),
            if (_loading || _metaLoading)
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
                  for (var i = 0; i < filtered.length; i++)
                    TimelineRow(
                      first: i == 0,
                      last: i == filtered.length - 1,
                      badge: timelineDot(_ar(i + 1)),
                      child: _eventCard(filtered[i]),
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

  Widget _eventCard(Map<String, dynamic> item) {
    final text = item['text'] as String;
    final n = (item['id'] as num).toInt();
    final read = _read.contains(n);
    return GestureDetector(
      onTap: () => _open(_events.indexWhere((e) => e['id'] == item['id'])),
      child: Container(
        height: 112,
        decoration: noorCardDeco(radius: 20, active: read),
        clipBehavior: Clip.antiAlias,
        child: Row(children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(item['title'] as String,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style:  TextStyle(fontFamily: 'Tajawal', fontSize: 15, fontWeight: FontWeight.w800, height: 1.4, color: kCream)),
                if (text.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style:  TextStyle(fontFamily: 'Tajawal', fontSize: 12, height: 1.6, color: kMuted)),
                  ),
              ]),
            ),
          ),
          SizedBox(
            width: 124,
            child: Stack(fit: StackFit.expand, children: [
              Image.asset('assets/images/stories/${_img(item)}.webp', fit: BoxFit.cover, errorBuilder: (_, __, ___) =>  ColoredBox(color: NoorColors.panel)),
               DecoratedBox(
                  decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.centerRight, end: Alignment.centerLeft, colors: [Color(0x00000000), NoorColors.card.withValues(alpha: 0.8)]))),
              Positioned(
                bottom: 8,
                left: 8,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(shape: BoxShape.circle, color:  NoorColors.card.withValues(alpha: 0.8), border: Border.all(color: kGold)),
                  child: Icon(read ? Icons.check_rounded : ((item['id'] as num).toInt() == 1 ? Icons.article_rounded : Icons.play_arrow_rounded), size: 18, color: kGold),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Future<void> _open(int index) async {
    await Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, a, __) => FadeTransition(
          opacity: a,
          child: StoryViewerPage(
            prophetId: _selected!['id'] as String,
            prophetName: _selected!['name'] as String,
            events: _events,
            start: index,
            audioDir: 'audio/prophets',
            audioKey: (e) => 'audio/prophets/${e['prophet']}_${(e['id'] as num).toInt().toString().padLeft(2, '0')}.ogg',
            imageKey: _img,
            readPrefix: 'noor_story_read_${_selected!['id']}',
          ),
        ),
      ),
    );
    _loadRead();
  }

}
