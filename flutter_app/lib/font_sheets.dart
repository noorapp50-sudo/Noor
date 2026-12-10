import 'package:flutter/material.dart';
import 'theme.dart';

/// Font pickers: numbered candidates for one element of the player, each
/// rendered at the size and weight it would ship at, on the dark player art.
class FontSheet extends StatelessWidget {
  final String kind; // surah | reciter | badge
  const FontSheet({super.key, required this.kind});

  static const _cream = Color(0xFFF3EADA);
  static const _dim = Color(0xB3F3EADA);

  @override
  Widget build(BuildContext context) {
    final rows = kind == 'surah'
        ? _surahRows
        : kind == 'reciter'
            ? _reciterRows
            : _badgeRows;
    final title = kind == 'surah'
        ? 'اسم السورة'
        : kind == 'reciter'
            ? 'اسم القارئ'
            : 'مكية / مدنية وعدد الآيات';
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0E14),
        body: Stack(fit: StackFit.expand, children: [
          Image.asset('assets/images/player/night_sky.webp',
              fit: BoxFit.cover, alignment: Alignment.topCenter),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xB30A0E14), Color(0xE60A0E14)],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(26, 22, 26, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: _cream)),
                  const SizedBox(height: 4),
                  Text('اختار رقم',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 11.5,
                          color: _dim)),
                  const SizedBox(height: 16),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: kind == 'surah'
                          ? MainAxisAlignment.spaceEvenly
                          : MainAxisAlignment.start,
                      children: [
                        for (var i = 0; i < rows.length; i++) ...[
                          if (i > 0 && kind != 'surah')
                            const SizedBox(height: 30),
                          _row(i + 1, rows[i]),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _row(int n, _Cand c) {
    final sample = c.build == null
        ? Text(c.sample,
            style: TextStyle(
                fontFamily: c.font,
                fontSize: c.size,
                height: 1.45,
                fontWeight: c.weight,
                color: _cream))
        : c.build!(c);
    return Row(children: [
      Container(
        width: 26,
        height: 26,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0x33C9A24A),
          border: Border.all(color: const Color(0x99C9A24A)),
        ),
        child: Text('$n',
            style: const TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _cream)),
      ),
      const SizedBox(width: 12),
      Expanded(child: Align(alignment: Alignment.centerRight, child: sample)),
      const SizedBox(width: 10),
      SizedBox(
        width: 150,
        child: Text(c.label,
            textAlign: TextAlign.left,
            maxLines: 2,
            style: TextStyle(
                fontFamily: 'Tajawal', fontSize: 9.5, color: _dim)),
      ),
    ]);
  }

  static final List<_Cand> _surahRows = [
    _Cand('Amiri', 58, FontWeight.w700, 'الكهف', 'Amiri · Bold · 58'),
    _Cand('Scheherazade New', 62, FontWeight.w700, 'الكهف',
        'Scheherazade · Bold · 62'),
    _Cand('NoorTitle', 54, FontWeight.w700, 'الكهف',
        'Aref Ruqaa · Bold · 54'),
    _Cand('NoorDisplay', 46, FontWeight.w700, 'الكهف',
        'Reem Kufi · Bold · 46'),
    _Cand('NoorModern', 54, FontWeight.w700, 'الكهف',
        'El Messiri · Bold · 54'),
    _Cand('AmiriQuran', 54, FontWeight.w400, 'الكهف', 'Amiri Quran · 54'),
    _Cand('Lalezar', 60, FontWeight.w400, 'الكهف', 'Lalezar · 60'),
    _Cand('Tajawal', 44, FontWeight.w700, 'الكهف', 'IBM Plex Arabic · Bold · 44'),
  ];

  static final List<_Cand> _reciterRows = [
    _Cand('Tajawal', 13, FontWeight.w400, 'مشاري راشد العفاسي',
        'Plex Regular 13'),
    _Cand('Tajawal', 13, FontWeight.w500, 'مشاري راشد العفاسي',
        'Plex Medium 13'),
    _Cand('Tajawal', 13, FontWeight.w700, 'مشاري راشد العفاسي',
        'Plex Bold 13'),
    _Cand('NoorModern', 13, FontWeight.w600, 'مشاري راشد العفاسي',
        'El Messiri 13'),
    _Cand('NoorDisplay', 13, FontWeight.w500, 'مشاري راشد العفاسي',
        'Reem Kufi 13'),
    _Cand('Amiri', 14, FontWeight.w400, 'مشاري راشد العفاسي',
        'Amiri 14'),
    _Cand('Scheherazade New', 15, FontWeight.w400, 'مشاري راشد العفاسي',
        'Scheherazade 15'),
    _Cand('Lalezar', 13, FontWeight.w400, 'مشاري راشد العفاسي',
        'Lalezar 13'),
  ];

  static final List<_Cand> _badgeRows = [
    _Cand('Tajawal', 10.5, FontWeight.w500, 'مكية · ١١٠ آيات',
        'Plex Medium · outline', build: _outlined),
    _Cand('Tajawal', 10.5, FontWeight.w700, 'مكية · ١١٠ آيات',
        'Plex Bold · gold fill', build: _tinted),
    _Cand('NoorDisplay', 11, FontWeight.w500, 'مكية · ١١٠ آيات',
        'Reem Kufi · outline', build: _outlined),
    _Cand('NoorModern', 11, FontWeight.w600, 'مكية · ١١٠ آيات',
        'El Messiri · gold fill', build: _tinted),
    _Cand('Amiri', 12, FontWeight.w400, 'مكية · ١١٠ آيات',
        'Amiri · bare'),
    _Cand('Scheherazade New', 13, FontWeight.w400, 'مكية · ١١٠ آيات',
        'Scheherazade · bare'),
    _Cand('Tajawal', 10.5, FontWeight.w500, 'مكية · ١١٠ آيات',
        'Plex · two chips', build: _chips),
    _Cand('Tajawal', 11, FontWeight.w700, 'مكية · ١١٠ آيات',
        'Plex Bold · side rule', build: _ruled),
  ];

  static Widget _style(_Cand c) => Text(c.sample,
      style: TextStyle(
          fontFamily: c.font,
          fontSize: c.size,
          fontWeight: c.weight,
          color: _cream));

  static Widget _outlined(_Cand c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: const Color(0x99C9A24A)),
        ),
        child: _style(c),
      );

  static Widget _tinted(_Cand c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(99),
          color: const Color(0x33C9A24A),
        ),
        child: _style(c),
      );

  static Widget _chips(_Cand c) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (final t in ['مكية', '١١٠ آيات'])
          Container(
            margin: const EdgeInsets.only(left: 6),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              color: const Color(0x26C9A24A),
            ),
            child: Text(t,
                style: TextStyle(
                    fontFamily: c.font,
                    fontSize: c.size,
                    fontWeight: c.weight,
                    color: _cream)),
          ),
      ]);

  static Widget _ruled(_Cand c) => Container(
        padding: const EdgeInsets.fromLTRB(10, 3, 10, 3),
        decoration: const BoxDecoration(
          border: Border(right: BorderSide(color: Color(0x99C9A24A), width: 2)),
        ),
        child: _style(c),
      );
}

class _Cand {
  final String font;
  final double size;
  final FontWeight weight;
  final String sample;
  final String label;
  final Widget Function(_Cand)? build;
  _Cand(this.font, this.size, this.weight, this.sample, this.label,
      {this.build});
}
