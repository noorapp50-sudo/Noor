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
import 'quran.dart' show kQuranReciters, ayahAudioUrl;

/// Lazily loads the King Fahd Complex per-page glyph fonts (QCF v1).
/// Zoom limits for "حجم الخط": the printed sheet scaled up, never shrunk.
const double _kZoomMin = 1.0;
const double _kZoomMax = 2.6;

class QcfFonts {
  static final Map<String, Future<void>> _f = {};
  static Future<void> _load(String fam, String asset) => _f.putIfAbsent(fam, () async {
        final l = FontLoader(fam);
        // The page fonts live in the downloaded pack, not in the APK.
        final packed = AssetPacks.instance.fileFor(asset.replaceFirst('assets/', ''));
        if (packed != null) {
          l.addFont(Future.value(ByteData.sublistView(packed.readAsBytesSync())));
        } else {
          l.addFont(rootBundle.load(asset));
        }
        await l.load();
      });
  static final Map<int, Future<void>> _pf = {};
  static final Set<int> ready = {};
  static bool isReady(int page) => ready.contains(page);
  static Future<void> ensure(int page) => _pf.putIfAbsent(page, () async {
        await Future.wait([
          // The pack unpacks the fonts at qcf/<name>.ttf, not under assets/.
          _load('QCF$page', 'qcf/p$page.ttf'),
          _load('QCF1', 'qcf/p1.ttf'),
          _load('QCFSura', 'qcf/sura_names.ttf'),
        ]);
        ready.add(page);
      });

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
  final int? highlightSurah, highlightAyah;
  final VoidCallback onBack;
  final void Function(int surah, int ayah)? onAyahMode;
  /// Screenshot hook: open with the reader's top and bottom bars already
  /// hidden, the way the page looks after the auto-hide or a tap.
  final bool demoBarsHidden;

  /// Screenshot harnesses run without a platform audio plugin, and a player
  /// built there floods the test with channel errors and stalls the frame
  /// capture. The reader then simply has no player.
  static bool testMode = false;
  const MushafReader({
    super.key,
    required this.initialPage,
    required this.onBack,
    this.highlightSurah,
    this.highlightAyah,
    this.onAyahMode,
    this.demoBarsHidden = false,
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
  (int, int)? _sel; // selected ayah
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
    super.initState();
    if (widget.demoBarsHidden) _chrome = false;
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
      _zoom = (p.getDouble('mushaf_zoom') ?? 1.0).clamp(_kZoomMin, _kZoomMax);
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
  Color get _paperColor => switch (_paper) {
        _Paper.cream =>  NoorColors.fg,
        _Paper.white => const Color(0xFFFFFFFF),
        _Paper.night =>  NoorColors.bg,
      };
  Color get _ink => _paper == _Paper.night ?  NoorColors.fg :  NoorColors.bgA;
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
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.25,
            children: [
              _act(Icons.play_arrow_rounded, 'استمع من هنا', () {
                Navigator.pop(ctx);
                _playFrom((s, a));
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
            Text(t, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12.5)),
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
            const Text('حجم الخط', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
            Slider(
              value: _zoom,
              min: _kZoomMin,
              max: _kZoomMax,
              divisions: ((_kZoomMax - _kZoomMin) / 0.1).round(),
              activeColor:  NoorColors.accentSoft,
              onChanged: (v) {
                setState(() => _zoom = v);
                set(() {});
              },
              onChangeEnd: (v) async => (await SharedPreferences.getInstance()).setDouble('mushaf_zoom', v),
            ),
            Text(
              _zoom <= 1.001
                  ? 'الصفحة كما في المصحف المطبوع'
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
                builder: (ctx, snap) => (!QcfFonts.isReady(i + 1) && snap.connectionState != ConnectionState.done)
                    ?  SizedBox.expand()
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
                highlight: _hl,
                marks: _marks,
                lastRead: _lastRead,
                onAyah: _ayahSheet,
                zoom: _zoom,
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
            Text('الجزء ${_ar(juzOfPage(_page))}  •  صفحة ${_ar(_page)}',
                style:  TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: Colors.white70)),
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
          _circleBig(),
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
          width: 74,
          child: Column(children: [
            Icon(i, color: Colors.white, size: 24),
            const SizedBox(height: 3),
            Text(t, style:  TextStyle(fontFamily: 'Tajawal', color: Colors.white70, fontSize: 11.5)),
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
  final Set<String> marks;
  final void Function(int, int) onAyah;
   _MushafPage({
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
    final padTop = mq.padding.top + (chrome ? 66.0 : 8.0);
    final padBot = mq.padding.bottom + (chrome ? 150.0 : 10.0);
    // Every number here is measured on the print scan of this page, as a
    // fraction of the frame's width: the frame is 840 x 1189 px there, the
    // text block 673 px wide, the line pitch 74 px, the first line's centre
    // 91 px below the frame's top, the banner 711 x 68 px, and one font size
    // of 48.6 px sets every line of text.
    return Padding(
      // The sheet is clipped to the space between the bars, so at every zoom
      // step the page stays visible and panning reaches all of it.
      padding: EdgeInsets.fromLTRB(8, padTop, 8, padBot),
      child: _ZoomBox(zoom: zoom, child: LayoutBuilder(builder: (ctx, box) {
        final slots = math.max(plan.length, isFirstPages ? 8 : 15);
        // The frame, its two margins above and below, all as fractions of the
        // frame's width, so the page keeps the print's proportions at any
        // screen size.
        const stack = 0.075 + 1189 / 840 + 0.070;
        final maxH = box.maxHeight.isFinite ? box.maxHeight : box.maxWidth / stack;
        final fw = math.min(box.maxWidth, maxH / stack);
        final fh = fw * 1189 / 840;
        final blockW = fw * 673 / 840;
        final lineH = fh * (74 * 15 / 1189) / slots;
        final pageSize = fw * 48.6 / 840 * (page <= 2 ? 3.05 : 1.0);
        final gridTop = fw * 91 / 840 - lineH / 2;
        return Center(
          child: SizedBox(
            width: fw,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              // The printed page names, in its top margin above the border, the
              // surahs it carries, with the juz mark at the end of the row.
              SizedBox(
                height: fw * 0.075,
                child: Row(children: [
                  SizedBox(
                    width: fw * 0.26,
                    child: Center(
                      child: Text('الجزء ${kJuzNames[(juzOfPage(page) - 1).clamp(0, 29)]}',
                          style: TextStyle(
                              fontFamily: 'Tajawal', fontSize: fw * 0.030, color: ink.withValues(alpha: 0.7))),
                    ),
                  ),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        pageSuras.map((n) => String.fromCharCode(suraGlyph(n))).join('  '),
                        textDirection: TextDirection.rtl,
                        style: TextStyle(fontFamily: 'QCFSura', fontSize: fw * 0.046, color: ink, height: 1.0),
                      ),
                    ),
                  ),
                  SizedBox(width: fw * 0.26),
                ]),
              ),
              SizedBox(
                width: fw,
                height: fh,
                child: Stack(children: [
                  Positioned.fill(
                      child: DecoratedBox(decoration: BoxDecoration(color: paper))),
                  Positioned.fill(
                      child: CustomPaint(painter: _FramePainter(frame, paper, dark: dark))),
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
                              ? _line(byLine[item]!, blockW, lineH, pageSize)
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
              // The printed page sets its number on the bare paper below the
              // border, in the margin.
              SizedBox(
                height: fw * 0.070,
                child: Center(
                  child: Text(_ar(page),
                      style: TextStyle(
                          fontFamily: 'Amiri', fontSize: fw * 0.036, color: ink.withValues(alpha: 0.8))),
                ),
              ),
            ]),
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
    final fs = h * 0.635;
    return SizedBox(
      width: w,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                    // «سُورَةُ», small and lifted, the way the print sets it.
                    Transform.translate(
                      offset: Offset(0, -h * 0.09),
                      child: Text(String.fromCharCode(0xE000),
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                              fontFamily: 'QCFSura', fontSize: h * 0.44, color: ink, height: 1.0)),
                    ),
                    SizedBox(width: h * 0.06),
                    Text(nameGlyph,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                            fontFamily: 'QCFSura', fontSize: h * 0.78, color: ink, height: 1.0)),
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
  Widget _line(List<dynamic> words, double w, double h, double pageSize) {
    final items = <_W>[
      for (final x in words) _W(x[0] as String, x[1] as int, x[2] as int, x[3] == 1, ''),
    ];
    if (items.isEmpty) return const SizedBox();
    final last = items.last;
    final endsSurah = last.end && last.a >= kSurahs[last.s - 1].ayahs;
    var size = pageSize;
    var natural = 0.0;
    for (final it in items) {
      natural += _measure(it.text, size);
    }
    // A row cannot shrink, so a line the face sets a hair wider than the block
    // is taken down by that hair instead of overflowing it.
    if (natural > w) size = size * w / natural * 0.998;
    final row = [for (final it in items) _wordCell(it, size)];
    // The print centres the line a surah ends on, and any line too short to
    // reach the block: those keep their own width, and nothing is stretched.
    final short = endsSurah || natural < w * 0.75;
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
    Widget cell = Text(it.text, style: _style(size), maxLines: 1, softWrap: false);
    if (it.end) {
      // The rosette and its numeral are the print's own glyph: the page font
      // draws both at the left end of the last word of every ayah. The face is
      // one ink, so the print's two inks are laid over that same ink by
      // region. Nothing is drawn beside it, behind it or over it.
      cell = Stack(clipBehavior: Clip.none, children: [
        cell,
        Positioned.fill(
          child: IgnorePointer(
            child: _AyahMark(
              number: it.a,
              size: size,
              gold: dark ? const Color(0xFFC9A961) : const Color(0xFF927542),
              green: dark ? const Color(0xFF8FCB98) : const Color(0xFF47A459),
              ink: ink,
              paper: paper,
              fontFamily: 'QCF\$page',
            ),
          ),
        ),
      ]);
    }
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
              ? NoorColors.accentSoft.withValues(alpha: dark ? 0.22 : 0.38)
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
  _W(this.text, this.s, this.a, this.end, this.num);
}

/// The print's ayah rosette, in the print's two inks, drawn once from the
/// print's own measurements. The page font's marker is not this shape - it
/// draws a plain circle with a small crown - so the print's rosette is traced
/// here as a vector at the glyph's own advance: gold wings above and below, a
/// green ring, the numeral inside. The font's circle is covered by the paper
/// first, so only one rosette is ever visible.
class _AyahMark extends StatelessWidget {
  final int number;
  final double size;
  final Color gold, green, ink, paper;
  final String fontFamily;
  const _AyahMark({
    required this.number,
    required this.size,
    required this.gold,
    required this.green,
    required this.ink,
    required this.paper,
    required this.fontFamily,
  });

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _RosettePainter(
          number: number,
          size: size,
          gold: gold,
          green: green,
          ink: ink,
          paper: paper,
          fontFamily: fontFamily,
        ),
      );
}

class _RosettePainter extends CustomPainter {
  final int number;
  final double size;
  final Color gold, green, ink, paper;
  final String fontFamily;
  _RosettePainter({
    required this.number,
    required this.size,
    required this.gold,
    required this.green,
    required this.ink,
    required this.paper,
    required this.fontFamily,
  });

  @override
  void paint(Canvas canvas, Size s) {
    // Every number below is a fraction of the font size, read off the print:
    // the ring's outer radius 0.481 and inner 0.370, the wings 0.885 wide and
    // 0.370 tall centred 0.379 above and below, the whole rosette centred
    // 0.51 em from the word's left edge.
    final c = Offset(size * 0.51, s.height * 0.5);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    double e(double v) => v * size;

    // The font's own marker sits under this and must not show.
    canvas.drawRect(
        Rect.fromLTRB(-e(0.53), -e(0.70), e(0.53), e(0.70)),
        Paint()..color = paper);

    // the green ring
    final ring = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: e(0.481))),
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: e(0.392))),
    );
    canvas.drawPath(ring, Paint()..color = green);

    // the two gold wings, mirrored about the ring's centre
    Path wing(double dir) => Path()
      ..moveTo(0, dir * -e(0.210))
      ..cubicTo(e(0.12), dir * -e(0.190), e(0.22), dir * -e(0.130), e(0.443), dir * -e(0.075))
      ..cubicTo(e(0.30), dir * -e(0.055), e(0.18), dir * -e(0.030), 0, dir * -e(0.030))
      ..cubicTo(-e(0.18), dir * -e(0.030), -e(0.30), dir * -e(0.055), -e(0.443), dir * -e(0.075))
      ..cubicTo(-e(0.22), dir * -e(0.130), -e(0.12), dir * -e(0.190), 0, dir * -e(0.210))
      ..close();
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.6, e(0.026))
      ..strokeJoin = StrokeJoin.round
      ..color = ink;
    for (final dir in [1.0, -1.0]) {
      canvas.save();
      canvas.translate(0, dir * -e(0.360));
      canvas.scale(1, dir);
      final w = wing(1.0);
      canvas.drawPath(w, Paint()..color = gold);
      canvas.drawPath(w, edge);
      // the small dark bead and its two strokes
      canvas.drawCircle(Offset(0, -e(0.095)), e(0.028), Paint()..color = ink);
      canvas.drawLine(Offset(-e(0.19), -e(0.095)), Offset(-e(0.07), -e(0.095)),
          Paint()..strokeWidth = math.max(0.6, e(0.018))..color = ink);
      canvas.drawLine(Offset(e(0.07), -e(0.095)), Offset(e(0.19), -e(0.095)),
          Paint()..strokeWidth = math.max(0.6, e(0.018))..color = ink);
      canvas.restore();
    }

    // the numeral, in the page font's own digits
    final num = number.toString().split('').map((d) => String.fromCharCode(0x0660 + int.parse(d))).join();
    final tp = TextPainter(
      text: TextSpan(
          text: num,
          style: TextStyle(fontFamily: 'Amiri', fontSize: e(0.56), color: ink, height: 1.0)),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RosettePainter o) =>
      o.size != size || o.number != number || o.gold != gold || o.green != green || o.ink != ink;
}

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
  const _ZoomBox({required this.zoom, required this.child});
  final double zoom;
  final Widget child;
  @override
  State<_ZoomBox> createState() => _ZoomBoxState();
}

class _ZoomBoxState extends State<_ZoomBox> {
  final _tc = TransformationController();
  Size _size = Size.zero;

  @override
  void dispose() {
    _tc.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(_ZoomBox old) {
    super.didUpdateWidget(old);
    if (old.zoom != widget.zoom) _apply();
  }

  /// Scale about the middle of the sheet, so a step of the slider grows the
  /// page outwards from its centre instead of off one corner.
  void _apply() {
    final s = _size;
    if (s.isEmpty) return;
    final z = widget.zoom;
    final tx = s.width * (1 - z) / 2;
    final ty = s.height * (1 - z) / 2;
    _tc.value = Matrix4.identity()
      ..translateByDouble(tx, ty, 0, 1)
      ..scaleByDouble(z, z, 1, 1);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, c) {
      final s = Size(c.maxWidth, c.maxHeight);
      if (s != _size) {
        _size = s;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(_apply);
        });
      }
      return InteractiveViewer(
        transformationController: _tc,
        minScale: 1,
        maxScale: _kZoomMax,
        panEnabled: widget.zoom > 1.001,
        scaleEnabled: widget.zoom > 1.001,
        clipBehavior: Clip.hardEdge,
        child: widget.child,
      );
    });
  }
}
