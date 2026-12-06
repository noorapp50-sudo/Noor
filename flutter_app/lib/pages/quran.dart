import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme.dart';
import '../icons.dart';
import '../quran_meta.dart';

/// Quran screen — port of Quran.tsx (v1: surah index + reading view).
class QuranPage extends StatefulWidget {
  const QuranPage({super.key});

  @override
  State<QuranPage> createState() => _QuranPageState();
}

class _QuranPageState extends State<QuranPage> {
  int? _selectedSurah;
  String _search = '';
  final _searchCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    if (_selectedSurah != null) {
      return SurahReader(
        surah: kSurahs[_selectedSurah! - 1],
        onBack: () => setState(() => _selectedSurah = null),
      );
    }
    final q = _search.trim();
    final list = q.isEmpty
        ? kSurahs
        : kSurahs.where((s) => s.name.contains(q) || '${s.number}' == q).toList();
    return Column(
      children: [
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              NoorIcon(NoorIcons.quranBook, size: 26, color: NoorColors.primary),
              const SizedBox(width: 8),
              Text('القرآن الكريم',
                  style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: context.noorFg)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Search field
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _search = v),
            style: TextStyle(fontFamily: 'Tajawal', fontSize: 14, color: context.noorFg),
            decoration: InputDecoration(
              hintText: 'ابحث عن سورة...',
              hintStyle: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 14,
                  color: context.noorMutedFg),
              prefixIcon: Icon(Icons.search, color: context.noorMutedFg, size: 20),
              suffixIcon: q.isEmpty
                  ? null
                  : IconButton(
                      icon: Icon(Icons.close, color: context.noorMutedFg, size: 18),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _search = '');
                      },
                    ),
              filled: true,
              fillColor: context.noorCard.withValues(alpha: NoorColors.cardOpacity),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: context.noorBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: context.noorBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide:
                    const BorderSide(color: NoorColors.primary, width: 1.5),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final s = list[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: context.noorCard.withValues(alpha: NoorColors.cardOpacity),
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => setState(() => _selectedSurah = s.number),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: context.noorBorder.withValues(alpha: 0.6)),
                      ),
                      child: Row(
                        children: [
                          SurahNumberMarker(number: s.number, size: 40),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('سورة ${s.name}',
                                    style: TextStyle(
                                        fontFamily: 'Amiri',
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: context.noorFg)),
                                const SizedBox(height: 2),
                                Text(
                                  '${s.revelation == 'Meccan' ? 'مكية' : 'مدنية'} • ${s.ayahs} آية',
                                  style: TextStyle(
                                      fontFamily: 'Tajawal',
                                      fontSize: 12,
                                      color: context.noorMutedFg),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_left,
                              color: context.noorMutedFg, size: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Decorative numbered marker (like the original AyahMarker / surah index marker).
class SurahNumberMarker extends StatelessWidget {
  final int number;
  final double size;
  final bool bookmarked;
  const SurahNumberMarker(
      {super.key, required this.number, this.size = 28, this.bookmarked = false});

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final stroke = bookmarked
        ? NoorColors.primary
        : dark
            ? const Color(0xFF7A5C2A)
            : NoorColors.primary;
    final textColor = bookmarked
        ? NoorColors.primary
        : dark
            ? const Color(0xFFC9A96E)
            : const Color(0xFF8B5E3C);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MarkerPainter(stroke: stroke, bookmarked: bookmarked),
        child: Center(
          child: Text(
            '$number',
            style: TextStyle(
              fontFamily: 'Amiri',
              fontWeight: FontWeight.bold,
              fontSize: number > 99 ? size * 0.28 : size * 0.32,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _MarkerPainter extends CustomPainter {
  final Color stroke;
  final bool bookmarked;
  _MarkerPainter({required this.stroke, required this.bookmarked});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r1 = size.width * 0.46;
    final r2 = size.width * 0.38;
    final p1 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.025
      ..color = stroke;
    canvas.drawCircle(c, r1, p1);
    final p2 = Paint()
      ..style = PaintingStyle.fill
      ..color = NoorColors.primary.withValues(alpha: bookmarked ? 0.25 : 0.08);
    canvas.drawCircle(c, r2, p2);
    final p3 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.015
      ..color = bookmarked
          ? stroke
          : NoorColors.primary.withValues(alpha: 0.5);
    canvas.drawCircle(c, r2, p3);
  }

  @override
  bool shouldRepaint(covariant _MarkerPainter old) =>
      old.stroke != stroke || old.bookmarked != bookmarked;
}

/// Reading view for one surah.
class SurahReader extends StatefulWidget {
  final SurahMeta surah;
  final VoidCallback onBack;
  const SurahReader({super.key, required this.surah, required this.onBack});

  @override
  State<SurahReader> createState() => _SurahReaderState();
}

class _SurahReaderState extends State<SurahReader> {
  List<String>? _ayahs;
  String? _error;
  int? _selected;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final raw =
          await rootBundle.loadString('assets/data/quran-uthmani-full.json');
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      final prefix = '${widget.surah.number}:';
      final ayahs = list
          .where((v) => (v['verse_key'] as String).startsWith(prefix))
          .map((v) =>
              (v['text_uthmani'] as String).replaceAll('﻿', ''))
          .toList();
      setState(() => _ayahs = ayahs);
    } catch (e) {
      setState(() => _error = 'السورة غير متوفرة في الملف المحلي');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.surah;
    return Column(
      children: [
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              IconButton(
                onPressed: widget.onBack,
                icon: Icon(Icons.arrow_forward,
                    color: context.noorFg), // RTL: forward = back
              ),
              Expanded(
                child: Column(
                  children: [
                    Text('سورة ${s.name}',
                        style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: context.noorFg)),
                    Text(
                      '${s.revelation == 'Meccan' ? 'مكية' : 'مدنية'} • ${s.ayahs} آية',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 12,
                          color: context.noorMutedFg),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _error != null
              ? Center(
                  child: Text(_error!,
                      style: TextStyle(
                          fontFamily: 'Tajawal', color: context.noorMutedFg)))
              : _ayahs == null
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: NoorColors.primary))
                  : _buildReader(),
        ),
      ],
    );
  }

  Widget _buildReader() {
    final ayahs = _ayahs!;
    final isDark = context.isDark;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      children: [
        // Basmala (not for 1 and 9)
        if (widget.surah.number != 1 && widget.surah.number != 9)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Image.asset('assets/images/basmala.webp',
                height: 48,
                color: isDark ? const Color(0xFFC9A96E) : null),
          ),
        // quran-container: card bg, 2px primary/0.5 border, inset shadow
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.noorCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: NoorColors.primary.withValues(alpha: 0.5), width: 2),
            boxShadow: [
              BoxShadow(
                  color: NoorColors.primary.withValues(alpha: 0.05),
                  blurRadius: 40,
                  spreadRadius: -10,
                  offset: Offset.zero),
            ],
          ),
          child: Wrap(
            alignment: WrapAlignment.center,
            textDirection: TextDirection.rtl,
            children: [
              for (var i = 0; i < ayahs.length; i++)
                GestureDetector(
                  onTap: () => setState(() => _selected = i + 1),
                  child: Container(
                    decoration: _selected == i + 1
                        ? BoxDecoration(
                            color: NoorColors.primary.withValues(alpha: 0.2),
                            border: Border(
                                bottom: BorderSide(
                                    color: NoorColors.primary, width: 2)),
                            borderRadius: BorderRadius.circular(4),
                          )
                        : null,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: '${ayahs[i]} '),
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child:
                                SurahNumberMarker(number: i + 1, size: 28),
                          ),
                          const TextSpan(text: ' '),
                        ],
                      ),
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: 'Scheherazade New',
                        fontSize: 30,
                        height: 2.2,
                        color: context.noorFg,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (_selected != null) _actionBar(ayahs[_selected! - 1], _selected!),
      ],
    );
  }

  Widget _actionBar(String text, int num) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _action(Icons.copy, 'نسخ', () async {
            await Clipboard.setData(ClipboardData(
                text: '$text\n${widget.surah.name} — الآية $num'));
            if (mounted) setState(() => _selected = null);
          }),
          const SizedBox(width: 8),
          _action(Icons.bookmark_border, 'حفظ', () {
            setState(() => _selected = null);
          }),
        ],
      ),
    );
  }

  Widget _action(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: NoorColors.primary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: NoorColors.primary.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: NoorColors.primary),
            const SizedBox(width: 6),
            Text(label,
                style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: NoorColors.primary)),
          ],
        ),
      ),
    );
  }
}
