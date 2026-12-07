import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme.dart';

/// سنن النبي ﷺ — port of Sunnah.tsx.
class SunnahPage extends StatefulWidget {
  const SunnahPage({super.key});

  @override
  State<SunnahPage> createState() => _SunnahPageState();
}

class _SunnahPageState extends State<SunnahPage> {
  static const _catGradients = <String, List<Color>>{
    'general': [Color(0xFF1B4332), Color(0xFF0D2B1E)],
    'mosque': [Color(0xFF1E3A6E), Color(0xFF0F2040)],
    'adhkar': [Color(0xFF4A2040), Color(0xFF2A1030)],
    'sleep': [Color(0xFF0F2D4D), Color(0xFF071828)],
    'travel': [Color(0xFF6B3A0F), Color(0xFF3D2008)],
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

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final border = dark
        ? const Color(0xFFC19A6B).withValues(alpha: 0.15)
        : const Color(0xFFC19A6B).withValues(alpha: 0.2);
    final titleColor = dark ? const Color(0xFFD4B483) : const Color(0xFF5D4037);
    final subColor = dark ? const Color(0xFF8B6B3D) : const Color(0xFF9E7B4A);

    final cats = (_data?['categories'] as List?)?.cast<Map<String, dynamic>>() ??
        const [];
    final contentKey = _catContentKey[_activeCat] ?? '';
    final content =
        (_data?['content'] as Map?)?.cast<String, dynamic>() ?? const {};
    final catContent =
        (content[contentKey] as Map?)?.cast<String, dynamic>() ?? const {};
    final subcats = catContent.keys.toList();
    final items = _activeSubcat != null
        ? ((catContent[_activeSubcat] as List?)?.cast<Map<String, dynamic>>() ??
            const <Map<String, dynamic>>[])
        : const <Map<String, dynamic>>[];

    return Scaffold(
      backgroundColor: noorPhotoBg(dark ? NoorColors.bgB : const Color(0xFFFDFBF0)),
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
                            Text('سنن النبي ﷺ',
                                style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFE8C98F))),
                            Text('اقتداءً بهدي المصطفى ﷺ',
                                style: TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontSize: 11,
                                    color: subColor)),
                          ],
                        ),
                      ),
                      const Icon(Icons.menu_book,
                          size: 22, color: Color(0xFFC19A6B)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: cats.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final cat = cats[i];
                        final id = cat['id'] as String;
                        final active = id == _activeCat;
                        return GestureDetector(
                          onTap: () => setState(() {
                            _activeCat = id;
                            _activeSubcat = null;
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              gradient: active
                                  ? LinearGradient(
                                      colors: _catGradients[id] ??
                                          const [Color(0xFF1B4332), Color(0xFF0D2B1E)],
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
                            child: Text(cat['label'] as String,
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
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _data == null
                    ? Center(
                        child: CircularProgressIndicator(
                            color: NoorColors.primary))
                    : _activeSubcat == null
                        ? ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              for (final sub in subcats)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: GestureDetector(
                                    onTap: () =>
                                        setState(() => _activeSubcat = sub),
                                    child: Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: dark
                                            ? NoorColors.bgA
                                            : Colors.white,
                                        borderRadius:
                                            BorderRadius.circular(16),
                                        border: Border.all(color: border),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(sub,
                                                    style: TextStyle(
                                                        fontFamily: 'Tajawal',
                                                        fontSize: 15,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: titleColor)),
                                                const SizedBox(height: 2),
                                                Text(
                                                    '${(catContent[sub] as List).length} سنة',
                                                    style: TextStyle(
                                                        fontFamily: 'Tajawal',
                                                        fontSize: 11,
                                                        color: subColor)),
                                              ],
                                            ),
                                          ),
                                          const Icon(Icons.chevron_left,
                                              size: 18,
                                              color: Color(0x99C19A6B)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          )
                        : ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              GestureDetector(
                                onTap: () =>
                                    setState(() => _activeSubcat = null),
                                child: Row(
                                  children: [
                                    const Icon(Icons.arrow_forward,
                                        size: 16, color: Color(0xFFC19A6B)),
                                    const SizedBox(width: 6),
                                    Text(_activeSubcat!,
                                        style: TextStyle(
                                            fontFamily: 'Tajawal',
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: titleColor)),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              for (final item in items)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _SunnahCard(
                                      item: item, dark: dark, border: border),
                                ),
                              const SizedBox(height: 16),
                              Container(
                                height: 1,
                                margin:
                                    const EdgeInsets.symmetric(vertical: 12),
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(colors: [
                                    Colors.transparent,
                                    Color(0x4DC19A6B),
                                    Colors.transparent,
                                  ]),
                                ),
                              ),
                              Text(
                                'مَنْ يُرِدِ اللَّهُ بِهِ خَيْرًا يُفَقِّهْهُ فِي الدِّينِ ۝ متفق عليه',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 15,
                                    height: 2,
                                    color: dark
                                        ? const Color(0xFF8B6B3D)
                                        : const Color(0xFFB8946A)),
                              ),
                            ],
                          ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SunnahCard extends StatefulWidget {
  final Map<String, dynamic> item;
  final bool dark;
  final Color border;
  const _SunnahCard(
      {required this.item, required this.dark, required this.border});

  @override
  State<_SunnahCard> createState() => _SunnahCardState();
}

class _SunnahCardState extends State<_SunnahCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final dark = widget.dark;
    final titleColor = dark ? const Color(0xFFD4B483) : const Color(0xFF5D4037);
    final subColor = dark ? const Color(0xFF8B6B3D) : const Color(0xFF9E7B4A);
    return Container(
      decoration: BoxDecoration(
        color: dark ? NoorColors.bgA : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: widget.border),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.all(16),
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
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                height: 1.4,
                                color: titleColor)),
                        if (!_expanded)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(item['description'] as String,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontSize: 12,
                                    color: dark
                                        ? const Color(0xFF7A6040)
                                        : const Color(0xFF9E7B4A))),
                          ),
                      ],
                    ),
                  ),
                  Icon(_expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                      size: 16, color: const Color(0xFFC19A6B)),
                ],
              ),
            ),
          ),
          if (_expanded)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: widget.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color:
                          const Color(0xFFC19A6B).withValues(alpha: dark ? 0.07 : 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('«${item['hadith']}»',
                            style: TextStyle(
                                fontFamily: 'Tajawal',
                                fontSize: 13,
                                fontStyle: FontStyle.italic,
                                height: 1.8,
                                color: dark
                                    ? const Color(0xFFC19A6B)
                                    : const Color(0xFF8B6B3D))),
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text('— ${item['source']}',
                              style: TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 11,
                                  color: subColor)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('كيف تطبّقها',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: subColor)),
                  const SizedBox(height: 4),
                  Text(item['description'] as String,
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 13,
                          height: 1.7,
                          color: dark
                              ? const Color(0xFFB0956A)
                              : const Color(0xFF6D4C41))),
                  const SizedBox(height: 12),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFC19A6B).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.star,
                            size: 14, color: Color(0xFFC19A6B)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(item['reward'] as String,
                              style: TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: dark
                                      ? const Color(0xFFD4B483)
                                      : const Color(0xFF8B6340))),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
