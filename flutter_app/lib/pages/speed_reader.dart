import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme.dart';
import '../ui_kit.dart';
import '../quran_meta.dart';
import 'quran.dart' show stripBasmala;

/// قارئ التدبر الذكي — port of SpeedReader.tsx (word-by-word reading).

const _kTotalQuranWords = 77430;

class _WordItem {
  final String word;
  final int ayah, globalIndex;
  const _WordItem(this.word, this.ayah, this.globalIndex);
}

String _fmtTime(double mins) {
  if (mins.isNaN || mins < 0) return '—';
  final h = (mins / 60).floor();
  final m = (mins % 60).floor();
  if (h > 0) return '${h}س ${m}د';
  return '$m دقيقة';
}


/// 1 آية, 2 آيتان, 3..10 آيات, 11+ آية
String _ayahWord(int n) {
  if (n == 1) return 'آية';
  if (n == 2) return 'آيتان';
  if (n >= 3 && n <= 10) return 'آيات';
  return 'آية';
}

class SpeedReaderPage extends StatefulWidget {
  /// Demo/screenshot helper: open this surah directly in read phase.
  final int? initialSurah;
  const SpeedReaderPage({super.key, this.initialSurah});

  @override
  State<SpeedReaderPage> createState() => _SpeedReaderPageState();
}

class _SpeedReaderPageState extends State<SpeedReaderPage> {
  int _selectedSurah = 1;
  String _phase = 'select'; // select | read
  List<_WordItem> _words = [];
  int _wordIndex = 0;
  int _wpm = 60;
  bool _isPlaying = false;
  Timer? _timer;

  ({int surah, int wordIndex, String surahName})? _savedProgress;

  static List<Map<String, String>>? _quranCache;

  @override
  void initState() {
    super.initState();
    final s = widget.initialSurah;
    _loadSaved();
    if (s != null) {
      _selectedSurah = s;
      _phase = 'read';
      _buildWords(s);
    }
  }

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('speed_reader_progress');
    if (raw != null && mounted) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        setState(() => _savedProgress = (
              surah: j['surah'] as int,
              wordIndex: j['wordIndex'] as int,
              surahName: j['surahName'] as String,
            ));
      } catch (_) {}
    }
  }

  Future<void> _saveBookmark() async {
    final prefs = await SharedPreferences.getInstance();
    final v = (
      surah: _selectedSurah,
      wordIndex: _wordIndex,
      surahName: kSurahs[_selectedSurah - 1].name,
    );
    await prefs.setString(
        'speed_reader_progress',
        jsonEncode({
          'surah': v.surah,
          'wordIndex': v.wordIndex,
          'surahName': v.surahName,
        }));
    setState(() => _savedProgress = v);
  }

  Future<void> _buildWords(int surah) async {
    _quranCache ??= await rootBundle
        .loadString('assets/data/quran-uthmani-full.json')
        .then((raw) => (jsonDecode(raw) as List)
            .map((v) => {
                  'key': v['verse_key'] as String,
                  'text': (v['text_uthmani'] as String)
                      .replaceAll('﻿', ''),
                })
            .toList());
    final arr = <_WordItem>[];
    var gIdx = 0;
    final prefix = '$surah:';
    for (final v in _quranCache!) {
      final key = v['key']!;
      if (!key.startsWith(prefix)) continue;
      final ayahNum = int.parse(key.split(':')[1]);
      var text = v['text']!;
      if (ayahNum == 1 && surah != 1 && surah != 9) {
        text = stripBasmala(text).trim();
      }
      for (final w in text.split(RegExp(r'\s+'))) {
        if (w.isEmpty) continue;
        arr.add(_WordItem(w, ayahNum, gIdx++));
      }
    }
    if (!mounted) return;
    setState(() {
      _words = arr;
      _wordIndex = 0;
      _isPlaying = false;
    });
  }

  void _startTimer() {
    _timer?.cancel();
    final ms = (60000 / _wpm).round();
    _timer = Timer.periodic(Duration(milliseconds: ms), (_) {
      if (!mounted) return;
      setState(() {
        if (_wordIndex >= _words.length - 1) {
          _timer?.cancel();
          _isPlaying = false;
        } else {
          _wordIndex++;
        }
      });
    });
  }

  void _setPlaying(bool p) {
    setState(() => _isPlaying = p);
    if (p) {
      _startTimer();
    } else {
      _timer?.cancel();
    }
  }

  void _setWpm(int v) {
    setState(() => _wpm = v);
    if (_isPlaying) _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final pageBg = dark ?  NoorColors.bgC :  NoorColors.bg;
    final headerBg =
        dark ? NoorColors.bgB :  NoorColors.bg;
    final headerBorder =  NoorColors.accent
        .withValues(alpha: dark ? 0.15 : 0.3);
    final text =
        dark ?  NoorColors.mutedFg : NoorColors.fg;
    // The ayah count is small secondary text; at 0.8 alpha on the pale themes
    // it fell under 4.5:1, so light themes take the muted ink at full strength.
    final textSec = dark
        ?  NoorColors.mutedFg.withValues(alpha: 0.4)
        : NoorColors.mutedFg;
    final btnBg =
         NoorColors.accent.withValues(alpha: dark ? 0.1 : 0.12);
    final btnBorder =  NoorColors.accent
        .withValues(alpha: dark ? 0.2 : 0.35);

    if (_phase == 'select') {
      return Scaffold(
        backgroundColor: noorPhotoBg(pageBg),
        body: SafeArea(
          child: Column(
            children: [
              NoorHero(
                title: 'قارئ التدبر الذكي',
                subtitle: 'قراءة كلمة بكلمة مع التدبر',
                icon: Icons.auto_stories_rounded,
                onBack: () => Navigator.of(context).maybePop(),
              ),
              if (_savedProgress != null)
                GestureDetector(
                  onTap: () {
                    final sp = _savedProgress!;
                    setState(() {
                      _selectedSurah = sp.surah;
                      _phase = 'read';
                    });
                    _buildWords(sp.surah).then((_) {
                      if (mounted) {
                        setState(() => _wordIndex = sp.wordIndex
                            .clamp(0, _words.length - 1));
                      }
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color:  NoorColors.accent
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color:  NoorColors.accent
                              .withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      children: [
                         Icon(Icons.bookmark,
                            size: 20, color: NoorColors.accent),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                             Text('متابعة من آخر توقف',
                                style: TextStyle(
                                    fontFamily: NoorFonts.sans,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: NoorColors.accent)),
                            Text(
                                'سورة ${_savedProgress!.surahName} - الكلمة ${arNum(_savedProgress!.wordIndex + 1)}',
                                style: TextStyle(
                                    fontFamily: NoorFonts.sans,
                                    fontSize: 12,
                                    color: textSec)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                     Text('اختر سورة للبدء:',
                        style: TextStyle(
                            fontFamily: NoorFonts.sans,
                            fontSize: 14,
                            color: NoorColors.accentSoft)),
                    const SizedBox(height: 12),
                    for (var num = 1; num <= 114; num++) ...[
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedSurah = num;
                            _phase = 'read';
                          });
                          _buildWords(num);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: noorCardDeco().copyWith(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: _selectedSurah == num
                                    ?  NoorColors.accentSoft
                                    :  NoorColors.accent
                                        .withValues(alpha: 0.25)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color:  NoorColors.accent
                                      .withValues(alpha: 0.2),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Text(arNum(num),
                                    style:  TextStyle(
                                        fontFamily: NoorFonts.sans,
                                        fontSize: 12,
                                        fontWeight:
                                            FontWeight.bold,
                                        color:
                                            NoorColors.accent)),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Text(kSurahs[num - 1].name,
                                    style: TextStyle(
                                        fontFamily: NoorFonts.serif,
                                        fontWeight: FontWeight.bold,
                                        color: text)),
                              ),
                              Text(
                                  '${arNum(kSurahs[num - 1].ayahs)} ${_ayahWord(kSurahs[num - 1].ayahs)}',
                                  style: TextStyle(
                                      fontFamily: NoorFonts.sans,
                                      fontSize: 11.5,
                                      color: textSec)),
                            ],
                          ),
                        ),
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
      );
    }

    // ── Reading phase ──
    final currentWord =
        _words.isNotEmpty && _wordIndex < _words.length
            ? _words[_wordIndex]
            : null;
    final prevWord = _wordIndex > 0 && _wordIndex <= _words.length
        ? _words[_wordIndex - 1]
        : null;
    final nextWord = _wordIndex + 1 < _words.length
        ? _words[_wordIndex + 1]
        : null;
    final wordsRemaining = _words.length - _wordIndex;
    final minsToFinishSurah =
        _wpm > 0 ? wordsRemaining / _wpm : double.nan;
    final minsToFinishQuran =
        _wpm > 0 ? (_kTotalQuranWords - _wordIndex) / _wpm : double.nan;
    final bookmarked = _savedProgress != null &&
        _savedProgress!.surah == _selectedSurah &&
        _savedProgress!.wordIndex == _wordIndex;

    return Scaffold(
      backgroundColor: noorPhotoBg(pageBg),
      body: SafeArea(
        child: Column(
          children: [
            NoorHero(
              title: 'سورة ${kSurahs[_selectedSurah - 1].name}',
              subtitle: 'آية ${arNum(currentWord?.ayah ?? 1)}',
              icon: Icons.auto_stories_rounded,
              onBack: () {
                _setPlaying(false);
                setState(() => _phase = 'select');
              },
              trailing: GestureDetector(
                onTap: _saveBookmark,
                child: Icon(
                    bookmarked ? Icons.bookmark : Icons.bookmark_border,
                    size: 24,
                    color:  NoorColors.accentSoft),
              ),
            ),
            // Word display
            Expanded(
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                decoration: noorCardDeco(active: true, radius: 28),
                child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    height: 64,
                    child: Opacity(
                      opacity: 0.45,
                      child: Text(prevWord?.word ?? '',
                          style: TextStyle(
                              fontFamily: NoorFonts.serif,
                              fontSize: 24,
                              color:  NoorColors.fg)),
                    ),
                  ),
                  SizedBox(
                    height: 160,
                    child: Center(
                      child: currentWord != null
                          ? Text(currentWord.word,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: NoorFonts.quran,
                                fontSize: 60,
                                height: 1.2,
                                color:  NoorColors.accentSoft,
                                shadows: dark || true
                                    ?  [
                                        Shadow(
                                            color:
                                                NoorColors.accent.withValues(alpha: 0.6),
                                            blurRadius: 40),
                                        Shadow(
                                            color:
                                                NoorColors.accent.withValues(alpha: 0.3),
                                            blurRadius: 80),
                                      ]
                                    :  [
                                        Shadow(
                                            color:
                                                NoorColors.accent.withValues(alpha: 0.3),
                                            blurRadius: 20),
                                      ],
                              ))
                          : Text('جاري التحميل...',
                              style: TextStyle(
                                  fontFamily: NoorFonts.sans,
                                  fontSize: 24,
                                  color: textSec)),
                    ),
                  ),
                  SizedBox(
                    height: 64,
                    child: Opacity(
                      opacity: 0.45,
                      child: Text(nextWord?.word ?? '',
                          style: TextStyle(
                              fontFamily: NoorFonts.serif,
                              fontSize: 24,
                              color:  NoorColors.fg)),
                    ),
                  ),
                ],
              ),
              ),
            ),
            // Status bar
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12),
              decoration:  BoxDecoration(
                color: NoorColors.bgA,
                border: Border(top: BorderSide(color: NoorColors.accentSoft.withValues(alpha: 0.25))),
              ),
              child: Row(
                children: [
                  _stat('الكلمة',
                      '\u202D${_wordIndex + 1} / ${_words.length}\u202C',  NoorColors.fg,  NoorColors.accent),
                  _stat('باقي للسورة', _fmtTime(minsToFinishSurah),
                       NoorColors.accentSoft,  NoorColors.accent),
                  _stat('باقي للختمة', _fmtTime(minsToFinishQuran),
                       NoorColors.fg,  NoorColors.accent),
                ],
              ),
            ),
            // Progress bar
            SizedBox(
              height: 6,
              child: Stack(
                children: [
                  Container(
                      color:  NoorColors.accent
                          .withValues(alpha: dark ? 0.1 : 0.15)),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FractionallySizedBox(
                      widthFactor: _words.isEmpty
                          ? 0
                          : (_wordIndex / _words.length)
                              .clamp(0.0, 1.0),
                      child: Container(
                        decoration:  BoxDecoration(
                          gradient: LinearGradient(colors: [
                            NoorColors.accent,
                            NoorColors.accentDeep
                          ]),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // WPM slider + controls
            Container(
              color:  NoorColors.bgA,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text('20',
                          style: TextStyle(
                              fontFamily: NoorFonts.sans,
                              fontSize: 12,
                              color:  NoorColors.accent)),
                      Expanded(
                        child: Slider(
                          value: _wpm.toDouble(),
                          min: 20,
                          max: 500,
                          divisions: 48,
                          activeColor:  NoorColors.accent,
                          onChanged: (v) => _setWpm(v.round()),
                        ),
                      ),
                      Text('500',
                          style: TextStyle(
                              fontFamily: NoorFonts.sans,
                              fontSize: 12,
                              color:  NoorColors.accent)),
                    ],
                  ),
                  Text('$_wpm كلمة/دقيقة',
                      style:  TextStyle(
                          fontFamily: NoorFonts.sans,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: NoorColors.accent)),
                ],
              ),
            ),
            Container(
              color:  NoorColors.bgA,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _circleBtn(btnBg, btnBorder, Icons.first_page, () {
                    setState(() => _wordIndex = 0);
                    if (_isPlaying) _startTimer();
                  }, size: 44),
                  const SizedBox(width: 16),
                  Opacity(
                    opacity: _wordIndex == 0 ? 0.4 : 1,
                    child: _circleBtn(
                        btnBg,
                        btnBorder,
                        Icons.skip_previous,
                        _wordIndex == 0
                            ? null
                            : () => setState(() => _wordIndex--),
                        size: 44),
                  ),
                  const SizedBox(width: 16),
                  GestureDetector(
                    onTap: () => _setPlaying(!_isPlaying),
                    child: Container(
                      width: 64,
                      height: 64,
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
                              color:  NoorColors.accent
                                  .withValues(alpha: 0.4),
                              blurRadius: 20,
                              offset: const Offset(0, 4)),
                        ],
                      ),
                      child: Icon(
                          _isPlaying
                              ? Icons.pause
                              : Icons.play_arrow,
                          size: 28,
                          color: NoorColors.bgB),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Opacity(
                    opacity:
                        _wordIndex >= _words.length - 1 ? 0.4 : 1,
                    child: _circleBtn(
                        btnBg,
                        btnBorder,
                        Icons.skip_next,
                        _wordIndex >= _words.length - 1
                            ? null
                            : () => setState(() => _wordIndex++),
                        size: 44),
                  ),
                  const SizedBox(width: 16),
                  _circleBtn(btnBg, btnBorder, Icons.last_page, () {
                    setState(() =>
                        _wordIndex = _words.isEmpty
                            ? 0
                            : _words.length - 1);
                    _setPlaying(false);
                  }, size: 44),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value, Color valueColor,
      Color labelColor) {
    return Expanded(
      child: Column(
        children: [
          Text(label,
              style: TextStyle(
                  fontFamily: NoorFonts.sans,
                  fontSize: 12,
                  color: labelColor)),
          Text(value,
              style: TextStyle(
                  fontFamily: NoorFonts.sans,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: valueColor)),
        ],
      ),
    );
  }

  Widget _circleBtn(Color bg, Color border, IconData icon,
      VoidCallback? onTap,
      {double size = 36}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            border: Border.all(color: border)),
        child: Icon(icon, size: 20, color:  NoorColors.accent),
      ),
    );
  }
}
