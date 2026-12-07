import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme.dart';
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
    const gold = Color(0xFFC19A6B);
    const c = Offset(100, 100);

    // Background radial gradient
    final bgPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -0.3),
        radius: 0.65,
        colors: [Color(0xFF2E2008), Color(0xFF0F0A03)],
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
                color: const Color(0xFFD4B483))),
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
  const RecitersPage({super.key});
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

  // audio state
  final _player = AudioPlayer();
  int? _surahNum;
  String _surahName = '';
  bool _isPlaying = false, _isLoadingAudio = false;
  Duration _position = Duration.zero, _duration = Duration.zero;
  bool _autoPlay = true;
  StreamSubscription? _stateSub, _posSub, _durSub, _completeSub;

  // favorites
  Map<String, _FavReciter> _favs = {};
  Map<int, _FavSurah> _favSurahs = {};

  // download
  bool _downloading = false;
  int _downloadProgress = 0;

  late final AnimationController _spinCtrl = AnimationController(
      vsync: this, duration: const Duration(seconds: 12));

  @override
  void initState() {
    super.initState();
    _loadFavorites();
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
    _stateSub = _player.onPlayerStateChanged.listen((s) {
      if (!mounted) return;
      setState(() {
        _isPlaying = s == PlayerState.playing;
        _isLoadingAudio = false;
      });
      if (_isPlaying && !_spinCtrl.isAnimating) {
        _spinCtrl.repeat();
      } else if (!_isPlaying) {
        _spinCtrl.stop();
      }
    });
    _posSub = _player.onPositionChanged.listen((p) {
      if (mounted) setState(() => _position = p);
    });
    _durSub = _player.onDurationChanged.listen((d) {
      if (mounted) setState(() => _duration = d);
    });
    _completeSub = _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      if (_autoPlay && _surahNum != null && _surahNum! < 114) {
        _play(_surahNum! + 1);
      } else {
        setState(() => _isPlaying = false);
      }
    });
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _completeSub?.cancel();
    _spinCtrl.dispose();
    _player.dispose();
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
    final pad = surahNum.toString().padLeft(3, '0');
    setState(() {
      _surahNum = surahNum;
      _surahName = name;
      _isLoadingAudio = true;
      _position = Duration.zero;
      _phase = _Phase.player;
    });
    try {
      await _player.play(UrlSource('$_selServer$pad.mp3'));
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingAudio = false;
          _isPlaying = false;
        });
      }
    }
  }

  Future<void> _togglePlay() async {
    if (_isPlaying) {
      await _player.pause();
    } else if (_surahNum != null) {
      await _player.resume();
    }
  }

  String? get _directMp3 => _surahNum != null && _selServer.isNotEmpty
      ? '$_selServer${_surahNum!.toString().padLeft(3, '0')}.mp3'
      : null;

  Future<void> _download() async {
    final url = _directMp3;
    if (url == null || _downloading) return;
    final filename = '$_surahName - $_selName.mp3';
    if (kIsWeb) {
      await launchUrl(Uri.parse(url),
          mode: LaunchMode.externalApplication);
      return;
    }
    setState(() {
      _downloading = true;
      _downloadProgress = 0;
    });
    try {
      final req = http.Request('GET', Uri.parse(url));
      final resp = await http.Client().send(req);
      if (resp.statusCode != 200) throw Exception('HTTP ${resp.statusCode}');
      final total = resp.contentLength ?? 0;
      final bytes = <int>[];
      var received = 0;
      await for (final chunk in resp.stream) {
        bytes.addAll(chunk);
        received += chunk.length;
        if (total > 0 && mounted) {
          setState(() =>
              _downloadProgress = ((received / total) * 100).round());
        }
      }
      final dir = await getApplicationDocumentsDirectory();
      final outDir = Directory('${dir.path}/نور');
      await outDir.create(recursive: true);
      await File('${outDir.path}/$filename').writeAsBytes(bytes);
      if (mounted) {
        setState(() => _downloadProgress = 100);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('✅ تم التحميل بنجاح — المستندات/نور/$filename',
                style: const TextStyle(fontFamily: NoorFonts.sans))));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('خطأ في التحميل، حاول مجدداً',
                style: TextStyle(fontFamily: NoorFonts.sans))));
      }
    } finally {
      if (mounted) {
        setState(() {
          _downloading = false;
          _downloadProgress = 0;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return switch (_phase) {
      _Phase.reciters => _buildReciters(context),
      _Phase.surahs => _buildSurahs(context),
      _Phase.player => _buildPlayer(context),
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
    final filtered = (_reciters ?? [])
        .where((r) =>
            _search.isEmpty ||
            r.name.contains(_search) ||
            r.name.toLowerCase().contains(_search.toLowerCase()))
        .toList();
    final favSurahsList = _favSurahs.values.toList()
      ..sort((a, b) => a.surahNum.compareTo(b.surahNum));
    final favsList = _favs.values.toList();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 512),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    border: Border(
                        bottom: BorderSide(
                            color: theme.colorScheme.outlineVariant)),
                  ),
                  child: Row(
                    children: [
                      _headerBtn(theme, Icons.arrow_back,
                          () => Navigator.of(context).maybePop()),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('القراء والاستماع',
                                style: TextStyle(
                                    fontFamily: NoorFonts.sans,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 20,
                                    color: theme.colorScheme.onSurface)),
                            Text('${_reciters?.length ?? 0} قارئ',
                                style: TextStyle(
                                    fontFamily: NoorFonts.sans,
                                    fontSize: 12,
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.6))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    border: Border(
                        bottom: BorderSide(
                            color: theme.colorScheme.outlineVariant)),
                  ),
                  child: TextField(
                    onChanged: (v) => setState(() => _search = v),
                    textAlign: TextAlign.right,
                    style: TextStyle(
                        fontFamily: NoorFonts.sans,
                        color: theme.colorScheme.onSurface),
                    decoration: InputDecoration(
                      hintText: 'ابحث عن قارئ...',
                      hintStyle: TextStyle(
                          fontFamily: NoorFonts.sans,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.5)),
                      prefixIcon: Icon(Icons.search,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.5)),
                      filled: true,
                      fillColor: theme.colorScheme.secondary,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                              color: theme.colorScheme.outlineVariant)),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                              color: theme.colorScheme.outlineVariant)),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                              color: theme.colorScheme.primary)),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 16),
                    ),
                  ),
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
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.error
                                        .withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.wifi_off,
                                      size: 32,
                                      color: theme.colorScheme.error),
                                ),
                                const SizedBox(height: 16),
                                Text('لا يوجد اتصال بالإنترنت',
                                    style: TextStyle(
                                        fontFamily: NoorFonts.sans,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18,
                                        color:
                                            theme.colorScheme.onSurface)),
                                const SizedBox(height: 4),
                                Text('تحقق من اتصالك وأعد تحميل الصفحة',
                                    style: TextStyle(
                                        fontFamily: NoorFonts.sans,
                                        fontSize: 14,
                                        color: theme.colorScheme.onSurface
                                            .withValues(alpha: 0.6))),
                              ],
                            )
                          : ListView(
                              padding: const EdgeInsets.all(16),
                              children: [
                                if (favSurahsList.isNotEmpty &&
                                    _search.trim().isEmpty) ...[
                                  _sectionLabel(
                                      theme,
                                      Icons.favorite,
                                      'السور المفضلة',
                                      '(${favSurahsList.length})',
                                      const Color(0xFFEF4444)),
                                  const SizedBox(height: 8),
                                  for (final fs in favSurahsList) ...[
                                    Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEF4444)
                                            .withValues(alpha: 0.05),
                                        borderRadius:
                                            BorderRadius.circular(16),
                                        border: Border.all(
                                            color: const Color(0xFFEF4444)
                                                .withValues(alpha: 0.2)),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: GestureDetector(
                                              onTap: () {
                                                _selectReciter(
                                                    int.tryParse(fs
                                                            .reciterId) ??
                                                        0,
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
                                                    decoration:
                                                        BoxDecoration(
                                                      color: const Color(
                                                              0xFFEF4444)
                                                          .withValues(
                                                              alpha: 0.1),
                                                      shape:
                                                          BoxShape.circle,
                                                    ),
                                                    alignment:
                                                        Alignment.center,
                                                    child: Text(
                                                        '${fs.surahNum}',
                                                        style: const TextStyle(
                                                            fontFamily:
                                                                NoorFonts
                                                                    .sans,
                                                            fontWeight:
                                                                FontWeight
                                                                    .bold,
                                                            fontSize: 14,
                                                            color: Color(
                                                                0xFFEF4444))),
                                                  ),
                                                  const SizedBox(
                                                      width: 12),
                                                  Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(fs.surahName,
                                                          style: TextStyle(
                                                              fontFamily:
                                                                  NoorFonts
                                                                      .serif,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              color: theme
                                                                  .colorScheme
                                                                  .onSurface)),
                                                      Text(
                                                          fs.reciterName,
                                                          style: TextStyle(
                                                              fontFamily:
                                                                  NoorFonts
                                                                      .sans,
                                                              fontSize:
                                                                  12,
                                                              color: theme
                                                                  .colorScheme
                                                                  .onSurface
                                                                  .withValues(
                                                                      alpha:
                                                                          0.6))),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            onPressed: () {
                                              setState(() => _favSurahs
                                                  .remove(fs.surahNum));
                                              _saveFavSurahs();
                                            },
                                            icon: const Icon(
                                                Icons.favorite,
                                                color:
                                                    Color(0xFFEF4444)),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                  const SizedBox(height: 8),
                                ],
                                if (favsList.isNotEmpty &&
                                    _search.trim().isEmpty) ...[
                                  _sectionLabel(
                                      theme,
                                      Icons.star,
                                      'القراء المفضلين',
                                      '(${favsList.length})',
                                      theme.colorScheme.primary),
                                  const SizedBox(height: 8),
                                  for (final fav in favsList) ...[
                                    _reciterRow(
                                      theme,
                                      name: fav.name,
                                      subtitle: fav.moshafName,
                                      fav: true,
                                      onFav: () {
                                        setState(() =>
                                            _favs.remove(fav.key));
                                        _saveFavs();
                                      },
                                      onTap: () => _selectReciter(
                                          int.tryParse(fav.reciterId) ??
                                              0,
                                          fav.name,
                                          fav.server,
                                          fav.moshafName),
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                  Padding(
                                    padding:
                                        const EdgeInsets.fromLTRB(
                                            4, 8, 4, 8),
                                    child: Text('كل القراء',
                                        style: TextStyle(
                                            fontFamily: NoorFonts.sans,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                            color: theme
                                                .colorScheme.onSurface
                                                .withValues(
                                                    alpha: 0.6))),
                                  ),
                                ],
                                for (final r in filtered)
                                  for (var mi = 0;
                                      mi < r.moshaf.length;
                                      mi++) ...[
                                    _reciterRow(
                                      theme,
                                      name: r.name,
                                      subtitle: r.moshaf[mi].name,
                                      fav: _isFav(r.id, mi),
                                      onFav: () =>
                                          _toggleFav(r, r.moshaf[mi], mi),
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
        border: Border.all(
            color: fav
                ? theme.colorScheme.primary.withValues(alpha: 0.2)
                : theme.colorScheme.outlineVariant),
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
          Icon(Icons.chevron_left,
              color:
                  theme.colorScheme.onSurface.withValues(alpha: 0.5)),
        ],
      ),
    );
  }

  Widget _buildSurahs(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 512),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    border: Border(
                        bottom: BorderSide(
                            color: theme.colorScheme.outlineVariant)),
                  ),
                  child: Row(
                    children: [
                      _headerBtn(theme, Icons.arrow_back,
                          () => setState(() => _phase = _Phase.reciters)),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_selName,
                                style: TextStyle(
                                    fontFamily: NoorFonts.sans,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                    height: 1.2,
                                    color: theme.colorScheme.onSurface)),
                            Text(_selMoshafName,
                                style: TextStyle(
                                    fontFamily: NoorFonts.sans,
                                    fontSize: 12,
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.6))),
                          ],
                        ),
                      ),
                    ],
                  ),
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
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: playingThis
                                    ? theme.colorScheme.primary
                                        .withValues(alpha: 0.1)
                                    : theme.colorScheme.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                    color: playingThis
                                        ? theme.colorScheme.primary
                                            .withValues(alpha: 0.3)
                                        : theme
                                            .colorScheme.outlineVariant),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.primary
                                          .withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text('$num',
                                        style: TextStyle(
                                            fontFamily: NoorFonts.sans,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                            color: theme
                                                .colorScheme.primary)),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(kSurahs[num - 1].name,
                                            style: TextStyle(
                                                fontFamily:
                                                    NoorFonts.serif,
                                                fontWeight:
                                                    FontWeight.bold,
                                                color: theme.colorScheme
                                                    .onSurface)),
                                        Text(
                                            '${kSurahs[num - 1].ayahs} آية',
                                            style: TextStyle(
                                                fontFamily:
                                                    NoorFonts.sans,
                                                fontSize: 12,
                                                color: theme
                                                    .colorScheme
                                                    .onSurface
                                                    .withValues(
                                                        alpha: 0.6))),
                                      ],
                                    ),
                                  ),
                                  if (playingThis && _isPlaying)
                                    const _PlayingBars(),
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
    final playerTextMain =
        isDark ? const Color(0xFFE8D9B8) : const Color(0xFF2D1F08);
    final playerTextSub = isDark
        ? const Color(0xFFC19A6B).withValues(alpha: 0.7)
        : const Color(0xFF78501E).withValues(alpha: 0.85);
    final playerTextTime = isDark
        ? const Color(0xFFC19A6B).withValues(alpha: 0.5)
        : const Color(0xFF78501E).withValues(alpha: 0.55);
    final playerBtn = const Color(0xFFC19A6B)
        .withValues(alpha: isDark ? 0.12 : 0.2);
    final playerBtnBorder =
        const Color(0xFFC19A6B).withValues(alpha: isDark ? 0.2 : 0.35);
    final playerTrack = const Color(0xFFC19A6B)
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
                ? const [
                    Color(0xFF0D0B07),
                    Color(0xFF1A1308),
                    Color(0xFF0D0B07)
                  ]
                : const [
                    Color(0xFFF5EDE0),
                    Color(0xFFEDE0CC),
                    Color(0xFFF5EDE0)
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
                            const Icon(Icons.arrow_back,
                                size: 20, color: Color(0xFFC19A6B)),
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
                            const Icon(Icons.close,
                                size: 20, color: Color(0xFFC19A6B)), () async {
                          await _player.stop();
                          if (mounted) {
                            setState(() {
                              _surahNum = null;
                              _isPlaying = false;
                              _phase = _Phase.reciters;
                            });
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
                                  color: const Color(0xFFC19A6B)
                                      .withValues(
                                          alpha: isDark ? 0.35 : 0.25),
                                  blurRadius: 50,
                                  offset: const Offset(0, 8)),
                            ],
                            border: Border.all(
                                color: const Color(0xFFC19A6B)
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
                                        ? const Color(0xFFEF4444)
                                        : const Color(0xFFC19A6B)),
                                _toggleFavSurah,
                                size: 42,
                              ),
                            const SizedBox(width: 12),
                            playerBtnW(
                              _downloading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child:
                                          CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Color(
                                                  0xFFC19A6B)))
                                  : const Icon(Icons.download,
                                      size: 20,
                                      color: Color(0xFFC19A6B)),
                              _downloading ? null : _download,
                              size: 42,
                            ),
                          ],
                        ),
                        if (_downloading && _downloadProgress > 0)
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
                                    value:
                                        _downloadProgress / 100,
                                    minHeight: 6,
                                    backgroundColor: playerTrack,
                                    valueColor:
                                        const AlwaysStoppedAnimation(
                                            Color(0xFFC19A6B)),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                    _downloadProgress < 100
                                        ? 'جاري التحميل $_downloadProgress%...'
                                        : 'اكتمل التحميل ✓',
                                    style: TextStyle(
                                        fontFamily: NoorFonts.sans,
                                        fontSize: 12,
                                        color: playerTextTime)),
                              ],
                            ),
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
                                _player.seek(Duration(
                                    milliseconds:
                                        (_duration.inMilliseconds *
                                                frac)
                                            .round()));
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
                                                const LinearGradient(
                                                    colors: [
                                                  Color(
                                                      0xFFC19A6B),
                                                  Color(
                                                      0xFF8A6A3A)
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
                              const Icon(Icons.skip_next,
                                  size: 24,
                                  color: Color(0xFFC19A6B)),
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
                                  gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Color(0xFFC19A6B),
                                        Color(0xFF7A5020)
                                      ]),
                                  boxShadow: [
                                    BoxShadow(
                                        color: const Color(
                                                0xFFC19A6B)
                                            .withValues(
                                                alpha: 0.4),
                                        blurRadius: 30),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: _isLoadingAudio
                                    ? const SizedBox(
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
                              const Icon(Icons.skip_previous,
                                  size: 24,
                                  color: Color(0xFFC19A6B)),
                              _surahNum != null &&
                                      _surahNum! < 114
                                  ? () => _play(_surahNum! + 1)
                                  : null,
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        GestureDetector(
                          onTap: () => setState(
                              () => _autoPlay = !_autoPlay),
                          child: Container(
                            padding:
                                const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8),
                            decoration: BoxDecoration(
                              color: _autoPlay
                                  ? const Color(0xFFC19A6B)
                                      .withValues(alpha: 0.18)
                                  : playerBtn,
                              borderRadius:
                                  BorderRadius.circular(999),
                              border: Border.all(
                                  color: _autoPlay
                                      ? const Color(0xFFC19A6B)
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
                                        ? const Color(
                                            0xFFC19A6B)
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
                                            ? const Color(
                                                0xFFC19A6B)
                                            : playerTextTime)),
                                const SizedBox(width: 8),
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _autoPlay
                                        ? const Color(
                                            0xFFC19A6B)
                                        : Colors.transparent,
                                    boxShadow: _autoPlay
                                        ? [
                                            BoxShadow(
                                                color: const Color(
                                                        0xFFC19A6B)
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
