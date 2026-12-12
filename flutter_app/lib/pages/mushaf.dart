import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../asset_packs.dart';
import '../quran_gate.dart';
import '../quran_meta.dart';
import '../theme.dart';
import '../ui_kit.dart';
import '../mushaf_rosette.dart';
import 'quran.dart' show kQuranReciters, ayahAudioUrl;

/// Lazily loads the King Fahd Complex per-page glyph fonts (QCF v1).
/// Zoom limits for "حجم الخط": the printed sheet scaled up, never shrunk.
const double _kZoomMin = 1.0;
const double _kZoomMax = 2.6;
/// The wash behind a selected ayah. He picked this teal: it separates the ayah
/// from the sepia paper without pulling the eye off the words.
const Color kSelTeal = Color(0xFF2E7D6B);

class QcfFonts {
  static final Map<String, Future<void>> _f = {};
  static Future<void> _load(String fam, String asset) {
    final cached = _f[fam];
    if (cached != null) return cached;
    final fut = () async {
      final l = FontLoader(fam);
      // The page fonts live in the downloaded pack, not in the APK. If the pack
      // is not there yet this throws on purpose: the page must not paint with
      // a fallback font, because the fallback draws the print's presentation
      // forms as isolated letters and looks like a broken mushaf.
      final rel = asset.replaceFirst('assets/', '');
      final packed = AssetPacks.instance.fileFor(rel);
      if (packed == null) {
        throw StateError('page font $rel is not in the pack yet');
      }
      l.addFont(Future.value(ByteData.sublistView(packed.readAsBytesSync())));
      await l.load();
    }();
    _f[fam] = fut;
    // A failed load must never stay cached: the pack can land a minute later,
    // and the same family has to be able to load on the next attempt.
    fut.then((_) {}, onError: (Object _, StackTrace __) {
      if (identical(_f[fam], fut)) _f.remove(fam);
    });
    return fut;
  }
  static final Map<int, Future<void>> _pf = {};
  static final Set<int> ready = {};
  static bool isReady(int page) => ready.contains(page);
  static Future<void> ensure(int page) {
    final cached = _pf[page];
    if (cached != null) return cached;
    final fut = () async {
      await Future.wait([
        // The pack unpacks the fonts at qcf/<name>.ttf, not under assets/.
        _load('QCF$page', 'qcf/p$page.ttf'),
        _load('QCF1', 'qcf/p1.ttf'),
        _load('QCFSura', 'qcf/sura_names.ttf'),
      ]);
      ready.add(page);
    }();
    _pf[page] = fut;
    fut.then((_) {}, onError: (Object _, StackTrace __) {
      if (identical(_pf[page], fut)) _pf.remove(page);
    });
    return fut;
  }

  /// Forget every loaded family. Only the tests use it, to prove that a load
  /// that failed before the pack arrived can succeed once it has.
  @visibleForTesting
  static void debugReset() {
    _f.clear();
    _pf.clear();
    ready.clear();
  }

  /// Warm the fonts of the pages around [page] so a swipe never shows a blank page.
  static void preload(int page, {int ahead = 3, int behind = 2}) {
    for (var p = page - behind; p <= page + ahead; p++) {
      if (p >= 1 && p <= 604) ensure(p);
    }
  }
}

/// Data of the Madinah mushaf (604 pages, 15 lines per page).
class MushafData {
  static List<List<dynamic>>? _pages;
  static final Map<int, int> _firstPage = {};

  static Future<List<List<dynamic>>> load() async {
    if (_pages != null) return _pages!;
    final raw = await rootBundle.loadString('assets/data/mushaf_qcf.json');
    final j = jsonDecode(raw) as List;
    _pages = [for (final p in j) (p as List)];
    for (var i = 0; i < _pages!.length; i++) {
      for (final ln in _pages![i]) {
        for (final w in (ln[1] as List)) {
          final key = (w[1] as int) * 1000 + (w[2] as int);
          _firstPage.putIfAbsent(key, () => i + 1);
        }
      }
    }
    return _pages!;
  }

  static int pageOf(int surah, int ayah) => _firstPage[surah * 1000 + ayah] ?? 1;
}

const _juzStart = <int>[1, 22, 42, 62, 82, 102, 122, 142, 162, 182, 202, 222, 242, 262, 282, 302, 322, 342, 362, 382, 402, 422, 442, 462, 482, 502, 522, 542, 562, 582];
const kJuzNames = <String>[
  'الأول', 'الثاني', 'الثالث', 'الرابع', 'الخامس', 'السادس', 'السابع', 'الثامن',
  'التاسع', 'العاشر', 'الحادي عشر', 'الثاني عشر', 'الثالث عشر', 'الرابع عشر',
  'الخامس عشر', 'السادس عشر', 'السابع عشر', 'الثامن عشر', 'التاسع عشر', 'العشرون',
  'الحادي والعشرون', 'الثاني والعشرون', 'الثالث والعشرون', 'الرابع والعشرون',
  'الخامس والعشرون', 'السادس والعشرون', 'السابع والعشرون', 'الثامن والعشرون',
  'التاسع والعشرون', 'الثلاثون',
];

int juzOfPage(int p) {
  var j = 1;
  for (var i = 0; i < _juzStart.length; i++) {
    if (p >= _juzStart[i]) j = i + 1;
  }
  return j;
}

String _ar(int n) => '$n'.split('').map((c) => String.fromCharCode(0x0660 + int.parse(c))).join();

enum _Paper { cream, white, night }

class MushafReader extends StatefulWidget {
  final int initialPage;
  /// Demo-only: which fill strategy the page uses. 'a' keeps the whole frame
  /// and fills the leftover bands with paper, 'b' fills the screen height and
  /// lets the sides go, 'c' fills most of the height. Null is 'a'.
  final String demoFill;
  final int? highlightSurah, highlightAyah;
  final VoidCallback onBack;
  final void Function(int surah, int ayah)? onAyahMode;
  /// Screenshot hook: open with the reader's top and bottom bars already
  /// hidden, the way the page looks after the auto-hide or a tap.
  final bool demoBarsHidden;
  /// Screenshot hook: open with this ayah already selected, and with its
  /// action sheet up unless [demoSheet] is false.
  final (int, int)? demoSelect;
  final bool demoSheet;
  /// Screenshot hook: which colour marks the selected ayah.
  final Color? demoSelColor;
  /// Screenshot hook: open the tafsir of this ayah.
  final (int, int)? demoTafsir;
  /// Screenshot hook: open at a given magnification, the way the reader looks
  /// after the zoom button has been pressed.
  final double? demoZoom;

  /// Screenshot harnesses run without a platform audio plugin, and a player
  /// built there floods the test with channel errors and stalls the frame
  /// capture. The reader then simply has no player.
  static bool testMode = false;
  const MushafReader({
    this.demoFill = 'a',
    super.key,
    required this.initialPage,
    required this.onBack,
    this.highlightSurah,
    this.highlightAyah,
    this.onAyahMode,
    this.demoBarsHidden = false,
    this.demoZoom,
    this.demoSelect,
    this.demoSheet = true,
    this.demoSelColor,
    this.demoTafsir,
  });

  @override
  State<MushafReader> createState() => _MushafReaderState();
}

class _MushafReaderState extends State<MushafReader> {
  List<List<dynamic>>? _pages;
  late PageController _pc;
  int _page = 1;
  bool _chrome = true;
  _Paper _paper = _Paper.cream;
  /// "حجم الخط" is not a glyph scale: the printed page is a fixed 15-line
  /// grid, so the whole sheet zooms, frame and glyphs together, and the
  /// reader pans the enlarged sheet. See _ZoomBox.
  double _zoom = 1.0;
  /// One press of the zoom button, in order, back to the whole page at the end.
  static const kZoomSteps = [1.0, 1.4, 1.8, 2.2, 2.6];
  Future<void> _cycleZoom() async {
    final i = kZoomSteps.indexWhere((z) => z > _zoom + 0.01);
    final next = i < 0 ? 1.0 : kZoomSteps[i];
    setState(() => _zoom = next);
    (await SharedPreferences.getInstance()).setDouble('mushaf_zoom', next);
  }
  (int, int)? _sel; // selected ayah
  /// Where each page's three cartouche patches sit, as fractions of the frame.
  /// Cut from that page's own scan, so the juz, the surah and the page number
  /// are the print's pixels, not type we set.
  static Map<String, List<List<double>>>? _rects;
  static Future<void> _loadRects() async {
    if (_rects != null) return;
    final raw = await rootBundle.loadString('assets/mushaf/frames/p/rects.json');
    final m = jsonDecode(raw) as Map<String, dynamic>;
    _rects = {
      for (final e in m.entries)
        e.key: [
          for (final r in (e.value as List))
            [for (final v in (r as List)) (v as num).toDouble()]
        ]
    };
  }
  (int, int)? _hl; // initial highlight
  Set<String> _marks = {};
  (int, int)? _lastRead;
  // audio
  AudioPlayer? _player;
  List<(int, int)> _queue = [];
  int _qi = -1;
  bool _playing = false;
  String _reciter = kQuranReciters.first.$1;
  StreamSubscription? _sub;

  @override
  void initState() {
    _loadRects().then((_) { if (mounted) setState(() {}); });
    super.initState();
    if (widget.demoBarsHidden) _chrome = false;
    if (widget.demoSelect != null) {
      final sel = widget.demoSelect!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (widget.demoSheet) {
          _ayahSheet(sel.$1, sel.$2);
        } else {
          setState(() => _sel = sel);
        }
      });
    }
    if (widget.demoTafsir != null) {
      final t = widget.demoTafsir!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showTafsir(t.$1, t.$2);
      });
    }
    if (widget.demoZoom != null) _zoom = widget.demoZoom!.clamp(_kZoomMin, _kZoomMax);
    _page = widget.initialPage.clamp(1, 604);
    _pc = PageController(initialPage: _page - 1);
    QcfFonts.preload(_page, ahead: 4, behind: 3);
    if (widget.highlightSurah != null) _hl = (widget.highlightSurah!, widget.highlightAyah ?? 1);
    MushafData.load().then((p) {
      if (mounted) setState(() => _pages = p);
    });
    _loadPrefs();
    if (!MushafReader.testMode) {
      _player = AudioPlayer();
      _sub = _player!.onPlayerComplete.listen((_) => _next());
    }
    if (!widget.demoBarsHidden) {
      Future.delayed(const Duration(milliseconds: 2600), () {
        if (mounted) setState(() => _chrome = false);
      });
    }
  }

  Future<void> _loadPrefs() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      _paper = _Paper.values[(p.getInt('mushaf_paper') ?? 0).clamp(0, 2)];
      if (widget.demoZoom == null) {
        _zoom = (p.getDouble('mushaf_zoom') ?? 1.0).clamp(_kZoomMin, _kZoomMax);
      }
      _marks = (p.getStringList('mushaf_marks') ?? []).toSet();
      _reciter = p.getString('mushaf_reciter') ?? _reciter;
      final b = p.getString('quran_bookmark');
      if (b != null) {
        try {
          final m = jsonDecode(b) as Map<String, dynamic>;
          _lastRead = ((m['surah'] as num).toInt(), (m['ayah'] as num).toInt());
        } catch (_) {}
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _player?.dispose();
    _pc.dispose();
    super.dispose();
  }

  Future<void> _savePage(int page) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('mushaf_last_page', page);
    // keep quran_bookmark-compatible "last read" in sync: first ayah of the page
    final ln = _pages![page - 1].first;
    final w = (ln[1] as List).first;
    await p.setInt('last_surah', w[1] as int);
  }

  // ----- paper theme
  // كريمي is the print's paper: the theme's own sheet with the theme's ink on
  // it. It used to paint the sheet with the ink colour and the text with the
  // sheet colour, which made the page read as a dark slab.
  Color get _paperColor => switch (_paper) {
        // كريمي is the print's paper, and the print's frame keeps the print's
        // own colours in every theme. So the sheet is a light paper tinted
        // toward the theme - warm on beige, browner on brown, greener on green
        // - rather than the theme's dark background: a dark sheet is what made
        // the ornate frame go monochrome. The theme shows in the sheet and in
        // the chrome around it, not in the print.
        // A clear wash per theme, the sheet and the frame together: the
        // print's own cream on beige, a warm sepia on brown, a green cast on
        // green. The frame is multiplied by this sheet colour, so it keeps its
        // structure and its colour relationships and simply leans toward the
        // theme - the three themes are different at a glance and none of them
        // is grey.
        // He picked the warm sepia sheet and asked for it in all three themes,
        // so the printed page is the same tone everywhere and the theme shows
        // in the interface around it, not in the paper.
        _Paper.cream => const Color(0xFFEFDCC0),
        _Paper.white => const Color(0xFFFFFFFF),
        _Paper.night =>  NoorColors.bg,
      };
  Color get _ink {
    if (_paper == _Paper.night) return  NoorColors.fg;
    return const Color(0xFF3A2A18);
  }
  Color get _frame => _paper == _Paper.night ?  NoorColors.accentDeep :  NoorColors.border;

  // ----- audio
  List<(int, int)> _ayahsOfPage(int page) {
    final out = <(int, int)>[];
    for (final ln in _pages![page - 1]) {
      for (final w in (ln[1] as List)) {
        final k = (w[1] as int, w[2] as int);
        if (out.isEmpty || out.last != k) out.add(k);
      }
    }
    return out;
  }

  Future<void> _playFrom((int, int) start) async {
    final list = _ayahsOfPage(_page);
    var i = list.indexOf(start);
    if (i < 0) i = 0;
    // queue continues past this page: fill with following pages lazily
    _queue = [...list.sublist(i)];
    _qi = -1;
    await _next();
  }

  Future<void> _next() async {
    if (!mounted) return;
    if (_qi + 1 >= _queue.length) {
      // continue into next page
      final lastP = MushafData.pageOf(_queue.last.$1, _queue.last.$2);
      final np = lastP + 1;
      if (np > 604 || !_playing && _qi >= 0 && false) {
        setState(() => _playing = false);
        return;
      }
      final more = _ayahsOfPage(np).where((a) => a != _queue.last).toList();
      if (more.isEmpty) {
        setState(() => _playing = false);
        return;
      }
      _queue = [..._queue, ...more];
    }
    _qi++;
    final a = _queue[_qi];
    setState(() {
      _playing = true;
      _sel = a;
    });
    final pg = MushafData.pageOf(a.$1, a.$2);
    // follow the recitation across pages
    final onPageNow = _ayahsOfPage(_page).contains(a);
    if (!onPageNow && pg != _page) {
      _pc.animateToPage(pg - 1, duration: const Duration(milliseconds: 450), curve: Curves.easeOut);
    }
    try {
      await _player?.play(UrlSource(ayahAudioUrl(_reciter, a.$1, a.$2)));
    } catch (_) {
      setState(() => _playing = false);
    }
  }

  Future<void> _stopAudio() async {
    await _player?.stop();
    setState(() => _playing = false);
  }

  Future<void> _togglePlay() async {
    if (_playing) {
      await _player?.pause();
      setState(() => _playing = false);
    } else if (_queue.isNotEmpty && _qi >= 0) {
      await _player?.resume();
      setState(() => _playing = true);
    } else {
      await _playFrom(_sel ?? _ayahsOfPage(_page).first);
    }
  }

  // ----- actions
  Future<void> _setLastRead(int s, int a) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('quran_bookmark', jsonEncode({'surah': s, 'ayah': a}));
    setState(() => _lastRead = (s, a));
    HapticFeedback.mediumImpact();
    _toast('تم حفظ علامة آخر قراءة: ${kSurahs[s - 1].name} آية ${_ar(a)}');
  }

  Future<void> _toggleMark(int s, int a) async {
    final k = '$s:$a';
    setState(() => _marks.contains(k) ? _marks.remove(k) : _marks.add(k));
    final p = await SharedPreferences.getInstance();
    await p.setStringList('mushaf_marks', _marks.toList());
    HapticFeedback.lightImpact();
  }

  void _toast(String m) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(m, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Tajawal')),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
    ));
  }

  String _ayahText(int s, int a) {
    final b = StringBuffer();
    for (final pg in _pages!) {
      for (final ln in pg) {
        for (final w in (ln[1] as List)) {
          if (w[1] == s && w[2] == a && w[3] == 0) b.write('${w[0]} ');
        }
      }
    }
    return b.toString().trim();
  }

  static const _tafsirBooks = <(String, String, String)>[
    ('muyassar', 'الميسر', 'التفسير الميسر'),
    ('saadi', 'السعدي', 'تفسير السعدي'),
    ('jalalayn', 'الجلالين', 'تفسير الجلالين'),
  ];
  static final Map<String, Map<String, dynamic>> _tafsirCache = {};

  Future<String?> _tafsirText(String book, int s, int a) async {
    var m = _tafsirCache[book];
    m ??= _tafsirCache[book] = jsonDecode(
        await rootBundle.loadString('assets/data/tafsir-$book.json')) as Map<String, dynamic>;
    var t = m['$s:$a'] as String?;
    if (t != null && t.startsWith('@')) t = m['$s:${t.substring(1)}'] as String?;
    return t;
  }

  /// The tafsir that already ships with the app, opened on the selected ayah.
  Future<void> _showTafsir(int s, int a) async {
    final prefs = await SharedPreferences.getInstance();
    var book = prefs.getString('tafsir_book') ?? 'muyassar';
    var text = await _tafsirText(book, s, a);
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
        final title = _tafsirBooks.firstWhere((e) => e.$1 == book).$3;
        return AlertDialog(
          backgroundColor: context.noorCard,
          title: Text('${kSurahs[s - 1].name} • الآية ${_ar(a)}',
              style:  TextStyle(fontFamily: 'NoorTitle', fontSize: 20, color: kGold, fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 8, children: [
                  for (final b in _tafsirBooks)
                    ChoiceChip(
                      label: Text(b.$2, style:  const TextStyle(fontFamily: 'Tajawal', fontSize: 12.5)),
                      selected: b.$1 == book,
                      onSelected: (_) async {
                        await prefs.setString('tafsir_book', b.$1);
                        final t = await _tafsirText(b.$1, s, a);
                        if (ctx.mounted) setD(() { book = b.$1; text = t; });
                      },
                    ),
                ]),
                const SizedBox(height: 12),
                Text(title, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: NoorColors.accentSoft)),
                const SizedBox(height: 6),
                Text(text ?? 'لا يوجد تفسير متاح لهذه الآية في هذا الكتاب',
                    style:  TextStyle(fontFamily: 'AmiriQuran', fontSize: 19, height: 1.9, color: context.noorFg)),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق', style: TextStyle(fontFamily: 'Tajawal'))),
          ],
        );
      }),
    );
  }

  void _ayahSheet(int s, int a) {
    setState(() => _sel = (s, a));
    final marked = _marks.contains('$s:$a');
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        decoration: BoxDecoration(
          color: context.noorCard,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color:  NoorColors.accentSoft.withValues(alpha: 0.2)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: context.noorBorder, borderRadius: BorderRadius.circular(9))),
          const SizedBox(height: 14),
          Text('${kSurahs[s - 1].name} • الآية ${_ar(a)}',
              style:  TextStyle(fontFamily: 'NoorTitle', fontSize: 22, color: kGold, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.02,
            children: [
              _act(Icons.play_arrow_rounded, 'استمع', () {
                Navigator.pop(ctx);
                _playFrom((s, a));
              }),
              _act(Icons.menu_book_rounded, 'تفسير', () {
                Navigator.pop(ctx);
                _showTafsir(s, a);
              }),
              _act(Icons.bookmark_added_outlined, 'آخر قراءة', () {
                Navigator.pop(ctx);
                _setLastRead(s, a);
              }),
              _act(marked ? Icons.star_rounded : Icons.star_border_rounded, marked ? 'إزالة العلامة' : 'علامة', () {
                Navigator.pop(ctx);
                _toggleMark(s, a);
              }),
              _act(Icons.copy_rounded, 'نسخ', () {
                Navigator.pop(ctx);
                Clipboard.setData(ClipboardData(text: '${_ayahText(s, a)} ﴿${_ar(a)}﴾ [${kSurahs[s - 1].name}]'));
                _toast('تم النسخ');
              }),
              _act(Icons.ios_share_rounded, 'مشاركة', () {
                Navigator.pop(ctx);
                Share.share('${_ayahText(s, a)} ﴿${_ar(a)}﴾\n[سورة ${kSurahs[s - 1].name}]');
              }),
              _act(Icons.menu_book_outlined, 'وضع الآيات', () {
                Navigator.pop(ctx);
                widget.onAyahMode?.call(s, a);
              }),
            ],
          ),
        ]),
      ),
    ).whenComplete(() {
      if (mounted && !_playing) setState(() => _sel = null);
    });
  }

  Widget _act(IconData i, String t, VoidCallback f) => InkWell(
        onTap: f,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            color:  NoorColors.accentSoft.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color:  NoorColors.accentSoft.withValues(alpha: 0.15)),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(i, color:  NoorColors.accentSoft, size: 26),
            const SizedBox(height: 6),
            Text(t,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'Tajawal', fontSize: 11)),
          ]),
        ),
      );

  void _settings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
        return Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: context.noorCard,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color:  NoorColors.accentSoft.withValues(alpha: 0.2)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
             Text('إعدادات المصحف', style: TextStyle(fontFamily: 'NoorTitle', fontSize: 22, color: kGold, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            const Text('لون الورق', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(children: [
              for (final e in [(_Paper.cream, 'كريمي',  NoorColors.fg), (_Paper.white, 'أبيض', Colors.white), (_Paper.night, 'ليلي',  NoorColors.bg)])
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      setState(() => _paper = e.$1);
                      set(() {});
                      (await SharedPreferences.getInstance()).setInt('mushaf_paper', e.$1.index);
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: e.$3,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _paper == e.$1 ?  NoorColors.accentSoft : Colors.grey.withValues(alpha: 0.4), width: _paper == e.$1 ? 2.5 : 1),
                      ),
                      child: Center(child: Text(e.$2, style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, color: e.$1 == _Paper.night ? Colors.white : Colors.black87))),
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: 18),
            const Text('التكبير', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
            Slider(
              value: _zoom,
              min: _kZoomMin,
              max: _kZoomMax,
              activeColor:  NoorColors.accentSoft,
              onChanged: (v) {
                setState(() => _zoom = v);
                set(() {});
              },
              onChangeEnd: (v) async => (await SharedPreferences.getInstance()).setDouble('mushaf_zoom', v),
            ),
            Text(
              _zoom <= 1.001
                  ? 'التكبير ١٠٠٪ — الصفحة كما في المصحف المطبوع'
                  : 'التكبير ${_ar((_zoom * 100).round())}٪ — اسحب للتنقل',
              style:  TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: Colors.white60),
            ),
            const SizedBox(height: 6),
            const Text('القارئ', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SizedBox(
              height: 46,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final r in kQuranReciters.take(10))
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(r.$2, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12.5)),
                      selected: _reciter == r.$1,
                      onSelected: (_) async {
                        setState(() => _reciter = r.$1);
                        set(() {});
                        (await SharedPreferences.getInstance()).setString('mushaf_reciter', r.$1);
                      },
                    ),
                  ),
              ]),
            ),
          ]),
        );
      }),
    );
  }

  // ---------------- build
  @override

  Widget build(BuildContext context) {
    if (!AssetPacks.instance.quranReady) {
      return QuranGate(child: _reader(context));
    }
    if (_pages == null) {
      return  Center(child: CircularProgressIndicator(color: NoorColors.accentSoft));
    }
    return _reader(context);
  }

  Widget _reader(BuildContext context) {
    if (_pages == null) {
      return  Center(child: CircularProgressIndicator(color: NoorColors.accentSoft));
    }
    final bg = _paper == _Paper.night ? NoorColors.bgC : NoorColors.bgB;
    return Material(
      color: bg,
      child: Stack(children: [
        Directionality(
          textDirection: TextDirection.rtl,
          child: PageView.builder(
            controller: _pc,
            itemCount: 604,
            onPageChanged: (i) {
              QcfFonts.preload(i + 1);
              setState(() => _page = i + 1);
              _savePage(i + 1);
            },
            itemBuilder: (_, i) => AnimatedBuilder(
              animation: _pc,
              builder: (ctx, child) {
                // A golden capture has to be the settled page, not a page
                // caught mid-turn: the rotation paints the sheet edge-on.
                if (MushafReader.testMode) return child!;
                double v = 0;
                if (_pc.hasClients && _pc.position.haveDimensions) v = ((_pc.page ?? i.toDouble()) - i).clamp(-1.0, 1.0);
                if (v == 0) return child!;
                final m = Matrix4.identity()
                  ..setEntry(3, 2, 0.0014)
                  ..rotateY(v * 0.9);
                return Transform(
                  alignment: v > 0 ? Alignment.centerLeft : Alignment.centerRight,
                  transform: m,
                  child: Stack(children: [
                    child!,
                    Positioned.fill(child: IgnorePointer(child: ColoredBox(color: Colors.black.withValues(alpha: (v.abs() * 0.45).clamp(0.0, 0.45))))),
                  ]),
                );
              },
              child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _chrome = !_chrome),
              child: FutureBuilder<void>(
                future: QcfFonts.ensure(i + 1),
                // Paint the page only when its font is actually in. The old
                // test was "the future is done", which is also true when it
                // FAILED — so a missing page font painted every word with the
                // platform fallback, which draws the print's presentation forms
                // as disconnected letters. Better an honest line than a wrong
                // mushaf.
                builder: (ctx, snap) => !QcfFonts.isReady(i + 1)
                    ? _fontPending(snap.hasError)
                    : RepaintBoundary(child: _MushafPage(
                page: i + 1,
                lines: _pages![i],
                paper: _paperColor,
                ink: _ink,
                frame: _frame,
                dark: _paper == _Paper.night,
                fontAdj: 1.0,
                chrome: _chrome,
                selected: _sel,
                selColor: widget.demoSelColor,
                highlight: _hl,
                marks: _marks,
                lastRead: _lastRead,
                onAyah: _ayahSheet,
                zoom: _zoom,
                fill: widget.demoFill,
              )),
              ),
            ),
            ),
          ),
        ),
        // top bar
        AnimatedPositioned(
          duration: const Duration(milliseconds: 250),
          top: _chrome ? 0 : -110,
          left: 0,
          right: 0,
          child: _topBar(),
        ),
        AnimatedPositioned(
          duration: const Duration(milliseconds: 250),
          bottom: _chrome ? 0 : -190,
          left: 0,
          right: 0,
          child: _bottomBar(),
        ),
      ]),
    );
  }

  Widget _circle(IconData i, VoidCallback f, {bool gold = false}) => GestureDetector(
        onTap: f,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: gold ?  NoorColors.accentSoft : Colors.white.withValues(alpha: 0.1),
          ),
          child: Icon(i, size: 22, color: gold ? NoorColors.panel2 : Colors.white),
        ),
      );

  /// What the reader shows while a page font is missing: nothing at all while
  /// the pack is still arriving, and one plain line if it has actually failed,
  /// so the person knows to tap retry instead of reading a broken page.
  Widget _fontPending(bool failed) {
    if (!failed) return const SizedBox.expand();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.download_rounded, size: 40, color: NoorColors.accent),
          const SizedBox(height: 12),
          Text('خطوط المصحف لسه بتنزل',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: context.noorFg)),
          const SizedBox(height: 6),
          Text('لو الصفحة فضلت كده، اقفل المصحف وافتحه تاني.',
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'Tajawal', fontSize: 13, color: context.noorMutedFg)),
        ]),
      ),
    );
  }

  Widget _topBar() {
    final first = (_pages![_page - 1].first[1] as List).first;
    final sn = kSurahs[(first[1] as int) - 1].name;
    return Container(
      padding: EdgeInsets.fromLTRB(14, MediaQuery.of(context).padding.top + 8, 14, 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xF0000000), Color(0x00000000)]),
      ),
      child: Row(children: [
        _circle(Icons.arrow_forward_rounded, () {
          SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
          widget.onBack();
        }),
        Expanded(
          child: Column(children: [
            // Amiri, the same face as the banner. The ruqaa display face set
            // الإخلاص in a ligature that reads as الإفخارص at this size.
            Text('سورة $sn',
                style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: NoorColors.accentSoft)),
            // «٥» is a ring in this script and at 12 px it read as a zero, so
            // the page number was being misread as صفحة ٠. Bigger and brighter.
            Text('الجزء ${_ar(juzOfPage(_page))}  •  صفحة ${_ar(_page)}',
                style:  TextStyle(fontFamily: 'Tajawal', fontSize: 13.5, color: Colors.white)),
          ]),
        ),
        _circle(Icons.tune_rounded, _settings),
      ]),
    );
  }

  Widget _bottomBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(16, 14, 16, MediaQuery.of(context).padding.bottom + 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Color(0xF5000000), Color(0x00000000)]),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Directionality(
          textDirection: TextDirection.rtl,
          child: Row(children: [
            Text(_ar(1), style:  TextStyle(color: Colors.white54, fontSize: 11)),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  activeTrackColor:  NoorColors.accentSoft,
                  inactiveTrackColor: Colors.white24,
                  thumbColor:  NoorColors.accentSoft,
                  overlayShape: SliderComponentShape.noOverlay,
                ),
                child: Slider(
                  min: 1,
                  max: 604,
                  value: _page.toDouble(),
                  onChanged: (v) => _pc.jumpToPage(v.round() - 1),
                ),
              ),
            ),
            Text(_ar(604), style:  TextStyle(color: Colors.white54, fontSize: 11)),
          ]),
        ),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          _barBtn(Icons.bookmark_rounded, 'آخر قراءة', () {
            if (_lastRead != null) _pc.jumpToPage(MushafData.pageOf(_lastRead!.$1, _lastRead!.$2) - 1);
          }),
          // The zoom button. Each press magnifies the whole sheet and the
          // enlarged page is scrolled by dragging it down; the last press puts
          // the whole page back.
          _barBtn(_zoom > 1.001 ? Icons.zoom_out_map_rounded : Icons.zoom_in_rounded,
              _zoom > 1.001 ? 'تكبير ${_ar((_zoom * 100).round())}٪' : 'تكبير', _cycleZoom),
          _circleBig(),
          // وضع القراءة: the page alone, every control gone. A tap anywhere
          // brings the bars back.
          _barBtn(Icons.fullscreen_rounded, 'وضع القراءة', () => setState(() => _chrome = false)),
          _barBtn(Icons.format_list_bulleted_rounded, 'الفهرس', () {
            SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
            widget.onBack();
          }),
        ]),
      ]),
    );
  }

  Widget _circleBig() => GestureDetector(
        onTap: _togglePlay,
        child: Container(
          width: 62,
          height: 62,
          decoration:  BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: NoorColors.accentGradient)),
          child: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 34, color: NoorColors.onAccent),
        ),
      );

  Widget _barBtn(IconData i, String t, VoidCallback f) => GestureDetector(
        onTap: f,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 68,
          child: Column(children: [
            Icon(i, color: Colors.white, size: 24),
            const SizedBox(height: 3),
            Text(t, style:  TextStyle(fontFamily: 'Tajawal', color: Colors.white70, fontSize: 10.5)),
          ]),
        ),
      );
}

/// One printed page: ornate frame, 15 justified lines, surah banners.
class _MushafPage extends StatelessWidget {
  final int page;
  final List<dynamic> lines;
  final Color paper, ink, frame;
  final bool dark;
  final double fontAdj;
  /// Whole-sheet magnification, clipped to the area between the bars.
  final double zoom;
  /// The bars are drawn over the page. When they are up, the page has to sit
  /// between them instead of under them, or the first and last lines are lost.
  final bool chrome;
  final (int, int)? selected, highlight, lastRead;
  /// Colour of the selected ayah's wash. Null is the theme's own.
  final Color? selColor;
  final Set<String> marks;
  final void Function(int, int) onAyah;
  final String fill;
   _MushafPage({
    this.selColor,
    required this.fill,
    required this.page,
    required this.lines,
    required this.paper,
    required this.ink,
    required this.frame,
    required this.dark,
    required this.fontAdj,
    required this.zoom,
    required this.chrome,
    required this.selected,
    required this.highlight,
    required this.marks,
    required this.lastRead,
    required this.onAyah,
  });

  @override
  /// How the print's own frame is tinted for the paper it sits on.
  ///
  /// The asset is the scan: white paper inside a coloured border. On a light
  /// theme a multiply does the right thing - the white becomes the sheet's
  /// paper and the border keeps its colour. On a dark theme the same multiply
  /// crushes the whole frame to black, because everything is multiplied by a
  /// near-black colour, and pages 1-2 come out as a smudge.
  ///
  /// So on a dark theme the frame is re-mapped instead: the print's white
  /// paper becomes the theme's paper and the print's darkest ink becomes the
  /// theme's ink. That is a straight line through luminance, which is an
  /// ordinary colour matrix, and it keeps every ornament the print drew.
  ColorFilter get _frameTint {
    // Keyed on the paper the page is actually printed on, not on the paper
    // choice: كريمي is the theme's own sheet, so in the brown and green themes
    // that sheet is dark and a multiply turns the frame into a black slab.
    if (paper.computeLuminance() > 0.35) {
      return ColorFilter.mode(paper, BlendMode.multiply);
    }
    const kr = 0.2126, kg = 0.7152, kb = 0.0722;
    final pr = paper.r * 255, pg = paper.g * 255, pb = paper.b * 255;
    final ir = ink.r * 255, ig = ink.g * 255, ib = ink.b * 255;
    List<double> row(double p, double i) {
      final d = (i - p) / 255.0;
      return [d * kr, d * kg, d * kb, 0, p];
    }
    // The print's white paper is the brightest thing in the asset and has to
    // become the theme's paper; its ink is the darkest and has to become the
    // theme's ink. So the ink colour is the constant and the paper is the
    // other end of the line.
    return ColorFilter.matrix([
      ...row(ir, pr),
      ...row(ig, pg),
      ...row(ib, pb),
      0, 0, 0, 1, 0,
    ]);
  }

  Widget build(BuildContext context) {
    try {
      return _build(context);
    } catch (e, st) {
      debugPrint('MUSHAF_PAGE_FAIL page=$page $e');
      debugPrint('$st');
      return Container(color: paper);
    }
  }

  Widget _build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final nLines = (page <= 2) ? 8 : 15;
    // slots: list of items by line number
    final byLine = <int, List<dynamic>>{for (final l in lines) l[0] as int: l[1] as List};
    final slots = <Widget Function(double w, double h)>[];
    final isFirstPages = page <= 2;
    final total = isFirstPages ? 8 : 15;
    final firstLn = byLine.keys.reduce(math.min);
    // reconstruct leading/gap slots
    var ln = 1;
    final plan = <dynamic>[]; // either int line number, or 'h:<surah>' / 'b'
    while (ln <= total) {
      if (byLine.containsKey(ln)) {
        plan.add(ln);
        ln++;
      } else {
        var g = 0;
        var k = ln;
        while (k <= total && !byLine.containsKey(k)) {
          g++;
          k++;
        }
        final nextWords = byLine[k];
        int? surah;
        if (nextWords != null) {
          final fw = nextWords.first;
          if (fw[2] == 1 && fw[3] == 0) surah = fw[1] as int;
        }
        final pages = MushafData._pages!;
        final prevTrailing = page > 1 && (() {
          final pl = pages[page - 2];
          final mx = pl.map<int>((l) => l[0] as int).reduce(math.max);
          return mx < (page - 1 <= 2 ? 8 : 15);
        })();
        if (nextWords == null && page < 604) {
          // header of the next surah printed at the bottom of this page
          final nf = (pages[page][0][1] as List).first;
          plan.addAll([for (var x = 0; x < g - 1; x++) 'e']);
          plan.add('h:${nf[1]}');
        } else if (surah != null && g == 1 && prevTrailing && k == 2) {
          plan.add('b');
        } else if (surah != null && g >= 1) {
          plan.add('h:$surah');
          if (g >= 2 && surah != 9) plan.add('b');
          for (var x = (surah != 9 && g >= 2 ? 2 : 1); x < g; x++) {
            plan.add('e');
          }
        } else {
          for (var x = 0; x < g; x++) {
            plan.add('e');
          }
        }
        ln = k;
      }
    }
    // Pages 1-2: the print sets the surah's name in the frame's own cartouche
    // above the lobed panel, so the reader draws no banner of its own there.
    if (isFirstPages) plan.removeWhere((e) => e is String && e.startsWith('h:'));
    // The surahs this page carries, in the order the print lists them.
    final pageSuras = <int>[];
    for (final ln in lines) {
      final ws = ln[1];
      if (ws is List) {
        for (final w in ws) {
          if (w is List && w.length > 1 && w[1] is int) {
            final n = w[1] as int;
            if (n > 0 && n <= kSurahs.length && !pageSuras.contains(n)) pageSuras.add(n);
          }
        }
      }
    }
    final padTop = mq.padding.top + (chrome ? 66.0 : 0.0);
    final padBot = mq.padding.bottom + (chrome ? 150.0 : 0.0);
    // Every number here is measured on the print scan of this page, as a
    // fraction of the frame's width: the frame is 840 x 1189 px there, the
    // text block 673 px wide, the line pitch 74 px, the first line's centre
    // 91 px below the frame's top, the banner 711 x 68 px, and one font size
    // of 48.6 px sets every line of text.
    return Padding(
      // The sheet is clipped to the space between the bars, so at every zoom
      // step the page stays visible and panning reaches all of it.
      padding: EdgeInsets.fromLTRB(0, padTop, 0, padBot),
      child: _ZoomBox(
          zoom: zoom,
          // The sheet's own shape, so a magnified page is a page and not a
          // page floating in the middle of a doubled empty band.
          aspect: isFirstPages ? 4271 / 3151 : 4733 / 3110,
          child: LayoutBuilder(builder: (ctx, box) {
        final slots = math.max(plan.length, isFirstPages ? 8 : 15);
        // The frame, its two margins above and below, all as fractions of the
        // frame's width, so the page keeps the print's proportions at any
        // screen size.
        // The print's frame is 3110 x 4733 in the scan; pages 1-2 carry a
        // different, ornate frame with a lobed panel, 2936 x 4074.
        // Pages 1-2 carry their own frame: the scan's page is 3200 x 4349 and
        // its ornament runs to 3151 x 4271 of it. The old crop cut 100 px off
        // every side, which is why the border looked sliced on those pages.
        final frameAspect = isFirstPages ? 4271 / 3151 : 4733 / 3110;
        // The frame IS the page: the print has no paper margin outside its
        // border (measured on the scans: the border reaches the edge), so the
        // sheet carries no blank band of its own. What is left above and below
        // is the shape difference between the page and the screen, filled with
        // the page's own paper.
        final stack = frameAspect;
        final maxH = box.maxHeight.isFinite ? box.maxHeight : box.maxWidth / stack;
        // Three ways to fill the phone, so the shape difference can be judged:
        // a) the whole frame, width-fit, leftover bands in the page's paper;
        // b) the frame at screen height, sides cropped; c) four fifths of that.
        final fw = switch (fill) {
          'b' => maxH / stack,
          'c' => 0.86 * maxH / stack,
          _ => math.min(box.maxWidth, maxH / stack),
        };
        final fh = fw * frameAspect;
        // Pages 1-2: the text sits in the lobed panel, 0.198 to 0.802 across and
        // 0.279 to 0.720 down. The rest: fifteen lines inside the frame's inner
        // opening, which runs from 0.0835 to 1.4489 frame widths below the top,
        // with a margin above and below so the last line clears the cartouche.
        // Pages 1-2: the panel is a lobed octofoil, widest across its middle, so
        // the block takes the inscribed rectangle rather than the panel's bbox.
        // Measured on the scan of page 1: the Fatiha's widest line is 640 px
        // of a 1233-px frame width, not the 565 the reader was setting.
        final blockW = isFirstPages ? fw * 0.4833 : fw * 673 / 840;
        // Measured off the print on pages 1-2: adjacent lines sit 200 px apart in
        // the 4073-px crop, so the pitch is 0.0491 of the frame height whatever the
        // page holds, and the basmala starts at 0.3055.
        final lineH = isFirstPages ? fh * 0.0480 : fh * (74.9 * 15 / 1278) / slots;
        // The print sets the opening pages' type at 0.80 of its line pitch
        // (161 px of ink on a 200 px pitch), so the face is set at 0.83 of the
        // slot and the ayah lines fill the panel the way the print does.
        final pageSize = isFirstPages ? lineH * 0.83 : fw * 51.1 / 840;
        final gridTop = isFirstPages ? fh * 0.3362 : fw * 119.4 / 840 - lineH / 2;
        return ClipRect(
          child: Center(
          child: SizedBox(
            width: fw,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                width: fw,
                height: fh,
                child: Stack(children: [
                  Positioned.fill(
                      child: DecoratedBox(decoration: BoxDecoration(color: paper))),
                  // The frame is the printed page's own: lifted from the 1441
                  // scan, its text panel cut out. It is one layer around the
                  // text and cannot move it.
                  Positioned.fill(
                      child: IgnorePointer(
                          child: ColorFiltered(
                              colorFilter: _frameTint,
                              child: Image.asset(_frameAsset(page),
                                  fit: BoxFit.fill,
                                  filterQuality: FilterQuality.high)))),
                  // The juz, the surah and the page number are the print's own
                  // pixels for this page: three patches lifted from this page's
                  // scan and laid back at the print's coordinates. Nothing is
                  // typed or redrawn.
                  if (!isFirstPages)
                    for (var ci = 0; ci < _kCartoucheKeys.length; ci++)
                      if ((_MushafReaderState._rects?['$page']?.length ?? 0) > ci &&
                          (_MushafReaderState._rects!['$page']![ci][2] > 0))
                        Positioned(
                            left: _MushafReaderState._rects!['$page']![ci][0] * fw,
                            top: _MushafReaderState._rects!['$page']![ci][1] * fh,
                            width: _MushafReaderState._rects!['$page']![ci][2] * fw,
                            height: _MushafReaderState._rects!['$page']![ci][3] * fh,
                            child: IgnorePointer(
                                // The patches are print pixels on white paper
                                // too, so they take the same tint as the frame
                                // or they sit on a tinted sheet as white cards.
                                child: Image.asset(
                                    _patchAsset(page, _kCartoucheKeys[ci]),
                                    fit: BoxFit.fill,
                                    filterQuality: FilterQuality.high,
                                    // The patches are print pixels on white
                                    // paper too, so they take the sheet's own
                                    // colour the same way the frame does, or
                                    // they sit on a tinted sheet as white cards.
                                    color: paper,
                                    colorBlendMode: BlendMode.multiply,
                                    errorBuilder: (c2, e, s) =>
                                        const SizedBox()))),
                  Positioned(
                    top: gridTop,
                    left: (fw - blockW) / 2,
                    width: blockW,
                    height: lineH * slots,
                    child: Column(children: [
                      for (final item in plan)
                        SizedBox(
                          height: lineH,
                          child: item is int
                              ? _line(byLine[item]!, blockW, lineH, pageSize, item)
                              : item is String && item.startsWith('h:')
                                  ? OverflowBox(
                                      maxWidth: fw * 711 / 840,
                                      maxHeight: lineH * 1.5,
                                      child: Transform.translate(
                                        offset: Offset(0, fw * 0.0060),
                                        child: _banner(int.parse(item.substring(2)),
                                            fw * 711 / 840, fw * 90 / 840),
                                      ))
                                  : item == 'b'
                                      ? _basmala(fw * 409 / 840, lineH)
                                      : const SizedBox(),
                        ),
                    ]),
                  ),
                ]),
              ),
            ]),
          ),
        ),
        );
      })),
    );
  }

  TextStyle _style(double size) => TextStyle(
        fontFamily: 'QCF$page',
        fontSize: size,
        color: ink,
        // The QCF faces carry a tall em box around short glyphs: a tight line
        // height lets the writing fill its line the way the printed page does.
        height: 1.0,
      );

  /// The basmala the print sets above each surah: 409 px wide and 47 px tall
  /// in the reference scan, the four words spread across that width.
  Widget _basmala(double w, double h) {
    final ws = (MushafData._pages![0].firstWhere((l) => l[0] == 2)[1] as List)
        .take(4)
        .map((x) => x[0] as String)
        .toList();
    final fs = h * 0.50;
    // The print sets the basmala at its own word spacing and centres it, so the
    // gaps between its words stay the face's, never stretched to the panel.
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        textDirection: TextDirection.rtl,
        children: [
          for (final t in ws)
            Text(t, style: TextStyle(fontFamily: 'QCF1', fontSize: fs, color: ink, height: 1.0)),
        ],
      ),
    );
  }

  /// The sura face holds one glyph per surah name, plus the word «سُورَةُ» at
  /// U+E000. Its codepoints are the surah number in binary-coded decimal on top
  /// of that: 1 -> U+E001, 10 -> U+E010, 112 -> U+E112. Read out of the font
  /// itself: every one of the 114 names is present, checked glyph by glyph.
  static int suraGlyph(int surah) =>
      0xE000 + ((surah ~/ 10 % 10) << 4) + (surah % 10) + (surah >= 100 ? 0x100 : 0);

  Widget _banner(int surah, double w, double h) {
    final hasGlyph = surah >= 1 && surah <= kSurahs.length;
    final nameGlyph = hasGlyph ? String.fromCharCode(suraGlyph(surah)) : '';
    return Center(
      child: SizedBox(
        width: w,
        height: h,
        child: Stack(alignment: Alignment.center, fit: StackFit.expand, children: [
          // The printed banner is filled gold-brown, not black line art.
          Image.asset('assets/images/v2/sura_frame.webp',
              fit: BoxFit.fill,
              color: dark ? const Color(0xFFC9A961) : const Color(0xFF927542),
              colorBlendMode: BlendMode.srcIn),
          Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: h * 0.55),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  textDirection: TextDirection.rtl,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // «سُورَةُ» and the name are set at one size on one baseline:
                    // the print's smaller, lifted «سُورَةُ» read as a defect.
                    Text(String.fromCharCode(0xE000),
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                            fontFamily: 'QCFSura', fontSize: h * 0.86, color: ink, height: 1.0)),
                    SizedBox(width: h * 0.07),
                    Text(nameGlyph,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                            fontFamily: 'QCFSura', fontSize: h * 0.86, color: ink, height: 1.0)),
                  ],
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }


  double _measure(String t, double s) {
    final tp = TextPainter(text: TextSpan(text: t, style: _style(s)), textDirection: TextDirection.rtl)..layout();
    return tp.width;
  }

  /// One printed line. The page data gives the words; the page font's own
  /// advance widths give their places, because the face was cut to the printed
  /// page: the advances of a full line add up to the block's width with no
  /// letter-spacing at all. So every line is set at one size, and the only
  /// spacing added is the slack the print itself adds on the lines it
  /// stretches.
  /// The print's own ink width for a line, as a fraction of the text block,
  /// wherever its spacing differs from the face's advances by more than a
  /// hair. Page 604, line 14: the print sets that line 43 px wider than the
  /// advances give, all of it in the gaps between the words. Every other line
  /// on the page is within 1.5% of what the face produces on its own.
  /// The second number is the print's sideways offset of that line, also as a
  /// fraction of the block: line 14 sits 25 px left of the block's centre.
  static const _printLineWidth = <int, Map<int, (double, double)>>{
    604: {14: (0.790, -0.037)},
  };

  Widget _line(List<dynamic> words, double w, double h, double pageSize, int lineNo,
      {bool justify = true}) {
    final items = <_W>[];
    for (final x in words) {
      final w = _W(x[0] as String, x[1] as int, x[2] as int, x[3] == 1, '');
      items.add(w);
    }
    if (items.isEmpty) return const SizedBox();
    // Page 1's basmala is ayah 1 of the surah in the page data, so it arrives
    // here as a line; the print sets it smaller than the ayahs and centres it.
    final isBasmala = page == 1 && lineNo == 1;
    final last = items.last;
    final endsSurah = last.end && last.a >= kSurahs[last.s - 1].ayahs;
    var size = isBasmala ? h * 0.50 : pageSize;
    var natural = 0.0;
    for (final it in items) {
      natural += _measure(it.text, size);
    }
    // A row cannot shrink, so a line the face sets a hair wider than the block
    // is taken down by that hair instead of overflowing it.
    if (natural > w) size = size * w / natural * 0.998;
    final row = [for (final it in items) _wordCell(it, size)];
    // A line the print spaces differently from the face: hold it to the
    // measured width and let the gaps take the difference.
    final target = _printLineWidth[page]?[lineNo];
    if (target != null) {
      final tw = w * target.$1;
      if (natural <= tw && tw - natural > w * 0.02) {
        return Transform.translate(
          offset: Offset(w * target.$2, 0),
          child: Center(
            child: SizedBox(
              width: tw,
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: row),
            ),
          ),
        );
      }
    }
    // The print centres the line a surah ends on, and any line too short to
    // reach the block: those keep their own width, and nothing is stretched.
    // On the opening pages the print centres every line that does not reach
    // the panel, so a line is only justified when it nearly fills it.
    final short = isBasmala || endsSurah || natural < w * (page <= 2 ? 0.90 : 0.75);
    if (short) {
      return Center(child: Row(mainAxisSize: MainAxisSize.min, children: row));
    }
    // Every other line is justified to the block. On a full line the face's
    // advances already fill it, so this adds nothing; on a line the print
    // stretches it hands out exactly that slack.
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: row);
  }

  Widget _wordCell(_W it, double size) {
    final key = (it.s, it.a);
    final isSel = selected == key;
    final isHl = highlight == key && !isSel;
    final isLast = lastRead == key;
    final mark = marks.contains('${it.s}:${it.a}');
    // The ayah marker is the page font's own glyph: the medallion and the
    // numeral are one glyph in the QCF face, drawn at the font's own advance
    // exactly where the print sets it, which is why nothing here draws a
    // rosette or sets a number by hand.
    // The page font draws the ayah marker itself: the last word of every ayah
    // is the print's medallion with the ayah's number inside it, at the font's
    // own advance. Nothing is drawn beside it, behind it or over it.
    Widget cell = Text(it.text, style: _style(size), maxLines: 1, softWrap: false);
    if (it.end && (mark || isLast)) {
      cell = DecoratedBox(
        decoration: BoxDecoration(
            shape: BoxShape.circle, color: NoorColors.accentSoft.withValues(alpha: 0.35)),
        child: cell,
      );
    }
    return GestureDetector(
      onTap: () => onAyah(it.s, it.a),
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: BoxDecoration(
          color: isSel
              ? (selColor ?? kSelTeal).withValues(alpha: dark ? 0.26 : 0.34)
              : (isHl ? const Color(0xFF4ADE80).withValues(alpha: 0.2) : null),
          borderRadius: BorderRadius.circular(5),
        ),
        child: cell,
      ),
    );
  }
}

class _W {
  final String text;
  final int s, a;
  final bool end;
  final String num;
  /// True for the ayah marker glyph, which is set in the flow after the last
  /// word of its ayah the way the print sets it.
  bool marker = false;
  _W(this.text, this.s, this.a, this.end, this.num);
  /// The marker of [s]:[a] is the page font's next glyph after the last glyph
  /// of that ayah: the QCF faces carry the medallion with its numeral as a
  /// single glyph, one code point on from the ayah's last word. Verified
  /// against the print on pages 3, 118 and 604, where every marker sits at
  /// last-word + 1.
  _W.marker(this.s, this.a)
      : text = '',
        end = false,
        num = '' {
    marker = true;
  }
}

/// The print's ayah medallion: a cream disc inside an ink ring, the ayah's
/// number in ink at its centre, and a small crown ornament above and below.
/// The numeral is set in the page font's own digits, so it matches the page.
class _PrintMedallion extends CustomPainter {
  final int number;
  final double size;
  final Color ink, cream, crown;
  final String fontFamily;
  _PrintMedallion({
    required this.number,
    required this.size,
    required this.ink,
    required this.cream,
    required this.crown,
    required this.fontFamily,
  });

  @override
  void paint(Canvas canvas, Size s) {
    final c = Offset(s.width / 2, s.height / 2);
    final r = s.width * 0.40;
    canvas.drawCircle(c, r, Paint()..color = cream);
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.7, r * 0.085)
          ..color = ink);
    canvas.drawCircle(
        c,
        r * 0.80,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.5, r * 0.035)
          ..color = ink.withValues(alpha: 0.55));

    // the crown: three small lobes sitting on the ring, above and below
    for (final dir in [-1.0, 1.0]) {
      final base = c.dy + dir * r * 1.02;
      for (final dx in [-0.20, 0.0, 0.20]) {
        final cc = Offset(c.dx + dx * r, base + dir * (dx == 0 ? -r * 0.16 : -r * 0.08));
        canvas.drawCircle(cc, r * (dx == 0 ? 0.115 : 0.085), Paint()..color = crown);
        canvas.drawCircle(
            cc,
            r * (dx == 0 ? 0.115 : 0.085),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = math.max(0.5, r * 0.03)
              ..color = ink);
      }
    }

    // the numeral, in the page font's own digits
    final num = '$number'
        .split('')
        .map((d) => String.fromCharCode(0x0660 + int.parse(d)))
        .join();
    final tp = TextPainter(
      text: TextSpan(
          text: num,
          style: TextStyle(
              fontFamily: fontFamily, fontSize: r * 1.05, height: 1.0, color: ink)),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_PrintMedallion o) =>
      o.number != number || o.size != size || o.ink != ink || o.cream != cream;
}

/// The print's three cartouches, lettered by the app so the frame asset can
/// stay the same on every page. The boxes are placed where the scan has them:
/// the juz on the right, the surah on the left, the page number underneath.
/// Where each cartouche's lettering sits on the print, as fractions of the
/// frame. The patches are cut to these rectangles from every page's own scan.
/// The three cartouches, in the order rects.json lists them.
const _kCartoucheKeys = <String>['s', 'j', 'p'];

String _frameAsset(int page) =>
    page <= 2 ? 'assets/mushaf/frames/body_00$page.webp' : 'assets/mushaf/frames/body.webp';

String _patchAsset(int page, String key) =>
    'assets/mushaf/frames/p/${page.toString().padLeft(3, '0')}_$key.webp';

/// The printed page's border: a chain of brown diamonds with pale cores on a
/// pale green ground, green interlace crossing between them, held between a
/// thick outer brown rail and a thin inner one. Walked along the rectangle's
/// own outline so the corners mitre.
///
/// There is no second ornamental band on the printed page: inside the chain
/// comes a cream margin and then the text block. The scrollwork on the page
/// lives only inside the surah banners.
class _FramePainter extends CustomPainter {
  final Color c;
  final Color paper;
  final bool dark;
  _FramePainter(this.c, this.paper, {this.dark = false});

  @override
  void paint(Canvas canvas, Size s) {
    // Printed weights as fractions of the page width: the whole border 4.2%.
    final chain = s.width * 0.030;
    final outerRail = math.max(1.6, s.width * 0.0075);
    final innerRail = math.max(1.1, s.width * 0.0045);

    // Sampled out of the print scan itself, not chosen by eye.
    final brown = dark ? const Color(0xFFC9A961) : const Color(0xFF927542);
    final deep = dark ? const Color(0xFFDCC48E) : const Color(0xFF6B4A24);
    final ground = dark ? const Color(0xFF1D2A1E) : const Color(0xFFF7F6DE);
    final green = dark ? const Color(0xFF47A459) : const Color(0xFF47A459);
    final pale = dark ? const Color(0xFF8FCB98) : const Color(0xFFA4DAA9);

    final page = Rect.fromLTWH(outerRail / 2, outerRail / 2, s.width - outerRail, s.height - outerRail);
    final chainRect = page.deflate(outerRail / 2 + chain / 2);

    // pale green ground
    canvas.drawPath(
        Path()..addRect(chainRect),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = chain
          ..color = ground);

    // Green interlace: an X in every cell, drawn as a green ribbon with a pale
    // highlight down its middle, so the diamonds sit on a continuous weave
    // instead of on flat ground.
    _walk(canvas, chainRect, chain * 1.25, (tan, pitch) {
      canvas.save();
      canvas.translate(tan.position.dx, tan.position.dy);
      canvas.rotate(tan.angle);
      final w = pitch / 2, h = chain / 2;
      final weave = Path()
        ..moveTo(-w, -h)..lineTo(w, h)
        ..moveTo(w, -h)..lineTo(-w, h);
      canvas.drawPath(weave, Paint()..style = PaintingStyle.stroke..strokeWidth = chain * 0.17..color = green);
      canvas.drawPath(weave, Paint()..style = PaintingStyle.stroke..strokeWidth = chain * 0.07..color = pale);
      canvas.restore();
    });

    // the diamonds, close enough to read as one chain
    _walk(canvas, chainRect, chain * 1.25, (tan, pitch) {
      canvas.save();
      canvas.translate(tan.position.dx, tan.position.dy);
      canvas.rotate(tan.angle);
      Path dia(double w, double h) => Path()
        ..moveTo(-w, 0)..lineTo(0, -h)..lineTo(w, 0)..lineTo(0, h)..close();
      canvas.drawPath(dia(pitch * 0.40, chain * 0.30), Paint()..color = brown);
      canvas.drawPath(dia(pitch * 0.20, chain * 0.15), Paint()..color = ground);
      canvas.drawCircle(Offset.zero, math.max(0.7, chain * 0.065), Paint()..color = deep);
      canvas.restore();
    });

    // the rails: thick outside, thin inside
    canvas.drawRect(page.deflate(outerRail / 2),
        Paint()..style = PaintingStyle.stroke..strokeWidth = outerRail..color = brown);
    canvas.drawRect(chainRect.deflate(chain / 2 + innerRail / 2),
        Paint()..style = PaintingStyle.stroke..strokeWidth = innerRail..color = brown);
  }

  /// Walk the outline of [r], calling [motif] at even intervals with the
  /// tangent frame of the edge each one lands on.
  void _walk(Canvas canvas, Rect r, double pitch, void Function(dynamic, double) motif) {
    final path = Path()..addRect(r);
    for (final m in path.computeMetrics()) {
      final n = math.max(1, (m.length / pitch).floor());
      final step = m.length / n;
      for (var i = 0; i < n; i++) {
        final tan = m.getTangentForOffset(step * (i + 0.5));
        if (tan != null) motif(tan, step);
      }
    }
  }

  @override
  bool shouldRepaint(_FramePainter o) => o.c != c || o.paper != paper || o.dark != dark;
}

class _ZoomBox extends StatefulWidget {
  const _ZoomBox({required this.zoom, required this.aspect, required this.child});
  final double zoom;
  /// Height of one page divided by its width, in the print's own proportions.
  final double aspect;
  final Widget child;
  @override
  State<_ZoomBox> createState() => _ZoomBoxState();
}

class _ZoomBoxState extends State<_ZoomBox> {
  final _v = ScrollController();
  final _h = ScrollController();
  Size _size = Size.zero;

  @override
  void dispose() {
    _v.dispose();
    _h.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(_ZoomBox old) {
    super.didUpdateWidget(old);
    if (old.zoom != widget.zoom) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _recentre());
    }
  }

  /// Where the reader is looking after a step of the zoom: the top of the
  /// sheet and the start of its lines. In this script that start is the right
  /// edge, which is scroll offset zero, so a magnified page opens the way the
  /// eye expects to read it and is dragged left for the end of a line and
  /// down for the rest of the page.
  void _recentre() {
    if (!mounted) return;
    if (_h.hasClients && _h.position.pixels != 0) _h.jumpTo(0);
    if (_v.hasClients && _v.position.pixels > _v.position.maxScrollExtent) {
      _v.jumpTo(_v.position.maxScrollExtent);
    }
  }

  @override
  Widget build(BuildContext context) {
    final z = widget.zoom.clamp(1.0, _kZoomMax);
    if (z <= 1.001) return widget.child;
    // The enlarged sheet is a two-way canvas the reader drags: down for the
    // rest of the page, across for its margins. Two scroll views rather than a
    // gesture arena, so a drag always moves the page and never turns it.
    return LayoutBuilder(builder: (ctx, c) {
      final w = c.maxWidth.isFinite ? c.maxWidth : 0.0;
      // The canvas is the sheet, not the space between the bars: a magnified
      // page has no empty band above it, and scrolling starts at its first
      // line. (At 100% the page keeps option A's bands.)
      final h = w * widget.aspect;
      if (Size(w, h) != _size) {
        _size = Size(w, h);
        WidgetsBinding.instance.addPostFrameCallback((_) => _recentre());
      }
      return SingleChildScrollView(
        key: const ValueKey('mushaf_zoom_v'),
        controller: _v,
        physics: const ClampingScrollPhysics(),
        child: SingleChildScrollView(
          key: const ValueKey('mushaf_zoom_h'),
          controller: _h,
          scrollDirection: Axis.horizontal,
          physics: const ClampingScrollPhysics(),
          child: SizedBox(
            width: w * z,
            height: h * z,
            child: Transform.scale(
              scale: z,
              alignment: Alignment.topLeft,
              child: SizedBox(width: w, height: h, child: widget.child),
            ),
          ),
        ),
      );
    });
  }
}
