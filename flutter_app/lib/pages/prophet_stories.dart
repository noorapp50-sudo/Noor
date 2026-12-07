import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../clip_button.dart';
import '../theme.dart';

/// قصص الأنبياء — port of ProphetStories.tsx.
class ProphetStoriesPage extends StatefulWidget {
  const ProphetStoriesPage({super.key});

  @override
  State<ProphetStoriesPage> createState() => _ProphetStoriesPageState();
}

class _ProphetStoriesPageState extends State<ProphetStoriesPage> {
  static const _dhikr =
      'لَقَدْ كَانَ فِي قَصَصِهِمْ عِبْرَةٌ لِّأُولِي الْأَلْبَابِ ۝ يوسف: 111';

  List<Map<String, dynamic>> _prophets = [];
  Map<String, dynamic>? _selected;
  List<Map<String, dynamic>> _events = [];
  bool _metaLoading = true;
  bool _loading = false;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _loadMeta();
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
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Color> _gradient(String css) {
    final m = RegExp(r'#([0-9a-fA-F]{6})')
        .allMatches(css)
        .map((e) => Color(0xFF000000 + int.parse(e.group(1)!, radix: 16)))
        .toList();
    return m.length >= 2 ? m : [const Color(0xFF1B4332), const Color(0xFF0D2B1E)];
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final bg = dark ? NoorColors.bgB : const Color(0xFFFDFBF0);
    final cardBg = dark ? NoorColors.bgA : Colors.white;
    final border = dark
        ? const Color(0xFFC19A6B).withValues(alpha: 0.15)
        : const Color(0xFFC19A6B).withValues(alpha: 0.2);
    final textPrimary =
        dark ? const Color(0xFFD4B483) : const Color(0xFF5D4037);
    final textSec = dark ? const Color(0xFF8B6B3D) : const Color(0xFF9E7B4A);

    final q = _search.trim();
    final filtered = q.isEmpty
        ? _events
        : _events
            .where((e) =>
                (e['title'] as String).contains(q) ||
                (e['text'] as String).contains(q))
            .toList();

    return Scaffold(
      backgroundColor: noorPhotoBg(bg),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF2B2113), Color(0xFF14100A)]),
                border: const Border(bottom: BorderSide(color: Color(0x55E8C98F)))),
              child: Column(
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: const Color(0xFFC19A6B)
                                .withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.arrow_forward,
                              size: 18, color: Color(0xFFC19A6B)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('قصص الأنبياء',
                                style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFE8C98F))),
                            Text(
                                _metaLoading
                                    ? 'جارٍ التحميل...'
                                    : 'ابن كثير • تحقيق د. مصطفى عبد الواحد',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontSize: 11,
                                    color: textSec)),
                          ],
                        ),
                      ),
                      const Icon(Icons.menu_book,
                          size: 22, color: Color(0xFFC19A6B)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    onChanged: (v) => setState(() => _search = v),
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 14,
                        color: textPrimary),
                    decoration: InputDecoration(
                      hintText: 'ابحث في القصة...',
                      hintStyle: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 13,
                          color: textSec),
                      prefixIcon: const Icon(Icons.search,
                          size: 17, color: Color(0x99C19A6B)),
                      filled: true,
                      fillColor: dark
                          ? NoorColors.bgA
                          : const Color(0xFFF5EDD8),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                            color: Color(0xFFC19A6B), width: 1.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Prophet tabs
            if (!_metaLoading)
              SizedBox(
                height: 54,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: _prophets.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final p = _prophets[i];
                    final active = _selected?['id'] == p['id'];
                    return GestureDetector(
                      onTap: () {
                        if (active) return;
                        setState(() => _selected = p);
                        _loadEvents();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          gradient: active
                              ? LinearGradient(
                                  colors: _gradient(p['color'] as String),
                                  begin: Alignment.topRight,
                                  end: Alignment.bottomLeft)
                              : null,
                          color: active
                              ? null
                              : const Color(0xFFC19A6B)
                                  .withValues(alpha: dark ? 0.08 : 0.1),
                          borderRadius: BorderRadius.circular(14),
                          border:
                              active ? null : Border.all(color: border),
                        ),
                        child: Center(
                          child: Text(p['name'] as String,
                              style: TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: active
                                      ? Colors.white
                                      : (dark
                                          ? const Color(0xFFC19A6B)
                                          : const Color(0xFF8B6B3D)))),
                        ),
                      ),
                    );
                  },
                ),
              ),
            // Prophet subtitle
            if (!_loading && _selected != null)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_selected!['title'] as String,
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 11,
                            color: textSec)),
                    Text('ذُكر في القرآن ${_selected!['quranCount']} مرة',
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 11,
                            color: textSec)),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            Expanded(
              child: _loading || _metaLoading
                  ? Center(
                      child: CircularProgressIndicator(
                          color: NoorColors.primary))
                  : filtered.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.menu_book,
                                  size: 32, color: Color(0x80C19A6B)),
                              const SizedBox(height: 8),
                              Text('لا توجد نتائج',
                                  style: TextStyle(
                                      fontFamily: 'Tajawal',
                                      fontSize: 13,
                                      color: textSec)),
                            ],
                          ),
                        )
                      : ListView(
                          padding:
                              const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          children: [
                            for (final item in filtered)
                              Padding(
                                padding:
                                    const EdgeInsets.only(bottom: 10),
                                child: _eventCard(
                                    item, cardBg, border, textPrimary, dark),
                              ),
                            const SizedBox(height: 12),
                            Container(
                              height: 1,
                              margin: const EdgeInsets.symmetric(
                                  vertical: 8),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: [
                                  Colors.transparent,
                                  border,
                                  Colors.transparent,
                                ]),
                              ),
                            ),
                            Text(_dhikr,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 14,
                                    height: 2,
                                    color: dark
                                        ? const Color(0xFF8B6B3D)
                                        : const Color(0xFFB8946A))),
                          ],
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _eventCard(Map<String, dynamic> item, Color cardBg, Color border,
      Color textPrimary, bool dark) {
    final text = item['text'] as String;
    return GestureDetector(
      onTap: () => _showEvent(item),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item['title'] as String,
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          height: 1.4,
                          color: textPrimary)),
                  if (text.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        text.length > 120
                            ? '${text.substring(0, 120)}...'
                            : text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 11,
                            height: 1.6,
                            color: dark
                                ? const Color(0xFF7A6040)
                                : const Color(0xFFA08060)),
                      ),
                    ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Icon(Icons.chevron_left,
                  size: 16, color: Color(0x80C19A6B)),
            ),
          ],
        ),
      ),
    );
  }

  void _showEvent(Map<String, dynamic> item) {
    final dark = context.isDark;
    final bg = dark ? NoorColors.bgA : const Color(0xFFFDFBF0);
    final border = dark
        ? const Color(0xFFC19A6B).withValues(alpha: 0.2)
        : const Color(0xFFC19A6B).withValues(alpha: 0.25);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.82),
        decoration: BoxDecoration(
          color: bg,
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: const Color(0x66C19A6B),
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                    border:
                        Border(bottom: BorderSide(color: border))),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(ctx),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: const Color(0xFFC19A6B)
                              .withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close,
                            size: 16, color: Color(0xFFC19A6B)),
                      ),
                    ),
                    const Spacer(),
                    const Icon(Icons.star,
                        size: 13, color: Color(0xFFC19A6B)),
                    const SizedBox(width: 4),
                    const Text('قصص الأنبياء',
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 12,
                            color: Color(0xFF8B6B3D))),
                  ],
                ),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipButton(keys: ['audio/prophets/${item['prophet']}_${(item['id'] as num).toInt().toString().padLeft(2, '0')}.ogg'], label: 'استمع للقصة'),
                    Text(item['title'] as String,
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            height: 1.6,
                            color: dark
                                ? const Color(0xFFD4B483)
                                : const Color(0xFF5D4037))),
                    const SizedBox(height: 12),
                    Text(item['text'] as String,
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 14,
                            height: 2.0,
                            color: dark
                                ? const Color(0xFFB0956A)
                                : const Color(0xFF6D4C41))),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
