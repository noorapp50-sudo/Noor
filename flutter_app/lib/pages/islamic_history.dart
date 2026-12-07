import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../clip_button.dart';
import '../theme.dart';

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
  static const _eras = <_EraCfg>[
    _EraCfg('seerah', 'السيرة النبوية', 'من المولد الشريف حتى الوفاة الشريفة',
        [Color(0xFF1B4332), Color(0xFF0D2B1E)], 1, 142),
    _EraCfg('rashidun', 'الخلفاء الراشدون', 'من 11 إلى 40 هـ',
        [Color(0xFF1E3A6E), Color(0xFF0F2040)], 1, 118),
    _EraCfg('umayyad', 'الدولة الأموية', 'من 41 إلى 132 هـ',
        [Color(0xFF6B3A0F), Color(0xFF3D2008)], 1, 217),
    _EraCfg('abbasid', 'الدولة العباسية', 'من 132 إلى 656 هـ',
        [Color(0xFF3A1A5C), Color(0xFF1E0D30)], 4, 1932),
    _EraCfg('ayyubid', 'الدولة الأيوبية', 'من 567 إلى 648 هـ',
        [Color(0xFF5C2A0F), Color(0xFF2E1408)], 1, 207),
    _EraCfg('mamluk', 'دولة المماليك', 'من 648 إلى 923 هـ',
        [Color(0xFF4A3010), Color(0xFF241608)], 2, 870),
    _EraCfg('ottoman', 'الدولة العثمانية', 'من 699 إلى 1342 هـ',
        [Color(0xFF0F3D2E), Color(0xFF072218)], 3, 1489),
  ];
  static const _pageSize = 50;
  static const _dhikr =
      'إِنَّ فِي ذَٰلِكَ لَذِكْرَىٰ لِمَن كَانَ لَهُ قَلْبٌ أَوْ أَلْقَى السَّمْعَ وَهُوَ شَهِيدٌ ۝ ق: 37';

  _EraCfg _era = _eras.first;
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  bool _loadingMore = false;
  String _search = '';
  int _page = 1;
  int _chunk = 1;

  @override
  void initState() {
    super.initState();
    _loadEra();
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
        ? _items
        : _items
            .where((i) =>
                (i['title'] as String).contains(q) ||
                (i['text'] as String).contains(q))
            .toList();
    final visible = filtered.take(_page * _pageSize).toList();
    final hasMoreInMemory = visible.length < filtered.length;
    final hasMoreChunks = q.isEmpty && _chunk < _era.chunks;
    final hasMore = hasMoreInMemory || hasMoreChunks;
    final remaining = hasMoreInMemory
        ? filtered.length - visible.length
        : (hasMoreChunks ? _era.total - _items.length : 0);

    return Scaffold(
      backgroundColor: noorPhotoBg(bg),
      body: SafeArea(
        child: Column(
          children: [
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
                            Text('التاريخ الإسلامي',
                                style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFE8C98F))),
                            Text(
                                _loading
                                    ? 'جارٍ التحميل...'
                                    : '${filtered.length} حدث محمّل',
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
                    onChanged: (v) => setState(() {
                      _search = v;
                      _page = 1;
                    }),
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 14,
                        color: textPrimary),
                    decoration: InputDecoration(
                      hintText: 'ابحث في الأحداث...',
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
            SizedBox(
              height: 54,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: _eras.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final era = _eras[i];
                  final active = era.id == _era.id;
                  return GestureDetector(
                    onTap: () {
                      if (active) return;
                      setState(() {
                        _era = era;
                        _search = '';
                      });
                      _loadEra();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: active
                            ? LinearGradient(
                                colors: era.grad,
                                begin: Alignment.topRight,
                                end: Alignment.bottomLeft)
                            : null,
                        color: active
                            ? null
                            : const Color(0xFFC19A6B)
                                .withValues(alpha: dark ? 0.08 : 0.1),
                        borderRadius: BorderRadius.circular(14),
                        border: active ? null : Border.all(color: border),
                      ),
                      child: Center(
                        child: Text(era.label,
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
            if (!_loading)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_era.sub,
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 11,
                            color: textSec)),
                    Text('الإجمالي: ${_era.total} حدث',
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 11,
                            color: textSec)),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            Expanded(
              child: _loading
                  ? Center(
                      child: CircularProgressIndicator(
                          color: NoorColors.primary))
                  : filtered.isEmpty
                      ? Center(
                          child: Text('لا توجد نتائج',
                              style: TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 13,
                                  color: textSec)))
                      : ListView(
                          padding:
                              const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          children: [
                            for (final item in visible)
                              Padding(
                                padding:
                                    const EdgeInsets.only(bottom: 10),
                                child: _historyCard(item, cardBg, border,
                                    textPrimary, textSec, dark),
                              ),
                            if (hasMore)
                              GestureDetector(
                                onTap: _loadingMore
                                    ? null
                                    : () {
                                        if (hasMoreInMemory) {
                                          setState(() => _page++);
                                        } else {
                                          _loadNextChunk().then((_) {
                                            if (mounted) {
                                              setState(() => _page++);
                                            }
                                          });
                                        }
                                      },
                                child: Container(
                                  width: double.infinity,
                                  margin: const EdgeInsets.only(top: 4),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFC19A6B)
                                        .withValues(
                                            alpha: dark ? 0.1 : 0.12),
                                    borderRadius:
                                        BorderRadius.circular(16),
                                    border: Border.all(color: border),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      if (_loadingMore)
                                        const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Color(0xFFC19A6B)),
                                        )
                                      else
                                        const Icon(
                                            Icons.keyboard_arrow_down,
                                            size: 16,
                                            color: Color(0xFFC19A6B)),
                                      const SizedBox(width: 6),
                                      Text(
                                          _loadingMore
                                              ? 'جارٍ التحميل...'
                                              : 'تحميل المزيد ($remaining حدث متبقٍ)',
                                          style: TextStyle(
                                              fontFamily: 'Tajawal',
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: dark
                                                  ? const Color(
                                                      0xFFC19A6B)
                                                  : const Color(
                                                      0xFF8B6340))),
                                    ],
                                  ),
                                ),
                              ),
                            const SizedBox(height: 16),
                            Container(
                              height: 1,
                              margin:
                                  const EdgeInsets.symmetric(vertical: 8),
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

  Widget _historyCard(Map<String, dynamic> item, Color cardBg, Color border,
      Color textPrimary, Color textSec, bool dark) {
    final text = item['text'] as String;
    final title = item['title'] as String;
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
                  Text(title,
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          height: 1.4,
                          color: textPrimary)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.calendar_today,
                          size: 11, color: Color(0xFFC19A6B)),
                      const SizedBox(width: 4),
                      Text(item['date'] as String,
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 11,
                              color: textSec)),
                    ],
                  ),
                  if (text.isNotEmpty && text != title)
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
                    border: Border(bottom: BorderSide(color: border))),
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
                    const Icon(Icons.calendar_today,
                        size: 13, color: Color(0xFFC19A6B)),
                    const SizedBox(width: 4),
                    Text(item['date'] as String,
                        style: const TextStyle(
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
                    if (_era.id == 'seerah')
                      ClipButton(keys: [for (var n = 1; n <= 16; n++) 'audio/seerah/s${(item['id'] as num).toInt()}_${n.toString().padLeft(2, '0')}.ogg'], label: 'استمع للحدث'),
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
