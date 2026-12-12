import 'dart:async';
import 'dart:math' as math;
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../icons.dart';
import '../quran_meta.dart';
import '../character.dart';
import '../character_coach.dart';
import '../theme.dart';
import '../ui_kit.dart';
import 'mushaf.dart';

/// Quran screen — full port of Quran.tsx:
/// index (surahs/juz/hizb/search tabs) + uthmani reader with listen,
/// tafsir, bookmark, font-size and per-ayah audio modes.

String normalizeArabic(String text) {
  var t = text.replaceAll('﻿', '');
  t = t.replaceAll(
      RegExp('[ؐ-ًؚ-ٰٟۖ-ۜ۟-ۤۧ-۪ۨ-ۭ]'), '');
  t = t.replaceAll(RegExp('[أإآٱ]'), 'ا');
  t = t.replaceAll('ة', 'ه').replaceAll('ى', 'ي');
  t = t.replaceAll(RegExp(r'\s+'), ' ').trim().toLowerCase();
  return t;
}


bool _isDiac(int u) =>
    (u >= 0x0610 && u <= 0x061A) || (u >= 0x064B && u <= 0x065F) || u == 0x0670 ||
    (u >= 0x06D6 && u <= 0x06DC) || (u >= 0x06DF && u <= 0x06E4) || u == 0x06E7 || u == 0x06E8 ||
    (u >= 0x06EA && u <= 0x06ED);

/// Finds the normalized query [nq] inside the original [text] and returns the
/// [start, end) range in the ORIGINAL string (diacritics included), or null.
(int, int)? findArabicMatch(String text, String nq) {
  final buf = StringBuffer();
  final map = <int>[];
  var lastSpace = true;
  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    if (c == '\uFEFF' || _isDiac(c.codeUnitAt(0))) continue;
    String n = c;
    if ('أإآٱ'.contains(c)) n = 'ا';
    else if (c == 'ة') n = 'ه';
    else if (c == 'ى') n = 'ي';
    if (RegExp(r'\s').hasMatch(c)) {
      if (lastSpace) continue;
      n = ' ';
      lastSpace = true;
    } else {
      lastSpace = false;
    }
    buf.write(n.toLowerCase());
    map.add(i);
  }
  final norm = buf.toString();
  final at = norm.indexOf(nq);
  if (at < 0 || nq.isEmpty) return null;
  final st = map[at];
  var en = map[at + nq.length - 1] + 1;
  while (en < text.length && _isDiac(text.codeUnitAt(en))) {
    en++;
  }
  return (st, en);
}

/// Result text with the match in gold, cut around the match when long.
Widget searchSnippet(String raw, String nq, Color color) {
  final text = raw.replaceAll('\uFEFF', '');
  const style = TextStyle(fontFamily: 'Scheherazade New', fontSize: 17, height: 1.8);
  final m = findArabicMatch(text, nq);
  if (m == null) {
    return Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, textDirection: TextDirection.rtl, style: style.copyWith(color: color));
  }
  var (st, en) = m;
  var from = 0, to = text.length;
  const keep = 34;
  var pre = false, post = false;
  if (text.length > 80) {
    if (st > keep) {
      from = text.lastIndexOf(' ', st - keep);
      if (from < 0) from = 0;
      pre = from > 0;
    }
    if (text.length - en > keep * 2) {
      to = text.indexOf(' ', en + keep * 2);
      if (to < 0) to = text.length;
      post = to < text.length;
    }
  }
  final spans = <InlineSpan>[
    if (pre) const TextSpan(text: '… '),
    TextSpan(text: text.substring(from, st)),
    TextSpan(text: text.substring(st, en), style:  TextStyle(color: kGold, fontWeight: FontWeight.w900, backgroundColor: NoorColors.accent.withValues(alpha: 0.2))),
    TextSpan(text: text.substring(en, to)),
    if (post) const TextSpan(text: ' …'),
  ];
  return Text.rich(TextSpan(style: style.copyWith(color: color), children: spans),
      maxLines: 3, overflow: TextOverflow.ellipsis, textDirection: TextDirection.rtl);
}

/// Strip a leading basmala from surah 1st ayah (surahs other than 1 and 9),
/// following the original normalization-aware walk.
String stripBasmala(String text) {
  const normTarget = 'بسم الله الرحمن الرحيم';
  final normText = normalizeArabic(text);
  if (!normText.startsWith(normTarget)) return text;
  final diacritic = RegExp('[ؐ-ًؚ-ٰٟۖ-ۜ۟-ۤۧ-۪ۨ-ۭ﻿]');
  String normChar(String c) => c
      .replaceAll(RegExp('[أإآٱ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي');
  var ti = 0, i = 0;
  while (i < text.length && ti < normTarget.length) {
    final c = text[i];
    if (!diacritic.hasMatch(c)) {
      final nc = normChar(c);
      if (nc == normTarget[ti]) {
        ti++;
      } else if (nc.trim().isNotEmpty) {
        break;
      }
    }
    i++;
  }
  if (ti >= normTarget.length) {
    while (i < text.length && text[i].trim().isEmpty) {
      i++;
    }
    return text.substring(i);
  }
  return text;
}

class _Juz {
  final int juz, surah, ayah;
  final String name;
  const _Juz(this.juz, this.name, this.surah, this.ayah);
}

const _juzData = <_Juz>[
  _Juz(1, 'الجزء الأول', 1, 1), _Juz(2, 'الجزء الثاني', 2, 142),
  _Juz(3, 'الجزء الثالث', 2, 253), _Juz(4, 'الجزء الرابع', 3, 92),
  _Juz(5, 'الجزء الخامس', 4, 24), _Juz(6, 'الجزء السادس', 4, 148),
  _Juz(7, 'الجزء السابع', 5, 82), _Juz(8, 'الجزء الثامن', 6, 111),
  _Juz(9, 'الجزء التاسع', 7, 88), _Juz(10, 'الجزء العاشر', 8, 41),
  _Juz(11, 'الجزء الحادي عشر', 9, 93), _Juz(12, 'الجزء الثاني عشر', 11, 6),
  _Juz(13, 'الجزء الثالث عشر', 12, 53), _Juz(14, 'الجزء الرابع عشر', 15, 1),
  _Juz(15, 'الجزء الخامس عشر', 17, 1), _Juz(16, 'الجزء السادس عشر', 18, 75),
  _Juz(17, 'الجزء السابع عشر', 21, 1), _Juz(18, 'الجزء الثامن عشر', 23, 1),
  _Juz(19, 'الجزء التاسع عشر', 25, 21), _Juz(20, 'الجزء العشرون', 27, 56),
  _Juz(21, 'الجزء الحادي والعشرون', 29, 46), _Juz(22, 'الجزء الثاني والعشرون', 33, 31),
  _Juz(23, 'الجزء الثالث والعشرون', 36, 28), _Juz(24, 'الجزء الرابع والعشرون', 39, 32),
  _Juz(25, 'الجزء الخامس والعشرون', 41, 47), _Juz(26, 'الجزء السادس والعشرون', 46, 1),
  _Juz(27, 'الجزء السابع والعشرون', 51, 31), _Juz(28, 'الجزء الثامن والعشرون', 58, 1),
  _Juz(29, 'الجزء التاسع والعشرون', 67, 1), _Juz(30, 'الجزء الثلاثون', 78, 1),
];

class _Hizb {
  final int hizb, juz, surah, ayah;
  const _Hizb(this.hizb, this.juz, this.surah, this.ayah);
}

const _hizbData = <_Hizb>[
  _Hizb(1, 1, 1, 1), _Hizb(2, 1, 2, 75), _Hizb(3, 2, 2, 142),
  _Hizb(4, 2, 2, 204), _Hizb(5, 3, 2, 253), _Hizb(6, 3, 2, 283),
  _Hizb(7, 4, 3, 56), _Hizb(8, 4, 3, 92), _Hizb(9, 5, 3, 171),
  _Hizb(10, 5, 4, 1), _Hizb(11, 6, 4, 24), _Hizb(12, 6, 4, 148),
  _Hizb(13, 7, 5, 3), _Hizb(14, 7, 5, 82), _Hizb(15, 8, 6, 1),
  _Hizb(16, 8, 6, 111), _Hizb(17, 9, 7, 1), _Hizb(18, 9, 7, 88),
  _Hizb(19, 10, 7, 188), _Hizb(20, 10, 8, 41), _Hizb(21, 11, 9, 1),
  _Hizb(22, 11, 9, 93), _Hizb(23, 12, 11, 1), _Hizb(24, 12, 11, 96),
  _Hizb(25, 13, 12, 53), _Hizb(26, 13, 13, 18), _Hizb(27, 14, 15, 1),
  _Hizb(28, 14, 16, 1), _Hizb(29, 15, 17, 1), _Hizb(30, 15, 17, 99),
  _Hizb(31, 16, 18, 75), _Hizb(32, 16, 19, 59), _Hizb(33, 17, 21, 1),
  _Hizb(34, 17, 22, 1), _Hizb(35, 18, 23, 1), _Hizb(36, 18, 24, 21),
  _Hizb(37, 19, 25, 21), _Hizb(38, 19, 26, 111), _Hizb(39, 20, 27, 56),
  _Hizb(40, 20, 28, 51), _Hizb(41, 21, 29, 46), _Hizb(42, 21, 31, 21),
  _Hizb(43, 22, 33, 31), _Hizb(44, 22, 34, 24), _Hizb(45, 23, 36, 28),
  _Hizb(46, 23, 38, 1), _Hizb(47, 24, 39, 32), _Hizb(48, 24, 40, 41),
  _Hizb(49, 25, 41, 47), _Hizb(50, 25, 43, 23), _Hizb(51, 26, 46, 1),
  _Hizb(52, 26, 48, 17), _Hizb(53, 27, 51, 31), _Hizb(54, 27, 54, 1),
  _Hizb(55, 28, 58, 1), _Hizb(56, 28, 60, 1), _Hizb(57, 29, 67, 1),
  _Hizb(58, 29, 72, 1), _Hizb(59, 30, 78, 1), _Hizb(60, 30, 89, 1),
];

const kQuranReciters = <(String, String)>[
  ('Alafasy_128kbps', 'مشاري راشد العفاسي'),
  ('MaherAlMuaiqly128kbps', 'ماهر المعيقلي'),
  ('Abdurrahmaan_As-Sudais_192kbps', 'عبد الرحمن السديس'),
  ('Saood_ash-Shuraym_128kbps', 'سعود الشريم'),
  ('Abdul_Basit_Murattal_192kbps', 'عبد الباسط عبد الصمد (مرتل)'),
  ('Abdul_Basit_Mujawwad_128kbps', 'عبد الباسط عبد الصمد (مجوّد)'),
  ('Husary_128kbps', 'محمود خليل الحصري (مرتل)'),
  ('Husary_128kbps_Mujawwad', 'محمود خليل الحصري (مجوّد)'),
  ('Minshawy_Murattal_128kbps', 'محمد صديق المنشاوي (مرتل)'),
  ('Minshawy_Mujawwad_192kbps', 'محمد صديق المنشاوي (مجوّد)'),
  ('Abu_Bakr_Ash-Shaatree_128kbps', 'أبو بكر الشاطري'),
  ('Hudhaify_128kbps', 'علي الحذيفي'),
  ('Abdullah_Basfar_192kbps', 'عبد الله بصفر'),
  ('Nasser_Alqatami_128kbps', 'ناصر القطامي'),
  ('Yasser_Ad-Dussary_128kbps', 'ياسر الدوسري'),
  ('Saad_Al-Ghamdi_128kbps', 'سعد الغامدي'),
  ('Muhammad_Ayyoub_128kbps', 'محمد أيوب'),
  ('Muhammad_Jibreel_128kbps', 'محمد جبريل'),
  ('Mohammad_al_Tablaway_128kbps', 'محمد الطبلاوي'),
  ('Hani_Rifai_192kbps', 'هاني الرفاعي'),
  ('Muhsin_Al_Qasim_192kbps', 'محسن القاسم'),
  ('Ahmed_ibn_Ali_al-Ajamy_128kbps_ketaballah.net', 'أحمد العجمي'),
  ('Salah_Al_Budair_128kbps', 'صلاح البدير'),
  ('Salaah_AbdulRahman_Bukhatir_128kbps', 'صلاح بوخاطر'),
  ('Muhammad_AbdulKareem_128kbps', 'محمد عبد الكريم'),
];

String _pad3(int n) => n.toString().padLeft(3, '0');
String ayahAudioUrl(String reciter, int surah, int ayah) =>
    'https://everyayah.com/data/$reciter/${_pad3(surah)}${_pad3(ayah)}.mp3';
String wordAudioUrl(int surah, int ayah, int word) =>
    'https://audio.qurancdn.com/wbw/${_pad3(surah)}_${_pad3(ayah)}_${_pad3(word)}.mp3';

enum _QuranTab { surahs, juz, hizb, search }

class QuranPage extends StatefulWidget {
  /// Screenshot hooks: open on a tab, with a query already typed into search.
  final int? demoTab;
  final String? demoSearch;
  const QuranPage({super.key, this.demoTab, this.demoSearch});

  @override
  State<QuranPage> createState() => _QuranPageState();
}

class _QuranPageState extends State<QuranPage> {
  _QuranTab _tab = _QuranTab.surahs;
  int? _selectedSurah;
  int? _mushafPage;
  int? _hlS, _hlA;
  int _initialAyah = 1;
  String _search = '';
  String _qNorm = '';
  final _qCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  List<Map<String, dynamic>>? _searchIndex;
  List<String>? _normIndex;
  List<Map<String, dynamic>> _searchResults = [];
  /// Every surah but two opens with the basmala, so a word that appears in it
  /// floods the results with the same line. Off by default; the chip above the
  /// results turns it back on.
  bool _withBasmala = false;
  Map<String, int>? _bookmark; // {'surah': n, 'ayah': m}

  @override
  void initState() {
    super.initState();
    _loadBookmark();
    Future.delayed(const Duration(seconds: 2), () { if (mounted) _ensureSearchIndex(); });
    // The character greets the reader once, the first time this tab is opened,
    // and then leaves the page alone.
    SharedPreferences.getInstance().then((p) {
      if (p.getBool('noor_quran_first_line') ?? false) return;
      p.setBool('noor_quran_first_line', true);
      final c = CharacterController.instance;
      c.show(CharacterState.quranFirst);
      final line = CharacterController.map[CharacterState.quranFirst]!.text;
      Future.delayed(const Duration(seconds: 4), () {
        if (c.message == line) c.rest();
      });
    });
    // Screenshot/demo helper: ?surah=N&ayah=M opens the reader directly.
    // Screenshot hooks, outside the web-only block so a golden can reach them.
    if (widget.demoTab != null) _tab = _QuranTab.values[widget.demoTab!.clamp(0, 3)];
    if (widget.demoSearch != null && widget.demoSearch!.isNotEmpty) {
      final qs = widget.demoSearch!;
      _tab = _QuranTab.search;
      _qCtrl.text = qs;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await _ensureSearchIndex();
        if (mounted) _onSearchChanged(qs);
      });
    }
    if (kIsWeb) {
      final qs = Uri.base.queryParameters['qsearch'];
      if (qs != null && qs.isNotEmpty) {
        _tab = _QuranTab.search;
        _qCtrl.text = qs;
        WidgetsBinding.instance.addPostFrameCallback((_) => _onSearchChanged(qs));
      }
      final s = int.tryParse(Uri.base.queryParameters['surah'] ?? '');
      if (s != null && s >= 1 && s <= 114) {
        final a = int.tryParse(Uri.base.queryParameters['ayah'] ?? '') ?? 1;
        WidgetsBinding.instance
            .addPostFrameCallback((_) => Uri.base.queryParameters['ayahmode'] == '1' ? _openAyahMode(s, a) : _openSurah(s, a));
      }
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadBookmark() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('quran_bookmark');
    if (raw != null && mounted) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        setState(() => _bookmark = {'surah': m['surah'] as int, 'ayah': m['ayah'] as int});
      } catch (_) {}
    }
  }

  Future<void> _ensureSearchIndex() async {
    if (_searchIndex != null) return;
    final raw = await rootBundle.loadString('assets/data/quran-search.json');
    final idx = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    _normIndex = [for (final e in idx) normalizeArabic(e['t'] as String)];
    _searchIndex = idx;
  }

  void _onSearchChanged(String v) {
    _debounce?.cancel();
    if (v.trim().length < 2) {
      setState(() {
        _search = v;
        _searchResults = [];
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 60), () async {
      await _ensureSearchIndex();
      final nq = normalizeArabic(v.trim());
      final results = <Map<String, dynamic>>[];
      final idx = _searchIndex!, norm = _normIndex!;
      final bnorm = normalizeArabic('بسم الله الرحمن الرحيم');
      Map<String, dynamic>? firstBasmala;
      var basmalaCount = 0;
      for (var i = 0; i < norm.length; i++) {
        var t = norm[i];
        if (!_withBasmala && t.startsWith(bnorm)) {
          final rest = t.substring(bnorm.length).trim();
          if (rest.isEmpty) {
            // The ayah is the basmala and nothing else.
            basmalaCount++;
            firstBasmala ??= idx[i];
            continue;
          }
          t = rest;
        }
        if (t.contains(nq)) {
          final e = idx[i];
          results.add({'s': e['s'], 'a': e['a'], 't': e['t']});
          if (results.length >= 100) break;
        }
      }
      if (basmalaCount > 1 && firstBasmala != null) {
        results.add({
          's': firstBasmala['s'],
          'a': firstBasmala['a'],
          't': firstBasmala['t'],
          'basmala': basmalaCount,
        });
      }
      if (mounted) setState(() { _searchResults = results; _qNorm = nq; });
    });
  }

  /// Port of Quran.tsx trackSurahSelection (last surah, completions, tadabbur streak).
  Future<void> _trackSurah(int surahNum) async {
    final p = await SharedPreferences.getInstance();
    final prev = p.getInt('last_surah') ?? 1;
    await p.setInt('last_surah', surahNum);
    if (surahNum == 1 && prev >= 110) {
      await p.setInt('quran_completions', (p.getInt('quran_completions') ?? 0) + 1);
    }
    String fmt(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final now = DateTime.now();
    final today = fmt(now);
    final last = p.getString('tadabbur_last_date') ?? '';
    if (last != today) {
      final y = fmt(now.subtract(const Duration(days: 1)));
      final streak = p.getInt('tadabbur_streak') ?? 0;
      await p.setInt('tadabbur_streak', last == y ? streak + 1 : 1);
      await p.setString('tadabbur_last_date', today);
    }
  }

  Future<void> _openSurah(int surah, [int ayah = 1]) async {
    _trackSurah(surah);
    await MushafData.load();
    if (!mounted) return;
    final pg = MushafData.pageOf(surah, ayah);
    await Navigator.of(context, rootNavigator: true).push(PageRouteBuilder(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (ctx, a, b) => FadeTransition(
        opacity: a,
        child: MushafReader(
          initialPage: pg,
          highlightSurah: ayah > 1 ? surah : null,
          highlightAyah: ayah > 1 ? ayah : null,
          onAyahMode: (s, ay) {
            Navigator.of(ctx).pop();
            _openAyahMode(s, ay);
          },
          onBack: () => Navigator.of(ctx).pop(),
        ),
      ),
    ));
    if (mounted) _loadBookmark();
  }

  void _openAyahMode(int surah, int ayah) {
    setState(() {
      _mushafPage = null;
      _selectedSurah = surah;
      _initialAyah = ayah;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_selectedSurah != null) {
      return SurahReader(
        key: ValueKey('${_selectedSurah}_$_initialAyah'),
        surah: kSurahs[_selectedSurah! - 1],
        initialAyah: _initialAyah,
        onBack: () {
          setState(() => _selectedSurah = null);
          _loadBookmark();
        },
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: const SizedBox.shrink(),
        ),
        const SizedBox(height: 16),
        // Header: icon + title + download-moshaf button
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              NoorIcon(NoorIcons.quranBook, size: 26, color: NoorColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text('القرآن الكريم',
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: NoorColors.primary)),
              ),
              GestureDetector(
                onTap: () => _showMoshafSheet(context),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: NoorColors.primary.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: NoorColors.primary.withValues(alpha: 0.4)),
                  ),
                  child: Icon(Icons.download,
                      size: 17, color: NoorColors.primary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Tab switcher
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: context.noorCard.withValues(alpha: NoorColors.cardOpacity),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.noorBorder),
            ),
            child: Row(
              children: [
                _tabBtn('السور', _QuranTab.surahs),
                _tabBtn('الأجزاء', _QuranTab.juz),
                _tabBtn('الأحزاب', _QuranTab.hizb),
                _tabBtn('بحث', _QuranTab.search),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(child: _buildTab()),
      ],
    );
  }

  Widget _tabBtn(String label, _QuranTab t) {
    final active = _tab == t;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = t),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active ? NoorColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Text(label,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: active ?  NoorColors.bgA : context.noorMutedFg)),
        ),
      ),
    );
  }

  Widget _buildTab() {
    switch (_tab) {
      case _QuranTab.surahs:
        return _surahsTab();
      case _QuranTab.juz:
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
          children: [
            for (final j in _juzData)
              _indexTile(
                title: j.name,
                subtitle: '${kSurahs[j.surah - 1].name} — الآية ${arNum(j.ayah)}',
                onTap: () => _openSurah(j.surah, j.ayah),
              ),
          ],
        );
      case _QuranTab.hizb:
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
          children: [
            for (final h in _hizbData)
              _indexTile(
                title: 'الحزب ${h.hizb}',
                subtitle:
                    '${kSurahs[h.surah - 1].name} — الآية ${arNum(h.ayah)} (جزء ${arNum(h.juz)})',
                onTap: () => _openSurah(h.surah, h.ayah),
              ),
          ],
        );
      case _QuranTab.search:
        return _searchTab();
    }
  }

  Widget _indexTile(
      {required String title,
      required String subtitle,
      required VoidCallback onTap}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: context.noorCard.withValues(alpha: NoorColors.cardOpacity),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.noorBorder.withValues(alpha: 0.6)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: context.noorFg)),
                      const SizedBox(height: 2),
                      Text(subtitle,
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 12,
                              color: context.noorMutedFg)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: context.noorMutedFg, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _surahsTab() {
    final q = _search.trim();
    final list = q.isEmpty
        ? kSurahs
        : kSurahs.where((s) => s.name.contains(q) || '${s.number}' == q).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      children: [
        TextField(
          controller: _searchCtrl,
          onChanged: (v) {
            setState(() => _search = v);
            final q = v.trim();
            final hit = kSurahs.any((s) => s.name.contains(q) || '${s.number}' == q);
            if (q.isNotEmpty && !hit) {
              CharacterController.instance.show(CharacterState.emptyScreen);
            } else {
              CharacterController.instance.rest();
            }
          },
          style: TextStyle(fontFamily: 'Tajawal', fontSize: 14, color: context.noorFg),
          decoration: _searchDecoration('ابحث عن سورة...', q),
        ),
        if (_bookmark != null) ...[
          const SizedBox(height: 10),
          _bookmarkCard(),
        ],
        const SizedBox(height: 10),
        for (final s in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: context.noorCard.withValues(alpha: NoorColors.cardOpacity),
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _openSurah(s.number),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                              '${s.revelation == 'Meccan' ? 'مكية' : 'مدنية'} • ${arNum(s.ayahs)} ${s.ayahs >= 3 && s.ayahs <= 10 ? 'آيات' : 'آية'}',
                              style: TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 12,
                                  color: context.noorMutedFg),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded,
                          color: context.noorMutedFg, size: 20),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _bookmarkCard() {
    final b = _bookmark!;
    final s = kSurahs[b['surah']! - 1];
    return GestureDetector(
      onTap: () => _openSurah(b['surah']!, b['ayah']!),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: NoorColors.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: NoorColors.primary.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(Icons.bookmark, size: 18, color: NoorColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('متابعة القراءة',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 11,
                          color: NoorColors.primary,
                          fontWeight: FontWeight.bold)),
                  Text('${s.name} — الآية ${b['ayah']}',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 13,
                          color: context.noorFg)),
                ],
              ),
            ),
            Icon(Icons.play_arrow, size: 20, color: NoorColors.primary),
          ],
        ),
      ),
    );
  }

  Widget _searchTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      children: [
        TextField(
          controller: _qCtrl,
          onChanged: _onSearchChanged,
          style: TextStyle(fontFamily: 'Tajawal', fontSize: 14, color: context.noorFg),
          decoration: _searchDecoration('ابحث في نص القرآن (٣ أحرف على الأقل)...', ''),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilterChip(
            selected: _withBasmala,
            label: Text('تضمين البسملة',
                style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, color: context.noorFg)),
            onSelected: (v) {
              setState(() => _withBasmala = v);
              _onSearchChanged(_qCtrl.text);
            },
          ),
        ),
        const SizedBox(height: 10),
        for (final r in _searchResults)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: context.noorCard.withValues(alpha: NoorColors.cardOpacity),
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _openSurah(r['s'] as int, r['a'] as int),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: context.noorBorder.withValues(alpha: 0.6)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r['basmala'] != null
                            ? 'البسملة — في ${arNum(r['basmala'] as int)} سورة'
                            : '${kSurahs[(r['s'] as int) - 1].name} — الآية ${arNum(r['a'] as int)}',
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: NoorColors.primary),
                      ),
                      const SizedBox(height: 4),
                      searchSnippet(r['t'] as String, _qNorm, context.noorFg),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  InputDecoration _searchDecoration(String hint, String q) {
    return InputDecoration(
      hintText: hint,
      hintStyle:
          TextStyle(fontFamily: 'Tajawal', fontSize: 14, color: context.noorMutedFg),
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
        borderSide: BorderSide(color: NoorColors.primary, width: 1.5),
      ),
    );
  }

  void _showMoshafSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return FutureBuilder<List<Map<String, dynamic>>>(
          future: rootBundle
              .loadString('assets/data/moshaf.json')
              .then((raw) => (jsonDecode(raw) as List).cast<Map<String, dynamic>>()),
          builder: (ctx, snap) {
            final items = snap.data ?? const <Map<String, dynamic>>[];
            return Container(
              decoration: BoxDecoration(
                color: context.isDark ? NoorColors.bgDark : NoorColors.bgLight,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
                border: Border.all(color: context.noorBorder),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                        color: context.noorBorder,
                        borderRadius: BorderRadius.circular(2)),
                  ),
                  const SizedBox(height: 12),
                  Text('تحميل المصحف',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: context.noorFg)),
                  const SizedBox(height: 12),
                  if (snap.connectionState != ConnectionState.done)
                    Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(color: NoorColors.primary),
                    )
                  else
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: items.length,
                        itemBuilder: (_, i) {
                          final m = items[i];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: context.noorCard.withValues(
                                  alpha: NoorColors.cardOpacity),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: context.noorBorder),
                            ),
                            child: Row(
                              children: [
                                NoorIcon(NoorIcons.quranBook,
                                    size: 22, color: NoorColors.primary),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(m['name'] as String,
                                          style: TextStyle(
                                              fontFamily: 'Tajawal',
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: context.noorFg)),
                                      Text(m['description'] as String,
                                          style: TextStyle(
                                              fontFamily: 'Tajawal',
                                              fontSize: 11,
                                              color: context.noorMutedFg)),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(Icons.download,
                                      size: 20, color: NoorColors.primary),
                                  onPressed: () => launchUrl(
                                      Uri.parse(m['download_link'] as String),
                                      mode: LaunchMode.externalApplication),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

/// Decorative numbered marker (like the original AyahMarker / surah index marker).
class SurahNumberMarker extends StatelessWidget {
  final int number;
  final double size;
  final bool bookmarked;
  const SurahNumberMarker(
      {super.key, required this.number, this.size = 40, this.bookmarked = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _MarkerPainter(),
          ),
          if (bookmarked)
            Positioned(
              top: size * 0.06,
              left: size * 0.06,
              child: Icon(Icons.bookmark,
                  size: size * 0.3, color: NoorColors.primary),
            ),
          Text(
            arNum(number),
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: size * 0.32,
                fontWeight: FontWeight.bold,
                color: context.noorFg),
          ),
        ],
      ),
    );
  }
}

class _MarkerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final paint = Paint()
      ..color = NoorColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.03;
    canvas.drawCircle(c, r * 0.92, paint);
    canvas.drawCircle(c, r * 0.78, paint..strokeWidth = size.width * 0.015);
    final dot = Paint()..color = NoorColors.primary;
    for (var i = 0; i < 8; i++) {
      final a = i * 3.14159265 / 4;
      canvas.drawCircle(
          Offset(c.dx + r * 0.85 * math.cos(a), c.dy + r * 0.85 * math.sin(a)),
          size.width * 0.02,
          dot);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

enum _ReaderMode { normal, listen, tafsir }

/// Reading view for one surah — full port of the original reader.
class SurahReader extends StatefulWidget {
  final SurahMeta surah;
  final int initialAyah;
  final VoidCallback onBack;
  const SurahReader(
      {super.key,
      required this.surah,
      this.initialAyah = 1,
      required this.onBack});

  @override
  State<SurahReader> createState() => _SurahReaderState();
}

class _SurahReaderState extends State<SurahReader> {
  static const double _fontMin = 1.2, _fontMax = 2.8, _fontStep = 0.15;

  List<String>? _ayahs; // raw uthmani texts
  String? _error;
  final Map<int, GlobalKey> _keys = {};
  final ScrollController _readerCtrl = ScrollController();
  int? _selected;
  _ReaderMode _mode = _ReaderMode.normal;
  double _fontScale = 1.75;
  bool _showJump = false;
  final _jumpCtrl = TextEditingController();
  Map<String, int>? _bookmark;

  final AudioPlayer _wordPlayer = AudioPlayer();
  final AudioPlayer _readPlayer = AudioPlayer();
  (int, int)? _playingWord; // (ayah, wordIdx)
  int? _readingAyah;
  String _reciter = kQuranReciters.first.$1;
  StreamSubscription? _readComplete;
  Map<String, dynamic>? _tafsir;

  @override
  void initState() {
    super.initState();
    for (var i = 1; i <= widget.surah.ayahs; i++) {
      _keys[i] = GlobalKey();
    }
    _load();
  }

  @override
  void dispose() {
    _readComplete?.cancel();
    _readerCtrl.dispose();
    _wordPlayer.dispose();
    _readPlayer.dispose();
    _jumpCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final raw =
          await rootBundle.loadString('assets/data/quran-uthmani-full.json');
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      final prefix = '${widget.surah.number}:';
      final ayahs = list
          .where((v) => (v['verse_key'] as String).startsWith(prefix))
          .map((v) => (v['text_uthmani'] as String).replaceAll('﻿', ''))
          .toList();
      final prefs = await SharedPreferences.getInstance();
      _fontScale = prefs.getDouble('quran_font_size') ?? 1.75;
      final bm = prefs.getString('quran_bookmark');
      if (bm != null) {
        try {
          final m = jsonDecode(bm) as Map<String, dynamic>;
          _bookmark = {'surah': m['surah'] as int, 'ayah': m['ayah'] as int};
        } catch (_) {}
      }
      setState(() => _ayahs = ayahs);
      if (kIsWeb && Uri.base.queryParameters['tafsir'] == '1') {
        Future.delayed(const Duration(seconds: 2), () { if (mounted) _showTafsir(widget.initialAyah); });
      }
      if (widget.initialAyah > 1) {
        setState(() => _selected = widget.initialAyah);
        WidgetsBinding.instance.addPostFrameCallback(
            (_) => _scrollToAyah(widget.initialAyah, instant: true));
      }
    } catch (e) {
      setState(() => _error = 'السورة غير متوفرة في الملف المحلي');
    }
  }

  String _displayText(int ayahNum) {
    final raw = _ayahs![ayahNum - 1];
    if (ayahNum == 1 &&
        widget.surah.number != 1 &&
        widget.surah.number != 9) {
      return stripBasmala(raw);
    }
    return raw;
  }

  void _scrollToAyah(int n, {bool instant = false, int attempt = 0}) {
    final ctx = _keys[n]?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx,
          duration: instant ? Duration.zero : const Duration(milliseconds: 400),
          alignment: 0.3,
          curve: Curves.easeInOut);
      return;
    }
    // Block not built yet (lazy list): walk toward it from the nearest built
    // ayah, one viewport at a time, until its block exists.
    if (attempt > 60 || !_readerCtrl.hasClients) return;
    int? lo, hi;
    for (final e in _keys.entries) {
      if (e.value.currentContext == null) continue;
      if (lo == null || e.key < lo) lo = e.key;
      if (hi == null || e.key > hi) hi = e.key;
    }
    final pos = _readerCtrl.position;
    if (lo == null || hi == null) {
      pos.jumpTo((240 + ((n - 1) / _chunk) * 850.0 * (_fontScale / 1.75)).clamp(0.0, pos.maxScrollExtent));
    } else {
      double y(int k) {
        final rb = _keys[k]!.currentContext!.findRenderObject() as RenderBox;
        return rb.localToGlobal(Offset.zero).dy;
      }
      final ppa = hi > lo ? ((y(hi) - y(lo)).abs() / (hi - lo)).clamp(40.0, 400.0) : 140.0;
      final near = (n - lo).abs() < (n - hi).abs() ? lo : hi;
      final delta = (n - near) * ppa;
      pos.jumpTo((pos.pixels + delta - (delta > 0 ? 0 : 300)).clamp(0.0, pos.maxScrollExtent));
    }
    WidgetsBinding.instance.addPostFrameCallback(
        (_) { if (mounted) _scrollToAyah(n, instant: instant, attempt: attempt + 1); });
  }

  Future<void> _setFontScale(double v) async {
    final nv = v.clamp(_fontMin, _fontMax);
    setState(() => _fontScale = nv);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('quran_font_size', nv);
  }

  Future<void> _saveBookmark(int ayah) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('quran_bookmark',
        jsonEncode({'surah': widget.surah.number, 'ayah': ayah}));
    setState(() => _bookmark = {'surah': widget.surah.number, 'ayah': ayah});
  }

  void _onAyahTap(int n) {
    if (_mode == _ReaderMode.tafsir) {
      _showTafsir(n);
      return;
    }
    if (_mode == _ReaderMode.listen) return; // words are tappable instead
    setState(() => _selected = _selected == n ? null : n);
    if (_selected != null) _scrollToAyah(n);
  }

  Future<void> _playWord(int ayah, int wordIdx) async {
    setState(() => _playingWord = (ayah, wordIdx));
    try {
      await _wordPlayer
          .play(UrlSource(wordAudioUrl(widget.surah.number, ayah, wordIdx)));
    } catch (_) {}
    _wordPlayer.onPlayerComplete.first.then((_) {
      if (mounted) setState(() => _playingWord = null);
    });
  }

  Future<void> _toggleReading() async {
    if (_readingAyah != null) {
      await _readPlayer.stop();
      setState(() => _readingAyah = null);
      return;
    }
    _readComplete ??= _readPlayer.onPlayerComplete.listen((_) {
      if (!mounted || _readingAyah == null) return;
      final next = _readingAyah! + 1;
      if (next <= widget.surah.ayahs) {
        _playReadingAyah(next);
      } else {
        setState(() => _readingAyah = null);
      }
    });
    _playReadingAyah(1);
  }

  Future<void> _playReadingAyah(int n) async {
    setState(() => _readingAyah = n);
    _scrollToAyah(n);
    try {
      await _readPlayer
          .play(UrlSource(ayahAudioUrl(_reciter, widget.surah.number, n)));
    } catch (_) {}
  }

  static const _tafsirBooks = <(String, String, String)>[
    ('muyassar', 'الميسر', 'التفسير الميسر'),
    ('saadi', 'السعدي', 'تفسير السعدي'),
    ('jalalayn', 'الجلالين', 'تفسير الجلالين'),
  ];
  final Map<String, Map<String, dynamic>> _tafsirCache = {};

  Future<String?> _tafsirText(String book, int ayah) async {
    var m = _tafsirCache[book];
    m ??= _tafsirCache[book] = jsonDecode(
        await rootBundle.loadString('assets/data/tafsir-$book.json')) as Map<String, dynamic>;
    final sn = widget.surah.number;
    var t = m['$sn:$ayah'] as String?;
    if (t != null && t.startsWith('@')) t = m['$sn:${t.substring(1)}'] as String?;
    return t;
  }

  Future<void> _showTafsir(int ayah) async {
    final prefs = await SharedPreferences.getInstance();
    var book = prefs.getString('tafsir_book') ?? 'muyassar';
    var text = await _tafsirText(book, ayah);
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
        final title = _tafsirBooks.firstWhere((e) => e.$1 == book).$3;
        return AlertDialog(
          backgroundColor: context.isDark ? NoorColors.bgDark : NoorColors.bgLight,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: context.noorBorder)),
          title: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('$title — الآية $ayah',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: NoorColors.primary)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, alignment: WrapAlignment.center, children: [
              for (final b in _tafsirBooks)
                ChoiceChip(
                  label: Text(b.$2, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 13)),
                  selected: book == b.$1,
                  onSelected: (_) async {
                    final t = await _tafsirText(b.$1, ayah);
                    prefs.setString('tafsir_book', b.$1);
                    setD(() {
                      book = b.$1;
                      text = t;
                    });
                  },
                ),
            ]),
          ]),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Text(text ?? 'لا يوجد تفسير متاح لهذه الآية في هذا الكتاب',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 14,
                      height: 1.8,
                      color: context.noorFg)),
            ),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('إغلاق',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontWeight: FontWeight.bold,
                      color: NoorColors.primary)),
            ),
          ],
        );
      }),
    );
  }

  int get _juzOfSurah {
    var j = 1;
    for (final e in _juzData) {
      if (e.surah <= widget.surah.number) j = e.juz;
    }
    return j;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.surah;
    return Column(
      children: [
        const SizedBox(height: 12),
        // Row 1: name + info
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              Text('سُورَةُ ${s.name}',
                  style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: context.noorFg)),
              Text(
                '${s.revelation == 'Meccan' ? 'مكية' : 'مدنية'} • ${arNum(s.ayahs)} ${s.ayahs >= 3 && s.ayahs <= 10 ? 'آيات' : 'آية'} • الجزء ${arNum(_juzOfSurah)}',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 12,
                    color: context.noorMutedFg),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        // Row 2: controls
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              IconButton(
                onPressed: widget.onBack,
                icon: Icon(Icons.close, color: context.noorFg, size: 22),
              ),
              _ctrlBtn(
                  child: Icon(Icons.tag, size: 15, color: context.noorFg),
                  onTap: () => setState(() => _showJump = !_showJump)),
              _ctrlBtn(
                  child: Text('A−',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 12,
                          color: context.noorFg)),
                  onTap: () => _setFontScale(_fontScale - _fontStep)),
              _ctrlBtn(
                  child: Text('A+',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 12,
                          color: context.noorFg)),
                  onTap: () => _setFontScale(_fontScale + _fontStep)),
              _ctrlBtn(
                  child: Icon(Icons.bookmark,
                      size: 15, color: NoorColors.primary),
                  onTap: () {
                    final b = _bookmark;
                    if (b != null && b['surah'] == widget.surah.number) {
                      _scrollToAyah(b['ayah']!);
                      setState(() => _selected = b['ayah']);
                    }
                  }),
              _ctrlBtn(
                  child: Icon(
                      _readingAyah != null ? Icons.stop : Icons.play_arrow,
                      size: 17,
                      color: NoorColors.primary),
                  onTap: _toggleReading),
              _ctrlBtn(
                  active: _mode == _ReaderMode.listen,
                  child: Icon(Icons.headphones,
                      size: 15,
                      color: _mode == _ReaderMode.listen
                          ? NoorColors.primary
                          : context.noorFg),
                  onTap: () => setState(() => _mode =
                      _mode == _ReaderMode.listen
                          ? _ReaderMode.normal
                          : _ReaderMode.listen)),
              _ctrlBtn(
                  active: _mode == _ReaderMode.tafsir,
                  child: Icon(Icons.description_outlined,
                      size: 15,
                      color: _mode == _ReaderMode.tafsir
                          ? NoorColors.primary
                          : context.noorFg),
                  onTap: () => setState(() => _mode =
                      _mode == _ReaderMode.tafsir
                          ? _ReaderMode.normal
                          : _ReaderMode.tafsir)),
            ],
          ),
        ),
        if (_showJump) _jumpRow(),
        if (_mode == _ReaderMode.listen)
          _hint('وضع الاستماع: اضغط على أي كلمة لسماع نطقها'),
        if (_mode == _ReaderMode.tafsir)
          _hint('وضع التفسير: اضغط على أي آية لعرض التفسير الميسر'),
        if (_readingAyah != null) _readingBar(),
        if (_selected != null && _mode == _ReaderMode.normal) _selectionBar(_selected!),
        const SizedBox(height: 8),
        Expanded(
          child: _error != null
              ? Center(
                  child: Text(_error!,
                      style: TextStyle(
                          fontFamily: 'Tajawal', color: context.noorMutedFg)))
              : _ayahs == null
                  ? Center(
                      child: CircularProgressIndicator(
                          color: NoorColors.primary))
                  : _buildReader(),
        ),
      ],
    );
  }

  Widget _ctrlBtn(
      {required Widget child, required VoidCallback onTap, bool active = false}) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 34,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: active
                ? NoorColors.primary.withValues(alpha: 0.18)
                : context.noorCard.withValues(alpha: NoorColors.cardOpacity),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: active
                    ? NoorColors.primary.withValues(alpha: 0.6)
                    : context.noorBorder),
          ),
          child: Center(child: child),
        ),
      ),
    );
  }

  Widget _hint(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(text,
          style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 11,
              color: context.noorMutedFg)),
    );
  }

  Widget _jumpRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _jumpCtrl,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: 'Tajawal', fontSize: 14, color: context.noorFg),
              decoration: InputDecoration(
                hintText: 'رقم الآية (من ١ إلى ${arNum(widget.surah.ayahs)})',
                hintStyle: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 13,
                    color: context.noorMutedFg),
                filled: true,
                fillColor:
                    context.noorCard.withValues(alpha: NoorColors.cardOpacity),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: context.noorBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: context.noorBorder),
                ),
              ),
              onSubmitted: (_) => _doJump(),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _doJump,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: NoorColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child:  Text('انتقال',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: NoorColors.bgA)),
            ),
          ),
        ],
      ),
    );
  }

  void _doJump() {
    final n = int.tryParse(_jumpCtrl.text.trim());
    if (n != null && n >= 1 && n <= widget.surah.ayahs) {
      setState(() {
        _selected = n;
        _showJump = false;
      });
      _jumpCtrl.clear();
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _scrollToAyah(n));
    }
  }

  Widget _readingBar() {
    final name =
        kQuranReciters.firstWhere((r) => r.$1 == _reciter,
            orElse: () => kQuranReciters.first).$2;
    return GestureDetector(
      onTap: _showReciterPicker,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: NoorColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: NoorColors.primary.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Icon(Icons.graphic_eq, size: 18, color: NoorColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text('$name — الآية $_readingAyah',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: NoorColors.primary)),
            ),
            Text('تغيير القارئ',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 10,
                    color: context.noorMutedFg)),
          ],
        ),
      ),
    );
  }

  void _showReciterPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: context.isDark ? NoorColors.bgDark : NoorColors.bgLight,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: Border.all(color: context.noorBorder),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: context.noorBorder,
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 12),
            Text('اختر القارئ',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: context.noorFg)),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: kQuranReciters.length,
                itemBuilder: (_, i) {
                  final r = kQuranReciters[i];
                  final active = r.$1 == _reciter;
                  return ListTile(
                    dense: true,
                    title: Text(r.$2,
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 14,
                            fontWeight:
                                active ? FontWeight.bold : FontWeight.normal,
                            color: active
                                ? NoorColors.primary
                                : context.noorFg)),
                    trailing: active
                        ? Icon(Icons.check_circle,
                            size: 18, color: NoorColors.primary)
                        : null,
                    onTap: () {
                      setState(() => _reciter = r.$1);
                      Navigator.pop(ctx);
                      if (_readingAyah != null) {
                        _playReadingAyah(_readingAyah!);
                      }
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _goldRule({double h = 2, double opacity = 0.7}) {
    return Container(
        height: h,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            Colors.transparent,
            NoorColors.primary.withValues(alpha: opacity),
            Colors.transparent,
          ]),
        ));
  }

  static const int _chunk = 6; // ayahs per lazily built block

  Widget _buildReader() {
    final s = widget.surah;
    final fontPx = _fontScale * 16;
    final total = _ayahs!.length;
    final chunks = (total + _chunk - 1) ~/ _chunk;
    final cardColor = context.noorCard.withValues(alpha: NoorColors.cardOpacity);
    return ListView.builder(
      controller: _readerCtrl,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      itemCount: chunks + 2,
      itemBuilder: (ctx, i) {
        if (i == 0) {
          return Container(
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Column(
              children: [
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(children: [
                  _goldRule(h: 3, opacity: 0.5),
                  const SizedBox(height: 2),
                  _goldRule(h: 1, opacity: 0.8),
                  const SizedBox(height: 2),
                  _goldRule(h: 3, opacity: 0.5),
                ]),
              ),
              const SizedBox(height: 12),
              // Framed surah banner
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 32),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                decoration: BoxDecoration(
                  border: Border.all(
                      color: NoorColors.primary.withValues(alpha: 0.55),
                      width: 1.5),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text('سُورَةُ ${s.name}',
                    style: TextStyle(
                        fontFamily: 'Scheherazade New',
                        fontSize: fontPx * 0.95,
                        color: NoorColors.primary)),
              ),
              if (s.number != 1 && s.number != 9) ...[
                const SizedBox(height: 10),
                Text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                        fontFamily: 'Scheherazade New',
                        fontSize: fontPx * 0.9,
                        color: context.noorFg)),
              ],
              const SizedBox(height: 12),
              ],
            ),
          );
        }
        if (i == chunks + 1) {
          return Container(
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
            ),
            child: Column(
              children: [
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(children: [
                  _goldRule(h: 3, opacity: 0.5),
                  const SizedBox(height: 2),
                  _goldRule(h: 1, opacity: 0.8),
                  const SizedBox(height: 2),
                  _goldRule(h: 3, opacity: 0.5),
                ]),
              ),
              const SizedBox(height: 10),
              ],
            ),
          );
        }
        final from = (i - 1) * _chunk + 1;
        final to = (from + _chunk - 1).clamp(1, total);
        return Container(
          color: cardColor,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text.rich(
            TextSpan(children: _buildAyahSpans(from, to)),
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
          ),
        );
      },
    );
  }

  List<InlineSpan> _buildAyahSpans(int from, int to) {
    final ayahs = _ayahs!;
    final fontPx = _fontScale * 16;
    final base = TextStyle(
      fontFamily: 'Scheherazade New',
      fontSize: fontPx,
      height: 2.0,
      color: context.noorFg,
    );
    final spans = <InlineSpan>[];
    for (var n = from; n <= to; n++) {
      final isSelected = _selected == n;
      final isBookmarked = _bookmark != null &&
          _bookmark!['surah'] == widget.surah.number &&
          _bookmark!['ayah'] == n;
      final isReading = _readingAyah == n;

      // Highlight by colour only (no background boxes): a selected / playing
      // ayah turns gold so the text keeps reading as one clean flow.
      final Color? hiColor =
          (isSelected || isReading) ? NoorColors.accentSoft : null;

      final text = _displayText(n);
      final words =
          text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
      final recognizer = TapGestureRecognizer()
        ..onTap = () => _onAyahTap(n);

      for (var w = 0; w < words.length; w++) {
        if (_mode == _ReaderMode.listen) {
          final idx = w + 1;
          spans.add(TextSpan(
            text: '${words[w]} ',
            recognizer: TapGestureRecognizer()
              ..onTap = () => _playWord(n, idx),
            style: base.copyWith(
              color: _playingWord == (n, idx) ? NoorColors.accentSoft : hiColor,
              fontWeight: _playingWord == (n, idx) ? FontWeight.bold : null,
            ),
          ));
        } else {
          spans.add(TextSpan(
            text: '${words[w]} ',
            recognizer: recognizer,
            style: base.copyWith(color: hiColor),
          ));
        }
      }
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: GestureDetector(
          onTap: () => _onAyahTap(n),
          child: SurahNumberMarker(
              key: _keys[n],
              number: n,
              size: fontPx,
              bookmarked: isBookmarked),
        ),
      ));
      spans.add(TextSpan(text: ' ', recognizer: recognizer, style: base));
    }
    return spans;
  }

  Widget _selectionBar(int n) {
    final ayahs = _ayahs!;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: NoorColors.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: NoorColors.primary.withValues(alpha: 0.35)),
      ),
      child: Row(children: [
        Text('الآية $n',
            style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 13, color: NoorColors.primary)),
        const Spacer(),
        _inlineBtn(Icons.bookmark_add_outlined, 'حفظ', () {
          _saveBookmark(n);
          setState(() => _selected = null);
        }),
        _inlineBtn(Icons.menu_book_outlined, 'تفسير', () => _showTafsir(n)),
        _inlineBtn(Icons.copy, 'نسخ', () async {
          await Clipboard.setData(ClipboardData(
              text: '${widget.surah.name} — الآية ${arNum(n)}\n\n${ayahs[n - 1]}'));
          if (mounted) setState(() => _selected = null);
        }),
        _inlineBtn(Icons.share, 'مشاركة', () {
          Share.share(
              '${widget.surah.name} — الآية ${arNum(n)}\n\n${ayahs[n - 1]}\n\n📱 من تطبيق نور');
          setState(() => _selected = null);
        }),
        GestureDetector(
          onTap: () => setState(() => _selected = null),
          child: Padding(
            padding: const EdgeInsets.only(right: 4, left: 2),
            child: Icon(Icons.close, size: 18, color: context.noorMutedFg),
          ),
        ),
      ]),
    );
  }

  Widget _inlineBtn(IconData icon, String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: NoorColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
            border:
                Border.all(color: NoorColors.primary.withValues(alpha: 0.4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 12, color: NoorColors.primary),
              const SizedBox(width: 4),
              Text(label,
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: NoorColors.primary,
                      height: 1.2)),
            ],
          ),
        ),
      ),
    );
  }
}
