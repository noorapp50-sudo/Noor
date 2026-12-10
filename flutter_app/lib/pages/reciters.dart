import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../now_playing.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../audio_service.dart';
import '../downloads.dart';
import '../theme.dart';
import '../ui_kit.dart';
import '../quran_meta.dart';

/// القراء والاستماع — port of Reciters.tsx (mp3quran API, favorites, player).

class _Moshaf {
  final int id;
  final String name, server;
  const _Moshaf(this.id, this.name, this.server);
}

class _Reciter {
  final int id;
  final String name;
  final String? country;
  final List<_Moshaf> moshaf;
  const _Reciter(this.id, this.name, this.country, this.moshaf);
}

class _FavReciter {
  final String key, reciterId, name, server, moshafName;
  final String? country;
  const _FavReciter(this.key, this.reciterId, this.name, this.server,
      this.moshafName, this.country);
  Map<String, dynamic> toJson() => {
        'key': key,
        'reciterId': reciterId,
        'name': name,
        'server': server,
        'moshafName': moshafName,
        'country': country,
      };
  factory _FavReciter.fromJson(Map<String, dynamic> j) => _FavReciter(
      j['key'] as String,
      j['reciterId'] as String,
      j['name'] as String,
      j['server'] as String,
      j['moshafName'] as String,
      j['country'] as String?);
}

class _FavSurah {
  final int surahNum;
  final String surahName, reciterId, reciterName, serverUrl;
  const _FavSurah(this.surahNum, this.surahName, this.reciterId,
      this.reciterName, this.serverUrl);
  Map<String, dynamic> toJson() => {
        'surahNum': surahNum,
        'surahName': surahName,
        'reciterId': reciterId,
        'reciterName': reciterName,
        'serverUrl': serverUrl,
      };
  factory _FavSurah.fromJson(Map<String, dynamic> j) => _FavSurah(
      j['surahNum'] as int,
      j['surahName'] as String,
      j['reciterId'] as String,
      j['reciterName'] as String,
      j['serverUrl'] as String);
}

/// Fixed list for the golden harness, where there is no network.
const _demoReciters = <_Reciter>[
  _Reciter(7, 'مشاري راشد العفاسي', 'الكويت', [
    _Moshaf(7, 'حفص عن عاصم - مرتل', 'https://server8.mp3quran.net/afs/'),
  ]),
  _Reciter(3, 'عبدالرحمن السديس', 'السعودية', [
    _Moshaf(3, 'حفص عن عاصم - مرتل', 'https://server11.mp3quran.net/sds/'),
  ]),
  _Reciter(10, 'محمود خليل الحصري', 'مصر', [
    _Moshaf(10, 'حفص عن عاصم - مرتل', 'https://server13.mp3quran.net/husr/'),
  ]),
  _Reciter(12, 'ياسر الدوسري', 'السعودية', [
    _Moshaf(12, 'حفص عن عاصم - مرتل', 'https://server11.mp3quran.net/yasser/'),
  ]),
];

List<_Reciter>? _recitersCache;

Future<List<_Reciter>> _loadReciters() async {
  if (_recitersCache != null) return _recitersCache!;
  final res = await http
      .get(Uri.parse('https://mp3quran.net/api/v3/reciters?language=ar'));
  if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
  final data = jsonDecode(res.body) as Map<String, dynamic>;
  final list = (data['reciters'] as List).map((r) {
    final moshafs = (r['moshaf'] as List? ?? [])
        .map((m) => _Moshaf((m['id'] as num).toInt(), m['name'] as String,
            m['server'] as String? ?? ''))
        .where((m) => m.server.isNotEmpty)
        .toList();
    return _Reciter((r['id'] as num).toInt(), r['name'] as String,
        r['country'] as String?, moshafs);
  }).toList();
  _recitersCache = list;
  return list;
}

String _favKey(int reciterId, int moshafIdx) => '$reciterId-$moshafIdx';

String _fmtSize(int bytes) {
  if (bytes <= 0) return '';
  final mb = bytes / (1024 * 1024);
  if (mb >= 1) {
    return '${arNum(mb.toStringAsFixed(1)).replaceAll('.', '\u066B')} م.ب';
  }
  return '${arNum((bytes / 1024).round())} ك.ب';
}

String _fmtTime(double s) {
  if (s.isNaN || !s.isFinite || s <= 0) return '0:00';
  return '${(s / 60).floor()}:${(s % 60).floor().toString().padLeft(2, '0')}';
}

/// Spinning Islamic geometric disc (port of IslamicDisc, 200x200 viewbox).
class _IslamicDiscPainter extends CustomPainter {
  final String? surahName;
  _IslamicDiscPainter(this.surahName);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 200;
    canvas.save();
    canvas.scale(s);
    final gold = NoorColors.accent;
    final c = Offset(100, 100);

    // Background radial gradient
    final bgPaint = Paint()
      ..shader =  RadialGradient(
        center: Alignment(0, -0.3),
        radius: 0.65,
        colors: [NoorColors.panel2, NoorColors.bgB],
      ).createShader(const Rect.fromLTWH(0, 0, 200, 200));
    canvas.drawCircle(c, 100, bgPaint);

    Paint ring(Color color, double w, double op) => Paint()
      ..color = color.withValues(alpha: op)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;

    canvas.drawCircle(c, 97, ring(gold, 1.5, 0.4));
    canvas.drawCircle(c, 90, ring(gold, 0.5, 0.2));

    // 24 tick marks
    final tickPaintLong = Paint()
      ..color = gold.withValues(alpha: 0.7)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final tickPaintShort = Paint()
      ..color = gold.withValues(alpha: 0.35)
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 24; i++) {
      final angle = (i * 15 - 90) * math.pi / 180;
      final long = i % 6 == 0;
      final r1 = 90.0, r2 = long ? 97.0 : 94.0;
      canvas.drawLine(
          Offset(100 + r1 * math.cos(angle), 100 + r1 * math.sin(angle)),
          Offset(100 + r2 * math.cos(angle), 100 + r2 * math.sin(angle)),
          long ? tickPaintLong : tickPaintShort);
    }

    // 12-point star (24 vertices alternating r 80/72)
    final star12 = Path();
    for (var i = 0; i < 24; i++) {
      final r = i % 2 == 0 ? 80.0 : 72.0;
      final angle = (i * 15 - 90) * math.pi / 180;
      final p = Offset(100 + r * math.cos(angle), 100 + r * math.sin(angle));
      if (i == 0) {
        star12.moveTo(p.dx, p.dy);
      } else {
        star12.lineTo(p.dx, p.dy);
      }
    }
    star12.close();
    canvas.drawPath(
        star12, Paint()..color = gold.withValues(alpha: 0.07));
    canvas.drawPath(star12, ring(gold, 1, 0.4));

    // Two overlapping squares
    final sq = Paint()
      ..color = gold.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    canvas.drawRect(const Rect.fromLTWH(37, 37, 126, 126), sq);
    canvas.save();
    canvas.translate(100, 100);
    canvas.rotate(math.pi / 4);
    canvas.drawRect(const Rect.fromLTWH(-63, -63, 126, 126), sq);
    canvas.restore();

    // 4 cross lines
    final crossPaint = Paint()
      ..color = gold.withValues(alpha: 0.2)
      ..strokeWidth = 0.5;
    for (final deg in [0, 45, 90, 135]) {
      final a = deg * math.pi / 180;
      canvas.drawLine(
          Offset(100 + 36 * math.cos(a), 100 + 36 * math.sin(a)),
          Offset(100 - 36 * math.cos(a), 100 - 36 * math.sin(a)),
          crossPaint);
    }

    // Inner circles
    canvas.drawCircle(
        c, 30, Paint()..color = gold.withValues(alpha: 0.15));
    canvas.drawCircle(c, 30, ring(gold, 1.5, 0.8));
    canvas.drawCircle(
        c, 22, Paint()..color = gold.withValues(alpha: 0.08));
    canvas.drawCircle(c, 22, ring(gold, 1, 0.5));

    // 8 petals
    final petalFill = Paint()..color = gold.withValues(alpha: 0.2);
    final petalStroke = ring(gold, 0.7, 0.6);
    for (var i = 0; i < 8; i++) {
      final angle = (i * 45 - 90) * math.pi / 180;
      final cx = 100 + 22 * math.cos(angle);
      final cy = 100 + 22 * math.sin(angle);
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(i * 45 * math.pi / 180);
      final rect = Rect.fromCenter(
          center: Offset.zero, width: 10, height: 16);
      canvas.drawOval(rect, petalFill);
      canvas.drawOval(rect, petalStroke);
      canvas.restore();
    }

    // Surah name
    final name = surahName;
    if (name != null && name.isNotEmpty) {
      final fs = name.length <= 3 ? 24.0 : name.length <= 5 ? 20.0 : 16.0;
      final tp = TextPainter(
        text: TextSpan(
            text: name,
            style: TextStyle(
                fontFamily: NoorFonts.serif,
                fontSize: fs,
                fontWeight: FontWeight.bold,
                color:  NoorColors.accentSoft)),
        textDirection: TextDirection.rtl,
      )..layout();
      tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _IslamicDiscPainter old) =>
      old.surahName != surahName;
}

enum _Phase { reciters, surahs, player }

class RecitersPage extends StatefulWidget {
  /// Harness only: renders one of the three tabs, or the surah list, with a
  /// fixed reciter list instead of the network fetch.
  final int? demoTab;
  final String? demoPhase;
  const RecitersPage({super.key, this.demoTab, this.demoPhase});
  @override
  State<RecitersPage> createState() => _RecitersPageState();
}

class _RecitersPageState extends State<RecitersPage>
    with TickerProviderStateMixin {
  List<_Reciter>? _reciters;
  bool _loading = true, _error = false;
  String _search = '';
  _Phase _phase = _Phase.reciters;

  // selected reciter+moshaf
  int? _selReciterId;
  String _selName = '', _selServer = '', _selMoshafName = '';

  // Audio state lives in the app-global NoorAudio service (port of the
  // original's AudioContext) so recitation keeps playing across sections.
  NoorAudio get _audio => NoorAudio.instance;
  int? get _surahNum => _audio.surahNum;
  String get _surahName => _audio.surahName;
  bool get _isPlaying => _audio.isPlaying;
  bool get _isLoadingAudio => _audio.isLoading;
  Duration get _position => _audio.position;
  Duration get _duration => _audio.duration;
  bool get _autoPlay => _audio.autoPlay;

  // favorites
  Map<String, _FavReciter> _favs = {};
  Map<int, _FavSurah> _favSurahs = {};

  // 0 = المفضلين, 1 = اللي اتحمّل, 2 = العادية
  int _tab = 2;

  NoorDownloads get _dl => NoorDownloads.instance;

  late final AnimationController _spinCtrl = AnimationController(
      vsync: this, duration: const Duration(seconds: 12));

  @override
  void initState() {
    super.initState();
    if (kIsWeb && Uri.base.queryParameters['rcdemo'] == 'surahs') {
      _phase = _Phase.surahs;
      _selName = 'مشاري راشد العفاسي';
      _selMoshafName = 'حفص عن عاصم - مرتل';
    }
    _loadFavorites();
    final demo = widget.demoTab != null || widget.demoPhase != null;
    if (widget.demoTab != null) _tab = widget.demoTab!;
    if (widget.demoPhase == 'surahs') {
      _phase = _Phase.surahs;
      _selReciterId = 7;
      _selName = 'مشاري راشد العفاسي';
      _selServer = 'https://server8.mp3quran.net/afs/';
      _selMoshafName = 'حفص عن عاصم - مرتل';
    }
    if (demo) {
      _reciters = _demoReciters;
      _loading = false;
    } else {
    _loadReciters().then((list) {
      if (mounted) {
        setState(() {
          _reciters = list;
          _loading = false;
        });
      }
    }).catchError((_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = true;
        });
      }
    });
    }
    // Jump straight to the player phase when a recitation is already
    // running globally (e.g. opened from the mini player bar).
    if (_audio.surahNum != null) {
      _selReciterId = int.tryParse(_audio.reciterId);
      _selName = _audio.reciterName;
      _selServer = _audio.serverUrl;
    }
    if (_audio.isPlaying && !_spinCtrl.isAnimating) _spinCtrl.repeat();
    _audio.addListener(_onAudioChanged);
    _dl.load();
    _dl.addListener(_onDlChanged);
  }

  void _onDlChanged() {
    if (mounted) setState(() {});
  }

  /// Re-run the reciter fetch from the offline card: a first run without a
  /// connection otherwise has no way forward on this tab.
  void _retry() {
    setState(() {
      _loading = true;
      _error = false;
    });
    _loadReciters().then((list) {
      if (mounted) {
        setState(() {
          _reciters = list;
          _loading = false;
        });
      }
    }).catchError((_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = true;
        });
      }
    });
  }

  void _onAudioChanged() {
    if (!mounted) return;
    setState(() {});
    if (_isPlaying && !_spinCtrl.isAnimating) {
      _spinCtrl.repeat();
    } else if (!_isPlaying && _spinCtrl.isAnimating) {
      _spinCtrl.stop();
    }
  }

  @override
  void dispose() {
    _audio.removeListener(_onAudioChanged);
    _dl.removeListener(_onDlChanged);
    _spinCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final fr = prefs.getString('favorite_reciters');
    final fs = prefs.getString('favorite_surahs');
    if (!mounted) return;
    setState(() {
      if (fr != null) {
        try {
          final m = jsonDecode(fr) as Map<String, dynamic>;
          _favs = m.map((k, v) => MapEntry(
              k, _FavReciter.fromJson((v as Map).cast<String, dynamic>())));
        } catch (_) {}
      }
      if (fs != null) {
        try {
          final m = jsonDecode(fs) as Map<String, dynamic>;
          _favSurahs = m.map((k, v) => MapEntry(
              int.parse(k),
              _FavSurah.fromJson((v as Map).cast<String, dynamic>())));
        } catch (_) {}
      }
    });
  }

  Future<void> _saveFavs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('favorite_reciters',
        jsonEncode(_favs.map((k, v) => MapEntry(k, v.toJson()))));
  }

  Future<void> _saveFavSurahs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('favorite_surahs',
        jsonEncode(_favSurahs.map((k, v) => MapEntry('$k', v.toJson()))));
  }

  bool _isFav(int rid, int mi) => _favs.containsKey(_favKey(rid, mi));

  void _toggleFav(_Reciter r, _Moshaf m, int mi) {
    final k = _favKey(r.id, mi);
    setState(() {
      if (_favs.containsKey(k)) {
        _favs.remove(k);
      } else {
        _favs[k] =
            _FavReciter(k, '${r.id}', r.name, m.server, m.name, r.country);
      }
    });
    _saveFavs();
  }

  void _toggleFavSurah() {
    final num0 = _surahNum;
    if (num0 == null) return;
    setState(() {
      if (_favSurahs.containsKey(num0)) {
        _favSurahs.remove(num0);
      } else {
        _favSurahs[num0] = _FavSurah(
            num0, _surahName, '$_selReciterId', _selName, _selServer);
      }
    });
    _saveFavSurahs();
  }

  void _selectReciter(int id, String name, String server, String moshafName) {
    setState(() {
      _selReciterId = id;
      _selName = name;
      _selServer = server;
      _selMoshafName = moshafName;
      _phase = _Phase.surahs;
    });
  }

  Future<void> _play(int surahNum) async {
    final name = surahNum >= 1 && surahNum <= 114
        ? kSurahs[surahNum - 1].name
        : 'سورة $surahNum';
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => const NowPlayingPage()));
    await _audio.play(
      reciterId: '${_selReciterId ?? ''}',
      reciterName: _selName,
      serverUrl: _selServer,
      surahNum: surahNum,
      surahName: name,
    );
  }

  Future<void> _togglePlay() => _audio.togglePlay();

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg, style: const TextStyle(fontFamily: NoorFonts.sans))));
  }

  /// Saves one surah of the selected reciter onto the phone. The file goes to
  /// the app's private folder and stays inside the app; nothing is handed to
  /// another player and nothing is written where the phone can index it.
  Future<void> _startDownload(int surahNum) async {
    if (_selServer.isEmpty) return;
    final reciterId = '${_selReciterId ?? ''}';
    final name = surahNum >= 1 && surahNum <= 114
        ? kSurahs[surahNum - 1].name
        : 'سورة $surahNum';
    final key = NoorDownloads.keyFor(reciterId, _selServer, surahNum);
    await _dl.download(
      reciterId: reciterId,
      reciterName: _selName,
      serverUrl: _selServer,
      surahNum: surahNum,
      surahName: name,
    );
    if (!mounted) return;
    _toast(_dl.errors.containsKey(key)
        ? 'تعذّر التحميل، تأكد من الاتصال وحاول تاني'
        : 'تم حفظ سورة $name على الجهاز — تسمعها بدون إنترنت');
  }

  Future<void> _download() async {
    final num = _surahNum;
    if (num == null) return;
    await _startDownload(num);
  }

  /// Plays one saved surah straight from the downloaded list, without moving
  /// the screen to that reciter's surah list.
  Future<void> _playItem(String reciterId, String reciterName,
      String serverUrl, int surahNum, String surahName) async {
    setState(() {
      _selReciterId = int.tryParse(reciterId);
      _selName = reciterName;
      _selServer = serverUrl;
    });
    Navigator.of(context, rootNavigator: true)
        .push(MaterialPageRoute(builder: (_) => const NowPlayingPage()));
    await _audio.play(
      reciterId: reciterId,
      reciterName: reciterName,
      serverUrl: serverUrl,
      surahNum: surahNum,
      surahName: surahName,
    );
  }

  Future<void> _confirmDelete(NoorDownload d) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NoorColors.card,
        title: Text('حذف السورة من الجهاز؟',
            style: TextStyle(
                fontFamily: NoorFonts.sans,
                fontWeight: FontWeight.bold,
                color: NoorColors.fg)),
        content: Text(
            'سورة ${d.surahName} — ${d.reciterName}\nهتفضل متاحة للاستماع من الإنترنت.',
            style: TextStyle(
                fontFamily: NoorFonts.sans,
                color: NoorColors.mutedFg,
                height: 1.6)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('إلغاء',
                  style: TextStyle(
                      fontFamily: NoorFonts.sans,
                      color: NoorColors.mutedFg))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('حذف',
                  style: TextStyle(
                      fontFamily: NoorFonts.sans,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFEF4444)))),
        ],
      ),
    );
    if (ok == true) await _dl.delete(d.key);
  }

  @override
  Widget build(BuildContext context) {
    return switch (_phase) {
      _Phase.reciters => _buildReciters(context),
      _Phase.surahs => _buildSurahs(context),
      _Phase.player => _buildSurahs(context),
    };
  }

  Widget _headerBtn(ThemeData theme, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
            color: theme.colorScheme.secondary, shape: BoxShape.circle),
        child: Icon(icon, size: 20, color: theme.colorScheme.onSurface),
      ),
    );
  }

  Widget _buildReciters(BuildContext context) {
    final theme = Theme.of(context);
    final matched = (_reciters ?? [])
        .where((r) =>
            _search.isEmpty ||
            r.name.contains(_search) ||
            r.name.toLowerCase().contains(_search.toLowerCase()))
        .toList();
    // Starred reciters come first, and the server's own order holds inside
    // each group, so the list does not reshuffle every time a star is tapped.
    bool starred(_Reciter r) {
      for (var mi = 0; mi < r.moshaf.length; mi++) {
        if (_isFav(r.id, mi)) return true;
      }
      return false;
    }

    final filtered = [
      ...matched.where(starred),
      ...matched.where((r) => !starred(r)),
    ];
    final favSurahsList = _favSurahs.values.toList()
      ..sort((a, b) => a.surahNum.compareTo(b.surahNum));
    final favsList = _favs.values.toList();

    return Scaffold(
      backgroundColor: noorPhotoBg(theme.scaffoldBackgroundColor),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 512),
            child: Column(
              children: [
                NoorHero(
                  title: 'القراء والاستماع',
                  subtitle: (_reciters?.isEmpty ?? true) ? 'اختر قارئاً للاستماع' : '${arNum(_reciters!.length)} قارئ',
                  icon: Icons.headphones_rounded,
                  onBack: () => Navigator.of(context).maybePop(),
                ),
                _tabs(theme),
                // The search sits below the panel, not inside it: inside the
                // hero its bottom corners were cut by the panel's rounded edge
                // and it read as a field sliding out from under the header.
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                  child: noorSearch('ابحث عن قارئ...',
                      (v) => setState(() => _search = v)),
                ),
                Expanded(
                  child: _loading
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                                width: 48,
                                height: 48,
                                child: CircularProgressIndicator(
                                    strokeWidth: 4,
                                    color: theme.colorScheme.primary)),
                            const SizedBox(height: 12),
                            Text('جاري تحميل القراء...',
                                style: TextStyle(
                                    fontFamily: NoorFonts.sans,
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.6))),
                          ],
                        )
                      : _error
                          ? Align(
                              // optical centre of the space under the search
                              // field, so the empty state reads as placed
                              alignment: const Alignment(0, -0.18),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 24),
                                child: Container(
                                  constraints:
                                      const BoxConstraints(maxWidth: 360),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 26, vertical: 30),
                                  decoration: noorCardDeco(radius: 26),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 64,
                                        height: 64,
                                        decoration: BoxDecoration(
                                          color: NoorColors.accent
                                              .withValues(alpha: 0.12),
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                              color: NoorColors.accent
                                                  .withValues(alpha: 0.3)),
                                        ),
                                        child: Icon(Icons.wifi_off,
                                            size: 30, color: kGold),
                                      ),
                                      const SizedBox(height: 18),
                                      Text('لا يوجد اتصال بالإنترنت',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                              fontFamily: NoorFonts.sans,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 18,
                                              color: theme
                                                  .colorScheme.onSurface)),
                                      const SizedBox(height: 8),
                                      Text('تحقق من اتصالك وأعد تحميل الصفحة',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                              fontFamily: NoorFonts.sans,
                                              fontSize: 14,
                                              height: 1.5,
                                              color: theme
                                                  .colorScheme.onSurface
                                                  .withValues(alpha: 0.6))),
                                      const SizedBox(height: 22),
                                      GestureDetector(
                                        onTap: _retry,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 22, vertical: 11),
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(colors: [
                                              NoorColors.accent,
                                              NoorColors.accentDeep
                                            ]),
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.refresh_rounded,
                                                  size: 18,
                                                  color: NoorColors.onAccent),
                                              const SizedBox(width: 8),
                                              Text('إعادة المحاولة',
                                                  style: TextStyle(
                                                      fontFamily:
                                                          NoorFonts.sans,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 14,
                                                      color: NoorColors
                                                          .onAccent)),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          : ListView(
                              padding: const EdgeInsets.all(16),
                              children: _tab == 0
                                  ? _favTab(theme, favsList, favSurahsList)
                                  : _tab == 1
                                      ? _dlTab(theme)
                                      : [
                                          for (final r in filtered)
                                            for (var mi = 0;
                                                mi < r.moshaf.length;
                                                mi++) ...[
                                              _reciterRow(
                                                theme,
                                                name: r.name,
                                                subtitle: r.moshaf[mi].name,
                                                fav: _isFav(r.id, mi),
                                                onFav: () => _toggleFav(
                                                    r, r.moshaf[mi], mi),
                                                onTap: () => _selectReciter(
                                                    r.id,
                                                    r.name,
                                                    r.moshaf[mi].server,
                                                    r.moshaf[mi].name),
                                              ),
                                              const SizedBox(height: 8),
                                            ],
                                          const SizedBox(height: 24),
                                        ],
                            ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// المفضلين / اللي اتحمّل / العادية
  Widget _tabs(ThemeData theme) {
    const labels = ['المفضلين', 'اللي اتحمّل', 'العادية'];
    const icons = [
      Icons.favorite_rounded,
      Icons.download_done_rounded,
      Icons.format_list_bulleted_rounded,
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: NoorColors.secondary,
          borderRadius: BorderRadius.circular(16),
          border:
              Border.all(color: NoorColors.accentSoft.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _tab = i),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      color: _tab == i ? NoorColors.accent : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icons[i],
                            size: 15,
                            color: _tab == i
                                ? NoorColors.onAccent
                                : NoorColors.accent),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(labels[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontFamily: NoorFonts.sans,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12.5,
                                  color: _tab == i
                                      ? NoorColors.onAccent
                                      : NoorColors.fg)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _emptyCard(ThemeData theme, IconData icon, String title, String sub) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 36, 4, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        decoration: noorCardDeco(radius: 24),
        child: Column(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: NoorColors.accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
                border:
                    Border.all(color: NoorColors.accent.withValues(alpha: 0.3)),
              ),
              child: Icon(icon, size: 28, color: kGold),
            ),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: NoorFonts.sans,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    color: theme.colorScheme.onSurface)),
            const SizedBox(height: 8),
            Text(sub,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: NoorFonts.sans,
                    fontSize: 13,
                    height: 1.6,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6))),
          ],
        ),
      ),
    );
  }

  List<Widget> _favTab(ThemeData theme, List<_FavReciter> favsList,
      List<_FavSurah> favSurahsList) {
    final q = _search.trim();
    final favs =
        favsList.where((f) => q.isEmpty || f.name.contains(q)).toList();
    final surahs = favSurahsList
        .where((s) =>
            q.isEmpty || s.surahName.contains(q) || s.reciterName.contains(q))
        .toList();
    if (favs.isEmpty && surahs.isEmpty) {
      return [
        _emptyCard(
            theme,
            Icons.favorite_border_rounded,
            'لا مفضلين بعد',
            'اضغط القلب اللي جانب أي قارئ أو سورة وهتلاقيهم هنا.'),
      ];
    }
    return [
      if (surahs.isNotEmpty) ...[
        _sectionLabel(theme, Icons.favorite, 'السور المفضلة',
            '(${surahs.length})', const Color(0xFFEF4444)),
        const SizedBox(height: 8),
        for (final fs in surahs) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444).withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      _selectReciter(
                          int.tryParse(fs.reciterId) ?? 0,
                          fs.reciterName,
                          fs.serverUrl,
                          '');
                      _play(fs.surahNum);
                    },
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFFEF4444).withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text('${fs.surahNum}',
                              style: const TextStyle(
                                  fontFamily: NoorFonts.sans,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Color(0xFFEF4444))),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(fs.surahName,
                                style: TextStyle(
                                    fontFamily: NoorFonts.serif,
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.onSurface)),
                            Text(fs.reciterName,
                                style: TextStyle(
                                    fontFamily: NoorFonts.sans,
                                    fontSize: 12,
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.6))),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    setState(() => _favSurahs.remove(fs.surahNum));
                    _saveFavSurahs();
                  },
                  icon: const Icon(Icons.favorite, color: Color(0xFFEF4444)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
      ],
      if (favs.isNotEmpty) ...[
        _sectionLabel(theme, Icons.star, 'القراء المفضلين', '(${favs.length})',
            theme.colorScheme.primary),
        const SizedBox(height: 8),
        for (final fav in favs) ...[
          _reciterRow(
            theme,
            name: fav.name,
            subtitle: fav.moshafName,
            fav: true,
            onFav: () {
              setState(() => _favs.remove(fav.key));
              _saveFavs();
            },
            onTap: () => _selectReciter(int.tryParse(fav.reciterId) ?? 0,
                fav.name, fav.server, fav.moshafName),
          ),
          const SizedBox(height: 8),
        ],
      ],
      const SizedBox(height: 24),
    ];
  }

  List<Widget> _dlTab(ThemeData theme) {
    final q = _search.trim();
    final all = _dl.list;
    final rows = all
        .where((d) =>
            q.isEmpty || d.surahName.contains(q) || d.reciterName.contains(q))
        .toList();
    if (rows.isEmpty) {
      return [
        _emptyCard(
            theme,
            Icons.download_for_offline_outlined,
            all.isEmpty ? 'لا سور محفوظة بعد' : 'لا نتائج',
            all.isEmpty
                ? 'افتح أي قارئ واضغط سهم التحميل اللي جانب السورة، وبعدها تسمعها بدون إنترنت من هنا.'
                : 'مفيش سورة محفوظة بالاسم ده.'),
      ];
    }
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
        child: Row(
          children: [
            Icon(Icons.download_done_rounded, size: 16, color: kGold),
            const SizedBox(width: 8),
            Text('${arNum(rows.length)} سورة محفوظة',
                style: TextStyle(
                    fontFamily: NoorFonts.sans,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: theme.colorScheme.onSurface)),
            const Spacer(),
            Text(_fmtSize(_dl.totalBytes),
                style: TextStyle(
                    fontFamily: NoorFonts.sans,
                    fontSize: 12,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6))),
          ],
        ),
      ),
      for (final d in rows) ...[
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          decoration: noorCardDeco(radius: 20),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => _playItem(d.reciterId, d.reciterName,
                    d.serverUrl, d.surahNum, d.surahName),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                        colors: [NoorColors.accentSoft, NoorColors.accent]),
                  ),
                  child: Icon(Icons.play_arrow_rounded,
                      size: 22, color: NoorColors.onAccent),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () => _playItem(d.reciterId, d.reciterName,
                      d.serverUrl, d.surahNum, d.surahName),
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('سورة ${d.surahName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontFamily: NoorFonts.serif,
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                              color: theme.colorScheme.onSurface)),
                      Text(d.reciterName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontFamily: NoorFonts.sans,
                              fontSize: 12,
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.6))),
                    ],
                  ),
                ),
              ),
              Text(_fmtSize(d.bytes),
                  style: TextStyle(
                      fontFamily: NoorFonts.sans,
                      fontSize: 11,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.45))),
              IconButton(
                onPressed: () => _confirmDelete(d),
                icon: Icon(Icons.delete_outline_rounded,
                    size: 20,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
      const SizedBox(height: 24),
    ];
  }

  /// Trailing control on a surah row: download, live progress, or a tick when
  /// the surah is already on the phone.
  Widget _dlControl(int surahNum) {
    final key =
        NoorDownloads.keyFor('${_selReciterId ?? ''}', _selServer, surahNum);
    final pct = _dl.progress[key];
    if (pct != null) {
      return SizedBox(
        width: 38,
        height: 38,
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: pct <= 0 ? null : pct,
                  strokeWidth: 2.4,
                  color: NoorColors.accent,
                  backgroundColor: NoorColors.accent.withValues(alpha: 0.15),
                ),
                Text('${(pct * 100).round()}',
                    style: TextStyle(
                        fontFamily: NoorFonts.sans,
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                        color: NoorColors.accent)),
              ],
            ),
          ),
        ),
      );
    }
    if (_dl.items.containsKey(key)) {
      return SizedBox(
        width: 38,
        height: 38,
        child: Icon(Icons.download_done_rounded,
            size: 22, color: NoorColors.accent),
      );
    }
    return GestureDetector(
      onTap: () => _startDownload(surahNum),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 38,
        height: 38,
        child: Icon(Icons.download_rounded,
            size: 22, color: NoorColors.accent.withValues(alpha: 0.85)),
      ),
    );
  }

  Widget _sectionLabel(
      ThemeData theme, IconData icon, String title, String count, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Text(title,
              style: TextStyle(
                  fontFamily: NoorFonts.sans,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: theme.colorScheme.onSurface)),
          const SizedBox(width: 6),
          Text(count,
              style: TextStyle(
                  fontFamily: NoorFonts.sans,
                  fontSize: 12,
                  color:
                      theme.colorScheme.onSurface.withValues(alpha: 0.6))),
        ],
      ),
    );
  }

  Widget _reciterRow(ThemeData theme,
      {required String name,
      required String subtitle,
      required bool fav,
      required VoidCallback onFav,
      required VoidCallback onTap}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: fav
            ? theme.colorScheme.primary.withValues(alpha: 0.05)
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        // The card hairline the rest of the app uses. outlineVariant is not
        // set on this theme, so it fell back to a near-black line that read as
        // a box drawn around the unstarred reciters.
        border: Border.all(
            color: fav
                ? theme.colorScheme.primary.withValues(alpha: 0.2)
                : context.noorBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: onTap,
              behavior: HitTestBehavior.opaque,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: TextStyle(
                          fontFamily: NoorFonts.sans,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface)),
                  Text(subtitle,
                      style: TextStyle(
                          fontFamily: NoorFonts.sans,
                          fontSize: 12,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.6))),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: onFav,
            icon: Icon(
                fav ? Icons.favorite : Icons.favorite_border,
                color: fav
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurface
                        .withValues(alpha: 0.5)),
          ),
          Icon(Icons.chevron_right,
              color:
                  theme.colorScheme.onSurface.withValues(alpha: 0.5)),
        ],
      ),
    );
  }

  Widget _buildSurahs(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: noorPhotoBg(theme.scaffoldBackgroundColor),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 512),
            child: Column(
              children: [
                NoorHero(
                  title: _selName,
                  subtitle: _selMoshafName,
                  icon: Icons.headphones_rounded,
                  onBack: () => setState(() => _phase = _Phase.reciters),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      for (var num = 1; num <= 114; num++) ...[
                        Builder(builder: (_) {
                          final playingThis = _surahNum == num;
                          return GestureDetector(
                            onTap: () => _play(num),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: noorCardDeco(
                                  active: playingThis, radius: 22),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: playingThis
                                          ?  LinearGradient(colors: [
                                              NoorColors.accentSoft,
                                              NoorColors.accent
                                            ])
                                          :  LinearGradient(colors: [
                                              NoorColors.border,
                                              NoorColors.panel2
                                            ]),
                                      border: Border.all(
                                          color:  NoorColors.accentSoft.withValues(alpha: 0.5)),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text('$num',
                                        style: TextStyle(
                                            fontFamily: NoorFonts.sans,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                            color: playingThis
                                                ?  NoorColors.panel2
                                                :  NoorColors.accentSoft)),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('سورة ${kSurahs[num - 1].name}',
                                            style: TextStyle(
                                                fontFamily: NoorFonts.serif,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 19,
                                                color: playingThis
                                                    ?  NoorColors.accentSoft
                                                    :  NoorColors.fg)),
                                        Text('${arNum(kSurahs[num - 1].ayahs)} آية',
                                            style:  TextStyle(
                                                fontFamily: NoorFonts.sans,
                                                fontSize: 12.5,
                                                color: NoorColors.accentSoft)),
                                      ],
                                    ),
                                  ),
                                  _dlControl(num),
                                  if (playingThis && _isPlaying)
                                     _PlayingBars()
                                  else
                                     Icon(Icons.play_circle_outline_rounded,
                                        size: 26, color: NoorColors.accent),
                                ],
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 8),
                      ],
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlayer(BuildContext context) {
    final isDark = context.isDark;
    final dlKey = (_surahNum != null && _selServer.isNotEmpty)
        ? NoorDownloads.keyFor('${_selReciterId ?? ''}', _selServer, _surahNum!)
        : null;
    final dlPct = dlKey == null ? null : _dl.progress[dlKey];
    final dlDone = dlKey != null && _dl.items.containsKey(dlKey);
    final playerTextMain =
        isDark ?  NoorColors.mutedFg :  NoorColors.panel2;
    final playerTextSub = isDark
        ?  NoorColors.accent.withValues(alpha: 0.7)
        :  NoorColors.border.withValues(alpha: 0.85);
    final playerTextTime = isDark
        ?  NoorColors.accent.withValues(alpha: 0.5)
        :  NoorColors.border.withValues(alpha: 0.55);
    final playerBtn =  NoorColors.accent
        .withValues(alpha: isDark ? 0.12 : 0.2);
    final playerBtnBorder =
         NoorColors.accent.withValues(alpha: isDark ? 0.2 : 0.35);
    final playerTrack =  NoorColors.accent
        .withValues(alpha: isDark ? 0.15 : 0.25);

    final progress = _duration.inMilliseconds > 0
        ? (_position.inMilliseconds / _duration.inMilliseconds)
            .clamp(0.0, 1.0)
        : 0.0;
    final favSurah =
        _surahNum != null && _favSurahs.containsKey(_surahNum);

    Widget playerBtnW(Widget child, VoidCallback? onTap,
        {double size = 56}) {
      return GestureDetector(
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? 0.3 : 1,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: playerBtn,
              shape: BoxShape.circle,
              border: Border.all(color: playerBtnBorder),
            ),
            alignment: Alignment.center,
            child: child,
          ),
        ),
      );
    }

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: const Alignment(0.4, -1),
            end: const Alignment(-0.4, 1),
            colors: isDark
                ?  [
                    NoorColors.bgB,
                    NoorColors.bgA,
                    NoorColors.bgB
                  ]
                :  [
                    NoorColors.panel,
                    NoorColors.bg,
                    NoorColors.bg
                  ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 512),
              child: Column(
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                    child: Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        playerBtnW(
                             Icon(Icons.arrow_back,
                                size: 20, color: NoorColors.accent),
                            () => setState(
                                () => _phase = _Phase.surahs),
                            size: 40),
                        Text('قيد التشغيل',
                            style: TextStyle(
                                fontFamily: NoorFonts.sans,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: playerTextSub)),
                        playerBtnW(
                             Icon(Icons.close,
                                size: 20, color: NoorColors.accent), () async {
                          await _audio.stop();
                          if (mounted) {
                            setState(() => _phase = _Phase.reciters);
                          }
                        }, size: 40),
                      ],
                    ),
                  ),
                  // Disc + info
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 220,
                          height: 220,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                  color:  NoorColors.accent
                                      .withValues(
                                          alpha: isDark ? 0.35 : 0.25),
                                  blurRadius: 50,
                                  offset: const Offset(0, 8)),
                            ],
                            border: Border.all(
                                color:  NoorColors.accent
                                    .withValues(
                                        alpha: isDark ? 0.2 : 0.3),
                                width: 2),
                          ),
                          child: ClipOval(
                            child: RotationTransition(
                              turns: _spinCtrl,
                              child: CustomPaint(
                                  painter:
                                      _IslamicDiscPainter(null)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text('سورة $_surahName',
                            style: TextStyle(
                                fontFamily: NoorFonts.serif,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: playerTextMain)),
                        const SizedBox(height: 8),
                        Text(_selName,
                            style: TextStyle(
                                fontFamily: NoorFonts.sans,
                                color: playerTextSub)),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          children: [
                            if (_surahNum != null)
                              playerBtnW(
                                Icon(
                                    favSurah
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    size: 20,
                                    color: favSurah
                                        ?  Color(0xFFEF4444)
                                        :  NoorColors.accent),
                                _toggleFavSurah,
                                size: 42,
                              ),
                            const SizedBox(width: 12),
                            playerBtnW(
                              dlPct != null
                                  ?  SizedBox(
                                      width: 20,
                                      height: 20,
                                      child:
                                          CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: NoorColors.accent))
                                  :  Icon(
                                      dlDone
                                          ? Icons.download_done_rounded
                                          : Icons.download,
                                      size: 20,
                                      color: NoorColors.accent),
                              (dlPct != null || dlDone) ? null : _download,
                              size: 42,
                            ),
                          ],
                        ),
                        if (dlPct != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                                16, 12, 16, 0),
                            child: Column(
                              children: [
                                ClipRRect(
                                  borderRadius:
                                      BorderRadius.circular(999),
                                  child:
                                      LinearProgressIndicator(
                                    value: dlPct,
                                    minHeight: 6,
                                    backgroundColor: playerTrack,
                                    valueColor:
                                         AlwaysStoppedAnimation(
                                            NoorColors.accent),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                    dlPct >= 1
                                        ? 'اكتمل التحميل ✓'
                                        : 'جاري التحميل ${(dlPct * 100).round()}%...',
                                    style: TextStyle(
                                        fontFamily: NoorFonts.sans,
                                        fontSize: 12,
                                        color: playerTextTime)),
                              ],
                            ),
                          ),
                        if (dlDone)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                            child: Text(
                                _audio.playingLocal
                                    ? 'محفوظة على الجهاز — تعمل بدون إنترنت'
                                    : 'محفوظة على الجهاز',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontFamily: NoorFonts.sans,
                                    fontSize: 12,
                                    color: playerTextTime)),
                          ),
                      ],
                    ),
                  ),
                  // Controls
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                    child: Column(
                      children: [
                        // Progress bar (RTL: fills right to left)
                        GestureDetector(
                          onTapUp: (d) {
                            final box = context.findRenderObject()
                                as RenderBox?;
                            if (box == null ||
                                _duration.inMilliseconds == 0) {
                              return;
                            }
                            // computed via LayoutBuilder below instead
                          },
                          child: LayoutBuilder(builder: (_, cons) {
                            return GestureDetector(
                              onTapUp: (d) {
                                if (_duration.inMilliseconds == 0) {
                                  return;
                                }
                                final frac =
                                    1 - (d.localPosition.dx / cons.maxWidth);
                                _audio.seekFraction(frac);
                              },
                              child: SizedBox(
                                height: 8,
                                child: Stack(
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(
                                        color: playerTrack,
                                        borderRadius:
                                            BorderRadius.circular(
                                                999),
                                      ),
                                    ),
                                    Align(
                                      alignment:
                                          Alignment.centerRight,
                                      child:
                                          FractionallySizedBox(
                                        widthFactor: progress,
                                        child: Container(
                                          decoration:
                                              BoxDecoration(
                                            gradient:
                                                LinearGradient(
                                                    colors: [
                                                  NoorColors.accent,
                                                  NoorColors.accentDeep
                                                ]),
                                            borderRadius:
                                                BorderRadius
                                                    .circular(999),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                                _fmtTime(_duration.inMilliseconds /
                                    1000),
                                style: TextStyle(
                                    fontFamily: NoorFonts.sans,
                                    fontSize: 12,
                                    color: playerTextTime)),
                            Text(
                                _fmtTime(_position.inMilliseconds /
                                    1000),
                                style: TextStyle(
                                    fontFamily: NoorFonts.sans,
                                    fontSize: 12,
                                    color: playerTextTime)),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            // previous surah
                            playerBtnW(
                               Icon(Icons.skip_next,
                                  size: 24,
                                  color: NoorColors.accent),
                              _surahNum != null && _surahNum! > 1
                                  ? () => _play(_surahNum! - 1)
                                  : null,
                            ),
                            GestureDetector(
                              onTap: _togglePlay,
                              child: Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient:  LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        NoorColors.accent,
                                        NoorColors.border
                                      ]),
                                  boxShadow: [
                                    BoxShadow(
                                        color: NoorColors.accent
                                            .withValues(
                                                alpha: 0.4),
                                        blurRadius: 30),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: _isLoadingAudio
                                    ?  SizedBox(
                                        width: 28,
                                        height: 28,
                                        child:
                                            CircularProgressIndicator(
                                                strokeWidth: 3,
                                                color: Colors
                                                    .white))
                                    : Icon(
                                        _isPlaying
                                            ? Icons.pause
                                            : Icons.play_arrow,
                                        size: 32,
                                        color: Colors.white),
                              ),
                            ),
                            // next surah
                            playerBtnW(
                               Icon(Icons.skip_previous,
                                  size: 24,
                                  color: NoorColors.accent),
                              _surahNum != null &&
                                      _surahNum! < 114
                                  ? () => _play(_surahNum! + 1)
                                  : null,
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        GestureDetector(
                          onTap: () => _audio.toggleAutoPlay(),
                          child: Container(
                            padding:
                                const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8),
                            decoration: BoxDecoration(
                              color: _autoPlay
                                  ?  NoorColors.accent
                                      .withValues(alpha: 0.18)
                                  : playerBtn,
                              borderRadius:
                                  BorderRadius.circular(999),
                              border: Border.all(
                                  color: _autoPlay
                                      ?  NoorColors.accent
                                          .withValues(
                                              alpha: 0.5)
                                      : playerBtnBorder),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.repeat,
                                    size: 16,
                                    color: _autoPlay
                                        ? NoorColors.accent
                                        : playerTextTime),
                                const SizedBox(width: 8),
                                Text('تلاوة متتالية',
                                    style: TextStyle(
                                        fontFamily:
                                            NoorFonts.sans,
                                        fontSize: 12,
                                        fontWeight:
                                            FontWeight.bold,
                                        color: _autoPlay
                                            ? NoorColors.accent
                                            : playerTextTime)),
                                const SizedBox(width: 8),
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _autoPlay
                                        ? NoorColors.accent
                                        : Colors.transparent,
                                    boxShadow: _autoPlay
                                        ? [
                                            BoxShadow(
                                                color: NoorColors.accent
                                                    .withValues(
                                                        alpha:
                                                            0.7),
                                                blurRadius: 6)
                                          ]
                                        : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 3 bouncing bars shown next to the playing surah.
class _PlayingBars extends StatefulWidget {
  const _PlayingBars();
  @override
  State<_PlayingBars> createState() => _PlayingBarsState();
}

class _PlayingBarsState extends State<_PlayingBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 600))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Row(
        children: [
          for (var b = 1; b <= 3; b++)
            Container(
              width: 4,
              height: (8 + b * 4) * (0.4 + 0.6 * ((_c.value + b * 0.17) % 1.0)),
              margin: const EdgeInsets.symmetric(horizontal: 1),
              decoration: BoxDecoration(
                  color: color, borderRadius: BorderRadius.circular(999)),
            ),
        ],
      ),
    );
  }
}
