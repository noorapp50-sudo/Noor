import 'dart:convert';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme.dart';

/// اختبار الحفظ — port of HifzTest.tsx: fill-in-the-blank verse memorization
/// tests with per-ayah audio, reciter picker and stored ratings.

class _Reciter {
  final String id, name, baseUrl;
  const _Reciter(this.id, this.name, this.baseUrl);
}

const _reciters = [
  _Reciter('alafasy', 'مشاري العفاسي', 'https://www.everyayah.com/data/Alafasy_64kbps/'),
  _Reciter('husary', 'محمود خليل الحصري', 'https://www.everyayah.com/data/Husary_64kbps/'),
  _Reciter('minshawi', 'محمد صديق المنشاوي', 'https://www.everyayah.com/data/Minshawy_Murattal_128kbps/'),
  _Reciter('basit', 'عبد الباسط عبد الصمد', 'https://www.everyayah.com/data/Abdul_Basit_Murattal_64kbps/'),
  _Reciter('maher', 'ماهر المعيقلي', 'https://www.everyayah.com/data/Maher_AlMuaiqly_64kbps/'),
  _Reciter('shuraym', 'سعود الشريم', 'https://www.everyayah.com/data/Saood_ash-Shuraym_64kbps/'),
  _Reciter('dussary', 'ياسر الدوسري', 'https://www.everyayah.com/data/Yasser_Ad-Dussary_128kbps/'),
  _Reciter('banna', 'محمود علي البنا', 'https://www.everyayah.com/data/Mahmoud_Ali_Al_Banna_32kbps/'),
  _Reciter('hudhaify', 'علي الحذيفي', 'https://www.everyayah.com/data/Hudhaify_64kbps/'),
  _Reciter('akhdar', 'إبراهيم الأخضر', 'https://www.everyayah.com/data/Ibrahim_Akhdar_32kbps/'),
  _Reciter('ajmy', 'أحمد بن علي العجمي', 'https://www.everyayah.com/data/ahmed_ibn_ali_al_ajamy_128kbps/'),
  _Reciter('katamy', 'ناصر القطامي', 'https://www.everyayah.com/data/Nasser_Alqatami_128kbps/'),
  _Reciter('shaatree', 'أبو بكر الشاطري', 'https://www.everyayah.com/data/Abu_Bakr_Ash-Shaatree_64kbps/'),
  _Reciter('basfar', 'عبد الله بصفر', 'https://www.everyayah.com/data/Abdullah_Basfar_64kbps/'),
];

const _kReciterKey = 'noor_hifz_reciter_id';

const _stopWords = {
  'في', 'من', 'على', 'إلى', 'عن', 'مع', 'أن', 'إن', 'لا', 'ما', 'كل',
  'قد', 'لم', 'لن', 'بل', 'ثم', 'أو', 'هو', 'هي', 'هم', 'هن', 'هذا',
  'هذه', 'هؤلاء', 'ذلك', 'تلك', 'أولئك', 'هنا', 'هناك', 'به', 'بها',
  'لهم', 'لها', 'له', 'بهم', 'فيه', 'فيها', 'فيهم', 'منه',
  'منها', 'منهم', 'عليه', 'عليها', 'عليهم', 'إله', 'وما', 'فما',
  'ولا', 'وإن', 'وأن', 'فإن', 'فأن', 'لما', 'كما', 'إذ', 'إذا',
};

final _diacriticsRe = RegExp(
    '[\\u064B-\\u065F\\u0610-\\u061A\\u06D6-\\u06DC\\u06DF-\\u06E4\\u06E7\\u06E8\\u06EA-\\u06ED\\u0670\\u0671]');

String _stripDiacritics(String w) => w.replaceAll(_diacriticsRe, '');

List<T> _shuffle<T>(List<T> arr) {
  final a = [...arr];
  final rnd = Random();
  for (var i = a.length - 1; i > 0; i--) {
    final j = rnd.nextInt(i + 1);
    final t = a[i];
    a[i] = a[j];
    a[j] = t;
  }
  return a;
}

String _audioUrl(int surah, int verse, String baseUrl) {
  final s = surah.toString().padLeft(3, '0');
  final v = verse.toString().padLeft(3, '0');
  return '$baseUrl$s$v.mp3';
}

class _Verse {
  final String key, text;
  const _Verse(this.key, this.text);
}

class _Question {
  final String verseKey, verseText, blankWord, audioUrl;
  final int surahNum, verseNum, wordIndex, correctIndex;
  final List<String> allWords, choices;
  const _Question({
    required this.verseKey,
    required this.surahNum,
    required this.verseNum,
    required this.verseText,
    required this.blankWord,
    required this.wordIndex,
    required this.allWords,
    required this.choices,
    required this.correctIndex,
    required this.audioUrl,
  });
}

int _distractorScore(String candidate, String target) {
  if (candidate.isEmpty || target.isEmpty) return 0;
  final lenDiff = (candidate.length - target.length).abs();
  final lenScore = max(0, 35 - lenDiff * 8);
  final targetChars = target.split('').toSet();
  var overlap = 0;
  for (final ch in candidate.split('')) {
    if (targetChars.contains(ch)) overlap++;
  }
  final overlapScore = ((overlap / max(target.length, 1)) * 35).round();
  var prefixMatch = 0;
  for (var i = 0; i < min(3, min(candidate.length, target.length)); i++) {
    if (candidate[i] == target[i]) {
      prefixMatch++;
    } else {
      break;
    }
  }
  var suffixMatch = 0;
  for (var i = 1; i <= min(3, min(candidate.length, target.length)); i++) {
    if (candidate[candidate.length - i] == target[target.length - i]) {
      suffixMatch++;
    } else {
      break;
    }
  }
  return lenScore + overlapScore + prefixMatch * 5 + suffixMatch * 5;
}

List<String> _buildWordPool(List<_Verse> surahVerses, String excludeWord) {
  final strippedExclude = _stripDiacritics(excludeWord);
  final seen = <String>{};
  final pool = <MapEntry<String, int>>[];
  for (final v in surahVerses) {
    for (final w in v.text.split(RegExp(r'\s+'))) {
      final stripped = _stripDiacritics(w);
      if (stripped == strippedExclude ||
          seen.contains(stripped) ||
          stripped.length < 3 ||
          _stopWords.contains(stripped) ||
          _stopWords.contains(w)) {
        continue;
      }
      seen.add(stripped);
      pool.add(MapEntry(w, _distractorScore(stripped, strippedExclude)));
    }
  }
  pool.sort((a, b) => b.value.compareTo(a.value));
  return pool.map((e) => e.key).toList();
}

_Question _buildQuestion(
    _Verse verse, List<_Verse> surahVerses, String baseUrl) {
  final parts = verse.key.split(':');
  final surahNum = int.parse(parts[0]);
  final verseNum = int.parse(parts[1]);
  final words =
      verse.text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

  final candidates = <int>[];
  for (var i = 0; i < words.length; i++) {
    final stripped = _stripDiacritics(words[i]);
    if (stripped.length >= 3 &&
        !_stopWords.contains(stripped) &&
        !_stopWords.contains(words[i])) {
      candidates.add(i);
    }
  }
  final rnd = Random();
  final pool2 = candidates.isNotEmpty
      ? candidates
      : [for (var i = 0; i < words.length; i++) if (words[i].length > 2) i];

  int chosenIdx;
  if (pool2.isEmpty) {
    chosenIdx = words.length ~/ 2;
  } else {
    final midStart = (pool2.length * 0.2).floor();
    final midEnd = (pool2.length * 0.8).floor();
    final midPool = pool2.sublist(midStart, min(midEnd + 1, pool2.length));
    final selectedPool = midPool.isNotEmpty ? midPool : pool2;
    chosenIdx = selectedPool[rnd.nextInt(selectedPool.length)];
  }

  final blankWord = words[chosenIdx];
  final wordPool = _buildWordPool(surahVerses, blankWord);
  final distractors = <String>[];
  for (final candidate in wordPool) {
    if (distractors.length >= 2) break;
    final strippedCandidate = _stripDiacritics(candidate);
    final tooSimilar = distractors.any((chosen) =>
        _distractorScore(strippedCandidate, _stripDiacritics(chosen)) > 70);
    if (!tooSimilar) distractors.add(candidate);
  }
  if (distractors.length < 2) {
    for (final w in _shuffle(words)) {
      if (distractors.length >= 2) break;
      if (_stripDiacritics(w) != _stripDiacritics(blankWord) &&
          !distractors.any(
              (d) => _stripDiacritics(d) == _stripDiacritics(w))) {
        distractors.add(w);
      }
    }
  }
  if (distractors.length < 2) distractors.add('...');

  final choices = _shuffle([blankWord, ...distractors.take(2)]);
  return _Question(
    verseKey: verse.key,
    surahNum: surahNum,
    verseNum: verseNum,
    verseText: verse.text,
    blankWord: blankWord,
    wordIndex: chosenIdx,
    allWords: words,
    choices: choices,
    correctIndex: choices.indexOf(blankWord),
    audioUrl: _audioUrl(surahNum, verseNum, baseUrl),
  );
}

/// Surah names + ayah counts (same data as the original's SURAH_INFO).
const _surahInfo = <({String name, int count})>[
  (name: 'الفاتحة', count: 7), (name: 'البقرة', count: 286),
  (name: 'آل عمران', count: 200), (name: 'النساء', count: 176),
  (name: 'المائدة', count: 120), (name: 'الأنعام', count: 165),
  (name: 'الأعراف', count: 206), (name: 'الأنفال', count: 75),
  (name: 'التوبة', count: 129), (name: 'يونس', count: 109),
  (name: 'هود', count: 123), (name: 'يوسف', count: 111),
  (name: 'الرعد', count: 43), (name: 'إبراهيم', count: 52),
  (name: 'الحجر', count: 99), (name: 'النحل', count: 128),
  (name: 'الإسراء', count: 111), (name: 'الكهف', count: 110),
  (name: 'مريم', count: 98), (name: 'طه', count: 135),
  (name: 'الأنبياء', count: 112), (name: 'الحج', count: 78),
  (name: 'المؤمنون', count: 118), (name: 'النور', count: 64),
  (name: 'الفرقان', count: 77), (name: 'الشعراء', count: 227),
  (name: 'النمل', count: 93), (name: 'القصص', count: 88),
  (name: 'العنكبوت', count: 69), (name: 'الروم', count: 60),
  (name: 'لقمان', count: 34), (name: 'السجدة', count: 30),
  (name: 'الأحزاب', count: 73), (name: 'سبأ', count: 54),
  (name: 'فاطر', count: 45), (name: 'يس', count: 83),
  (name: 'الصافات', count: 182), (name: 'ص', count: 88),
  (name: 'الزمر', count: 75), (name: 'غافر', count: 85),
  (name: 'فصلت', count: 54), (name: 'الشورى', count: 53),
  (name: 'الزخرف', count: 89), (name: 'الدخان', count: 59),
  (name: 'الجاثية', count: 37), (name: 'الأحقاف', count: 35),
  (name: 'محمد', count: 38), (name: 'الفتح', count: 29),
  (name: 'الحجرات', count: 18), (name: 'ق', count: 45),
  (name: 'الذاريات', count: 60), (name: 'الطور', count: 49),
  (name: 'النجم', count: 62), (name: 'القمر', count: 55),
  (name: 'الرحمن', count: 78), (name: 'الواقعة', count: 96),
  (name: 'الحديد', count: 29), (name: 'المجادلة', count: 22),
  (name: 'الحشر', count: 24), (name: 'الممتحنة', count: 13),
  (name: 'الصف', count: 14), (name: 'الجمعة', count: 11),
  (name: 'المنافقون', count: 11), (name: 'التغابن', count: 18),
  (name: 'الطلاق', count: 12), (name: 'التحريم', count: 12),
  (name: 'الملك', count: 30), (name: 'القلم', count: 52),
  (name: 'الحاقة', count: 52), (name: 'المعارج', count: 44),
  (name: 'نوح', count: 28), (name: 'الجن', count: 28),
  (name: 'المزمل', count: 20), (name: 'المدثر', count: 56),
  (name: 'القيامة', count: 40), (name: 'الإنسان', count: 31),
  (name: 'المرسلات', count: 50), (name: 'النبأ', count: 40),
  (name: 'النازعات', count: 46), (name: 'عبس', count: 42),
  (name: 'التكوير', count: 29), (name: 'الانفطار', count: 19),
  (name: 'المطففين', count: 36), (name: 'الانشقاق', count: 25),
  (name: 'البروج', count: 22), (name: 'الطارق', count: 17),
  (name: 'الأعلى', count: 19), (name: 'الغاشية', count: 26),
  (name: 'الفجر', count: 30), (name: 'البلد', count: 20),
  (name: 'الشمس', count: 15), (name: 'الليل', count: 21),
  (name: 'الضحى', count: 11), (name: 'الشرح', count: 8),
  (name: 'التين', count: 8), (name: 'العلق', count: 19),
  (name: 'القدر', count: 5), (name: 'البينة', count: 8),
  (name: 'الزلزلة', count: 8), (name: 'العاديات', count: 11),
  (name: 'القارعة', count: 11), (name: 'التكاثر', count: 8),
  (name: 'العصر', count: 3), (name: 'الهمزة', count: 9),
  (name: 'الفيل', count: 5), (name: 'قريش', count: 4),
  (name: 'الماعون', count: 7), (name: 'الكوثر', count: 3),
  (name: 'الكافرون', count: 6), (name: 'النصر', count: 3),
  (name: 'المسد', count: 5), (name: 'الإخلاص', count: 4),
  (name: 'الفلق', count: 5), (name: 'الناس', count: 6),
];

int _testCount(int surahNum) {
  final count = _surahInfo[surahNum - 1].count;
  if (count <= 8) return 1;
  return (count / 6).ceil();
}

(int, int) _testVerseRange(int surahNum, int testIdx) {
  final count = _surahInfo[surahNum - 1].count;
  if (count <= 8) return (1, count);
  final start = testIdx * 6 + 1;
  return (start, min(start + 5, count));
}

String _ratingLabel(int correct, int total) {
  if (correct == total) return 'ممتاز';
  if (total - correct <= 2) return 'متوسط';
  return 'ضعيف';
}

({Color bg, Color text, Color border}) _ratingColor(String? rating) {
  if (rating == 'ممتاز') {
    return (
      bg: const Color(0x2622C55E),
      text: const Color(0xFF22C55E),
      border: const Color(0x6622C55E)
    );
  }
  if (rating == 'متوسط') {
    return (
      bg: const Color(0x26EAB308),
      text: const Color(0xFFD97706),
      border: const Color(0x66EAB308)
    );
  }
  if (rating == 'ضعيف') {
    return (
      bg: const Color(0x1FEF4444),
      text: const Color(0xFFEF4444),
      border: const Color(0x59EF4444)
    );
  }
  return (
    bg: Colors.transparent,
    text: const Color(0xFFC19A6B),
    border: const Color(0x33C19A6B)
  );
}

class HifzTestPage extends StatefulWidget {
  /// Demo/screenshot helper: open directly on a screen.
  final String? demoScreen; // 'surahs' | 'tests' | 'question' | 'results'
  final int demoSurah, demoTest;
  const HifzTestPage(
      {super.key, this.demoScreen, this.demoSurah = 1, this.demoTest = 0});

  @override
  State<HifzTestPage> createState() => _HifzTestPageState();
}

class _HifzTestPageState extends State<HifzTestPage> {
  Map<String, List<_Verse>>? _quranData;
  String _loadError = '';
  bool _loading = true;

  String _screen = 'surahs';
  int _selectedSurah = 1;
  int _selectedTest = 0;

  String _reciterId = 'alafasy';
  bool _reciterPickerOpen = false;

  List<_Question> _questions = [];
  int _qIndex = 0;
  int? _selectedChoice;
  final List<bool> _answers = [];
  bool _audioPlaying = false;
  bool _audioEnded = false;
  final AudioPlayer _player = AudioPlayer();

  Map<String, String> _ratings = {};

  _Reciter get _currentReciter =>
      _reciters.firstWhere((r) => r.id == _reciterId, orElse: () => _reciters[0]);

  @override
  void initState() {
    super.initState();
    _loadAll();
    _player.onPlayerStateChanged.listen((s) {
      if (!mounted) return;
      setState(() {
        _audioPlaying = s == PlayerState.playing;
        if (s == PlayerState.completed) {
          _audioPlaying = false;
          _audioEnded = true;
        }
      });
    });
  }

  Future<void> _loadAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _reciterId = prefs.getString(_kReciterKey) ?? 'alafasy';
      final ratings = <String, String>{};
      for (final k in prefs.getKeys()) {
        if (k.startsWith('hifz_results_')) {
          final v = prefs.getString(k);
          if (v != null) ratings[k.substring('hifz_results_'.length)] = v;
        }
      }
      final raw = await rootBundle.loadString('assets/data/quran-uthmani-full.json');
      final list = json.decode(raw) as List;
      final bySurah = <String, List<_Verse>>{};
      for (final item in list) {
        final key = item['verse_key'] as String;
        final sNum = key.split(':')[0];
        bySurah.putIfAbsent(sNum, () => []).add(_Verse(key, item['text_uthmani'] as String));
      }
      if (!mounted) return;
      setState(() {
        _quranData = bySurah;
        _ratings = ratings;
        _loading = false;
      });
      _applyDemo();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = '$e';
        _loading = false;
      });
    }
  }

  void _applyDemo() {
    final ds = widget.demoScreen;
    if (ds == null) return;
    _selectedSurah = widget.demoSurah;
    _selectedTest = widget.demoTest;
    if (ds == 'tests') {
      _screen = 'tests';
    } else if (ds == 'question') {
      _startTest(_selectedSurah, _selectedTest);
    } else if (ds == 'results') {
      _startTest(_selectedSurah, _selectedTest);
      // Simulate answered test for screenshot purposes.
      for (var i = 0; i < _questions.length; i++) {
        _answers.add(i != 1);
      }
      _qIndex = _questions.length - 1;
      _selectedChoice = _questions[_qIndex].correctIndex;
      _screen = 'results';
    }
  }

  String? _storedRating(int surahNum, int testIdx) =>
      _ratings['${surahNum}_$testIdx'];

  Future<void> _saveRating(int surahNum, int testIdx, String rating) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('hifz_results_${surahNum}_$testIdx', rating);
    setState(() => _ratings['${surahNum}_$testIdx'] = rating);
  }

  void _selectReciter(String id) async {
    setState(() {
      _reciterId = id;
      _reciterPickerOpen = false;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kReciterKey, id);
  }

  void _stopAudio() {
    _player.stop();
    setState(() {
      _audioPlaying = false;
      _audioEnded = false;
    });
  }

  void _playAudio(String url) {
    _player.stop();
    setState(() {
      _audioPlaying = true;
      _audioEnded = false;
    });
    _player.play(UrlSource(url)).catchError((_) {
      if (mounted) {
        setState(() {
          _audioPlaying = false;
          _audioEnded = true;
        });
      }
    });
  }

  void _startTest(int surahNum, int testIdx) {
    final data = _quranData;
    if (data == null) return;
    final surahVerses = data['$surahNum'] ?? [];
    final (rangeStart, rangeEnd) = _testVerseRange(surahNum, testIdx);
    final testVerses = surahVerses.where((v) {
      final vNum = int.parse(v.key.split(':')[1]);
      return vNum >= rangeStart && vNum <= rangeEnd;
    }).toList();
    final qs = testVerses
        .map((v) => _buildQuestion(v, surahVerses, _currentReciter.baseUrl))
        .toList();
    setState(() {
      _questions = qs;
      _selectedSurah = surahNum;
      _selectedTest = testIdx;
      _qIndex = 0;
      _selectedChoice = null;
      _answers.clear();
      _audioPlaying = false;
      _audioEnded = false;
      _screen = 'question';
    });
  }

  void _handleAnswer(int choiceIdx) {
    if (_selectedChoice != null) return;
    _player.stop();
    final q = _questions[_qIndex];
    setState(() {
      _selectedChoice = choiceIdx;
      _answers.add(choiceIdx == q.correctIndex);
    });
    _playAudio(_audioUrl(q.surahNum, q.verseNum, _currentReciter.baseUrl));
  }

  void _handleNext() {
    _stopAudio();
    if (_qIndex + 1 >= _questions.length) {
      final total = _questions.length;
      final correct = _answers.where((a) => a).length;
      _saveRating(_selectedSurah, _selectedTest, _ratingLabel(correct, total));
      setState(() => _screen = 'results');
    } else {
      setState(() {
        _qIndex++;
        _selectedChoice = null;
        _audioPlaying = false;
        _audioEnded = false;
      });
    }
  }

  void _handleBack() {
    _stopAudio();
    if (_screen == 'tests') {
      setState(() => _screen = 'surahs');
    } else if (_screen == 'question' || _screen == 'results') {
      setState(() => _screen = 'tests');
    } else {
      Navigator.of(context).maybePop();
    }
  }

  ({int done, int total, String? best}) _surahStats(int surahNum) {
    final total = _testCount(surahNum);
    var done = 0;
    String? best;
    const order = {'ضعيف': 0, 'متوسط': 1, 'ممتاز': 2};
    for (var i = 0; i < total; i++) {
      final r = _storedRating(surahNum, i);
      if (r != null) {
        done++;
        if (best == null || (order[r] ?? 0) > (order[best] ?? 0)) best = r;
      }
    }
    return (done: done, total: total, best: best);
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final bg = dark ? const Color(0xFF0F0C07) : const Color(0xFFFDFBF0);
    final cardBg = dark ? const Color(0xFF1A1208) : Colors.white;
    final border = const Color(0xFFC19A6B)
        .withValues(alpha: dark ? 0.15 : 0.2);
    final textPrimary =
        dark ? const Color(0xFFD4B483) : const Color(0xFF3D2000);
    final textSec =
        dark ? const Color(0xFF8B6B3D) : const Color(0xFF9E7B4A);

    final headerTitle = _screen == 'surahs'
        ? 'اختبار الحفظ'
        : _screen == 'tests' || _screen == 'question'
            ? 'سورة ${_surahInfo[_selectedSurah - 1].name}'
            : 'نتيجة الاختبار';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor:
            _screen == 'question' ? const Color(0xFF160E05) : bg,
        body: SafeArea(
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                decoration: BoxDecoration(
                  color: bg,
                  border: Border(bottom: BorderSide(color: border)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: _handleBack,
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFFC19A6B)
                                  .withValues(alpha: 0.12),
                            ),
                            child: Transform.rotate(
                              angle: pi,
                              child: const Icon(Icons.chevron_left,
                                  size: 20, color: Color(0xFFC19A6B)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                headerTitle,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: NoorFonts.sans,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: textPrimary,
                                ),
                              ),
                              if (_screen == 'question')
                                Text(
                                  'سؤال ${_qIndex + 1} من ${_questions.length} • الاختبار ${_selectedTest + 1}',
                                  style: TextStyle(
                                    fontFamily: NoorFonts.sans,
                                    fontSize: 12,
                                    color: textSec,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const Icon(Icons.menu_book_outlined,
                            size: 22, color: Color(0xFFC19A6B)),
                      ],
                    ),
                    if (_screen == 'question' && _questions.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: SizedBox(
                            height: 6,
                            child: Stack(
                              children: [
                                Container(
                                  color: const Color(0xFFC19A6B)
                                      .withValues(alpha: dark ? 0.12 : 0.15),
                                ),
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  width: MediaQuery.of(context).size.width *
                                      ((_qIndex +
                                              (_selectedChoice != null
                                                  ? 1
                                                  : 0)) /
                                          _questions.length),
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(colors: [
                                      Color(0xFFC19A6B),
                                      Color(0xFF8B6340)
                                    ]),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // Body
              Expanded(
                child: _loading
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 48,
                              height: 48,
                              child: CircularProgressIndicator(
                                strokeWidth: 4,
                                color: Color(0xFFC19A6B),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text('جاري تحميل القرآن الكريم...',
                                style: TextStyle(
                                    fontFamily: NoorFonts.sans,
                                    fontSize: 14,
                                    color: textSec)),
                          ],
                        ),
                      )
                    : _loadError.isNotEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'تعذّر تحميل البيانات. تحقق من الاتصال بالإنترنت.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      fontFamily: NoorFonts.sans,
                                      fontSize: 16,
                                      color: textPrimary),
                                ),
                                const SizedBox(height: 16),
                                GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _loading = true;
                                      _loadError = '';
                                    });
                                    _loadAll();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 24, vertical: 12),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      gradient: const LinearGradient(colors: [
                                        Color(0xFF8B6340),
                                        Color(0xFFC19A6B)
                                      ]),
                                    ),
                                    child: const Text('إعادة المحاولة',
                                        style: TextStyle(
                                            fontFamily: NoorFonts.sans,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white)),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : _buildScreen(
                            dark, cardBg, border, textPrimary, textSec),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScreen(bool dark, Color cardBg, Color border, Color textPrimary,
      Color textSec) {
    switch (_screen) {
      case 'surahs':
        return _buildSurahs(dark, cardBg, border, textPrimary, textSec);
      case 'tests':
        return _buildTests(dark, cardBg, border, textPrimary, textSec);
      case 'question':
        return _buildQuestionScreen(dark, textPrimary, textSec);
      default:
        return _buildResults(dark, cardBg, border, textPrimary, textSec);
    }
  }

  Widget _buildSurahs(bool dark, Color cardBg, Color border, Color textPrimary,
      Color textSec) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Text(
          'اختر السورة التي تريد اختبار حفظها',
          textAlign: TextAlign.center,
          style:
              TextStyle(fontFamily: NoorFonts.sans, fontSize: 12, color: textSec),
        ),
        const SizedBox(height: 16),
        for (var idx = 0; idx < _surahInfo.length; idx++) ...[
          _surahTile(idx + 1, dark, cardBg, border, textPrimary, textSec),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 32),
        Container(
          height: 1,
          margin: const EdgeInsets.only(bottom: 16),
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [
              Colors.transparent,
              Color(0x4DC19A6B),
              Colors.transparent
            ]),
          ),
        ),
        Text(
          'وَلَقَدْ يَسَّرْنَا الْقُرْآنَ لِلذِّكْرِ فَهَلْ مِن مُّدَّكِرٍ',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: NoorFonts.serif,
            fontSize: 16,
            height: 2.0,
            color: dark ? const Color(0xFF8B6B3D) : const Color(0xFFB8946A),
          ),
        ),
        const SizedBox(height: 4),
        Text('القمر: 17',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: NoorFonts.sans, fontSize: 12, color: textSec)),
      ],
    );
  }

  Widget _surahTile(int surahNum, bool dark, Color cardBg, Color border,
      Color textPrimary, Color textSec) {
    final surah = _surahInfo[surahNum - 1];
    final stats = _surahStats(surahNum);
    final rColor = stats.best != null ? _ratingColor(stats.best) : null;
    return GestureDetector(
      onTap: () => setState(() {
        _selectedSurah = surahNum;
        _screen = 'tests';
      }),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFC19A6B).withValues(alpha: 0.12),
              ),
              alignment: Alignment.center,
              child: Text('$surahNum',
                  style: const TextStyle(
                      fontFamily: NoorFonts.sans,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFC19A6B))),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(surah.name,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontFamily: NoorFonts.quran,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: textPrimary)),
                      ),
                      if (stats.best != null && rColor != null) ...[
                        const SizedBox(width: 8),
                        _ratingPill(stats.best!, rColor, 12),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${surah.count} آية • ${stats.total} اختبار'
                    '${stats.done > 0 ? ' • أكملت ${stats.done} من ${stats.total}' : ''}',
                    style: TextStyle(
                        fontFamily: NoorFonts.sans,
                        fontSize: 12,
                        color: textSec),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_left,
                size: 16, color: Color(0x80C19A6B)),
          ],
        ),
      ),
    );
  }

  Widget _ratingPill(
      String label, ({Color bg, Color text, Color border}) c, double fs) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: c.bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.border),
      ),
      child: Text(label,
          style: TextStyle(
              fontFamily: NoorFonts.sans,
              fontSize: fs,
              fontWeight: FontWeight.bold,
              color: c.text)),
    );
  }

  Widget _buildTests(bool dark, Color cardBg, Color border, Color textPrimary,
      Color textSec) {
    final surah = _surahInfo[_selectedSurah - 1];
    final tests = _testCount(_selectedSurah);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border),
          ),
          child: Column(
            children: [
              Text('سورة ${surah.name}',
                  style: TextStyle(
                      fontFamily: NoorFonts.quran,
                      fontSize: 24,
                      color: textPrimary)),
              const SizedBox(height: 4),
              Text('${surah.count} آية • $tests اختبار',
                  style: TextStyle(
                      fontFamily: NoorFonts.sans,
                      fontSize: 12,
                      color: textSec)),
            ],
          ),
        ),
        for (var i = 0; i < tests; i++) ...[
          _testTile(i, dark, cardBg, border, textPrimary, textSec),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _testTile(int i, bool dark, Color cardBg, Color border,
      Color textPrimary, Color textSec) {
    final (rangeStart, rangeEnd) = _testVerseRange(_selectedSurah, i);
    final rating = _storedRating(_selectedSurah, i);
    final rColor = _ratingColor(rating);
    return GestureDetector(
      onTap: () => _startTest(_selectedSurah, i),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: rating != null ? rColor.border : border, width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('الاختبار ${i + 1}',
                        style: TextStyle(
                            fontFamily: NoorFonts.sans,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: textPrimary)),
                    if (rating != null) ...[
                      const SizedBox(width: 8),
                      _ratingPill(rating, rColor, 12),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'الآيات $rangeStart – $rangeEnd • ${rangeEnd - rangeStart + 1} سؤال'
                  '${rating != null ? ' • اضغط لإعادة الاختبار' : ''}',
                  style: TextStyle(
                      fontFamily: NoorFonts.sans,
                      fontSize: 12,
                      color: textSec),
                ),
              ],
            ),
            rating != null
                ? const Icon(Icons.rotate_left,
                    size: 18, color: Color(0xB3C19A6B))
                : Transform.rotate(
                    angle: pi,
                    child: const Icon(Icons.chevron_left,
                        size: 18, color: Color(0x80C19A6B)),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionScreen(bool dark, Color textPrimary, Color textSec) {
    if (_questions.isEmpty) return const SizedBox.shrink();
    final q = _questions[_qIndex];
    final answered = _selectedChoice != null;
    final correct = _selectedChoice == q.correctIndex;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${_surahInfo[q.surahNum - 1].name} : ${q.verseNum}',
                style: TextStyle(
                    fontFamily: NoorFonts.sans,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFC19A6B)
                        .withValues(alpha: dark ? 0.65 : 0.7)),
              ),
              Text(q.verseKey,
                  style: TextStyle(
                      fontFamily: NoorFonts.sans,
                      fontSize: 12,
                      color: const Color(0xFFC19A6B)
                          .withValues(alpha: dark ? 0.5 : 0.5))),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Verse card with linen background
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(
                  color: dark
                      ? const Color(0x38C19A6B)
                      : const Color(0x5264461E),
                  width: 1.5),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Stack(
              children: [
                Positioned.fill(child: CustomPaint(painter: _LinenPainter(dark))),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                              child: Container(
                                  height: 1,
                                  color: const Color(0xFFC19A6B)
                                      .withValues(alpha: 0.22))),
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 8),
                            child: Text('أكمل الآية الكريمة',
                                style: TextStyle(
                                    fontFamily: NoorFonts.sans,
                                    fontSize: 10,
                                    letterSpacing: 0.6,
                                    color: const Color(0xFFC19A6B)
                                        .withValues(alpha: 0.6))),
                          ),
                          Expanded(
                              child: Container(
                                  height: 1,
                                  color: const Color(0xFFC19A6B)
                                      .withValues(alpha: 0.22))),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _VerseWithBlank(
                        words: q.allWords,
                        blankIdx: q.wordIndex,
                        answered: answered,
                        correct: correct,
                        dark: dark,
                      ),
                      if (answered) ...[
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _audioPlaying
                                  ? Icons.volume_up
                                  : Icons.volume_off,
                              size: 15,
                              color: _audioPlaying
                                  ? const Color(0xFFC19A6B)
                                  : const Color(0x66C19A6B),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _audioPlaying
                                  ? _currentReciter.name
                                  : 'انتهت التلاوة',
                              style: TextStyle(
                                  fontFamily: NoorFonts.sans,
                                  fontSize: 11,
                                  color: const Color(0xFFC19A6B)
                                      .withValues(alpha: 0.55)),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                // Corner ornaments
                const Positioned(
                    top: 7, right: 10, child: _Ornament(dark: true)),
                const Positioned(
                    top: 7, left: 10, child: _Ornament(dark: true)),
                const Positioned(
                    bottom: 7, right: 10, child: _Ornament(dark: true)),
                const Positioned(
                    bottom: 7, left: 10, child: _Ornament(dark: true)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _reciterPicker(dark),
        const SizedBox(height: 16),
        // Choices
        for (var idx = 0; idx < q.choices.length; idx++) ...[
          _choiceButton(q, idx, dark),
          const SizedBox(height: 12),
        ],
        if (answered) ...[
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _handleNext,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                    colors: [Color(0xFF8B6340), Color(0xFFC19A6B)]),
              ),
              alignment: Alignment.center,
              child: Text(
                _qIndex + 1 >= _questions.length
                    ? 'عرض النتيجة'
                    : 'السؤال التالي →',
                style: const TextStyle(
                    fontFamily: NoorFonts.sans,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _reciterPicker(bool dark) {
    return Column(
      children: [
        GestureDetector(
          onTap: () =>
              setState(() => _reciterPickerOpen = !_reciterPickerOpen),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFC19A6B).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                  color: const Color(0xFFC19A6B).withValues(alpha: 0.2)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_currentReciter.name,
                    style: TextStyle(
                        fontFamily: NoorFonts.sans,
                        fontSize: 12,
                        color: const Color(0xFFC19A6B)
                            .withValues(alpha: dark ? 0.8 : 0.7))),
                const SizedBox(width: 4),
                AnimatedRotation(
                  turns: _reciterPickerOpen ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: const Icon(Icons.keyboard_arrow_down,
                      size: 12, color: Color(0xCCC19A6B)),
                ),
              ],
            ),
          ),
        ),
        if (_reciterPickerOpen)
          Container(
            width: 260,
            height: 280,
            margin: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF1E1408) : const Color(0xFFFFF8EE),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: dark
                      ? const Color(0x40C19A6B)
                      : const Color(0x3364461E)),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 32,
                    offset: Offset(0, 8))
              ],
            ),
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: _reciters.length,
              itemBuilder: (context, rIdx) {
                final r = _reciters[rIdx];
                final selected = r.id == _reciterId;
                return GestureDetector(
                  onTap: () => _selectReciter(r.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFFC19A6B).withValues(alpha: 0.13)
                          : Colors.transparent,
                      border: rIdx < _reciters.length - 1
                          ? Border(
                              bottom: BorderSide(
                                  color: const Color(0xFFC19A6B)
                                      .withValues(alpha: 0.07)))
                          : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(r.name,
                            style: TextStyle(
                                fontFamily: NoorFonts.sans,
                                fontSize: 13,
                                color: selected
                                    ? (dark
                                        ? const Color(0xFFE0C080)
                                        : const Color(0xFF5A3800))
                                    : const Color(0xCCC19A6B))),
                        if (selected)
                          const Icon(Icons.check_circle,
                              size: 13, color: Color(0xFFC19A6B)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _choiceButton(_Question q, int idx, bool dark) {
    final answered = _selectedChoice != null;
    final isCorrect = idx == q.correctIndex;
    final isSelected = idx == _selectedChoice;

    Color bgStyle, borderStyle, textColor;
    if (!answered) {
      bgStyle = Colors.white.withValues(alpha: dark ? 0.06 : 0.48);
      borderStyle = dark
          ? const Color(0x38C19A6B)
          : const Color(0x4D64461E);
      textColor = dark ? const Color(0xFFD4B070) : const Color(0xFF2D1400);
    } else if (isCorrect) {
      bgStyle = const Color(0x2E22C55E);
      borderStyle = const Color(0x8022C55E);
      textColor = dark ? const Color(0xFF4ADE80) : const Color(0xFF166534);
    } else if (isSelected) {
      bgStyle = const Color(0x26EF4444);
      borderStyle = const Color(0x80EF4444);
      textColor = dark ? const Color(0xFFF87171) : const Color(0xFF991B1B);
    } else {
      bgStyle = Colors.white.withValues(alpha: dark ? 0.03 : 0.28);
      borderStyle = dark
          ? const Color(0x1FC19A6B)
          : const Color(0x2664461E);
      textColor = const Color(0xFFC19A6B).withValues(alpha: 0.45);
    }

    return GestureDetector(
      onTap: answered ? null : () => _handleAnswer(idx),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bgStyle,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderStyle, width: 1.5),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                q.choices[idx],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: NoorFonts.quran,
                  fontSize: 20,
                  height: 2.0,
                  color: textColor,
                ),
              ),
            ),
            if (answered && isCorrect)
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: Icon(Icons.check_circle,
                    size: 20, color: Color(0xFF22C55E)),
              ),
            if (answered && isSelected && !isCorrect)
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: Icon(Icons.cancel, size: 20, color: Color(0xFFEF4444)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildResults(bool dark, Color cardBg, Color border,
      Color textPrimary, Color textSec) {
    final finalScore = _answers.where((a) => a).length;
    final finalRating = _ratingLabel(finalScore, _questions.length);
    final rColor = _ratingColor(finalRating);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 96),
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 20),
                decoration: BoxDecoration(
                  color: const Color(0x1A22C55E),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0x4022C55E)),
                ),
                child: Column(
                  children: [
                    Text('$finalScore',
                        style: const TextStyle(
                            fontFamily: NoorFonts.sans,
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF22C55E))),
                    const Text('صحيح',
                        style: TextStyle(
                            fontFamily: NoorFonts.sans,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF22C55E))),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 20),
                decoration: BoxDecoration(
                  color: const Color(0x1AEF4444),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0x40EF4444)),
                ),
                child: Column(
                  children: [
                    Text('${_questions.length - finalScore}',
                        style: const TextStyle(
                            fontFamily: NoorFonts.sans,
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFEF4444))),
                    const Text('خطأ',
                        style: TextStyle(
                            fontFamily: NoorFonts.sans,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFEF4444))),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border),
          ),
          child: Column(
            children: [
              const Icon(Icons.emoji_events,
                  size: 52, color: Color(0xFFC19A6B)),
              const SizedBox(height: 16),
              Text('$finalScore / ${_questions.length}',
                  style: TextStyle(
                      fontFamily: NoorFonts.sans,
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: textPrimary)),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                decoration: BoxDecoration(
                  color: rColor.bg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: rColor.border, width: 2),
                ),
                child: Text(finalRating,
                    style: TextStyle(
                        fontFamily: NoorFonts.sans,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: rColor.text)),
              ),
              const SizedBox(height: 8),
              Text(
                finalRating == 'ممتاز'
                    ? 'ما شاء الله، أحسنت!'
                    : finalRating == 'متوسط'
                        ? 'جيد، استمر في المراجعة'
                        : 'لا بأس، راجع الآيات وأعد الاختبار',
                style: TextStyle(
                    fontFamily: NoorFonts.sans,
                    fontSize: 14,
                    color: textSec),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _answers.length; i++)
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _answers[i]
                      ? const Color(0xFF22C55E)
                      : const Color(0xFFEF4444),
                ),
                alignment: Alignment.center,
                child: Text('${i + 1}',
                    style: const TextStyle(
                        fontFamily: NoorFonts.sans,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
              ),
          ],
        ),
        const SizedBox(height: 24),
        GestureDetector(
          onTap: () => _startTest(_selectedSurah, _selectedTest),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                  colors: [Color(0xFF8B6340), Color(0xFFC19A6B)]),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.rotate_left, size: 18, color: Colors.white),
                SizedBox(width: 8),
                Text('أعد الاختبار',
                    style: TextStyle(
                        fontFamily: NoorFonts.sans,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.white)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () => setState(() => _screen = 'tests'),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: const Color(0xFFC19A6B).withValues(alpha: 0.08),
              border: Border.all(color: border),
            ),
            alignment: Alignment.center,
            child: Text('اختبارات السورة',
                style: TextStyle(
                    fontFamily: NoorFonts.sans,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: dark
                        ? const Color(0xFFC19A6B)
                        : const Color(0xFF8B6340))),
          ),
        ),
      ],
    );
  }
}

class _Ornament extends StatelessWidget {
  final bool dark;
  const _Ornament({required this.dark});
  @override
  Widget build(BuildContext context) {
    return Text('✦',
        style: TextStyle(
            fontSize: 10,
            height: 1,
            color: const Color(0xFFC19A6B).withValues(alpha: dark ? 0.4 : 0.38)));
  }
}

/// Verse text with the blanked word shown as a dashed underline before
/// answering, then highlighted green/red after.
class _VerseWithBlank extends StatelessWidget {
  final List<String> words;
  final int blankIdx;
  final bool answered, correct, dark;
  const _VerseWithBlank({
    required this.words,
    required this.blankIdx,
    required this.answered,
    required this.correct,
    required this.dark,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor = dark ? const Color(0xFFD4B483) : const Color(0xFF2D1A00);
    final children = <Widget>[];
    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      if (i != blankIdx) {
        children.add(Text('$w ',
            style: TextStyle(
                fontFamily: NoorFonts.quran,
                fontSize: 20,
                height: 2.4,
                color: baseColor)));
      } else if (!answered) {
        children.add(_BlankWord(word: w, dark: dark));
      } else {
        children.add(Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(horizontal: 5),
          decoration: BoxDecoration(
            color: correct ? const Color(0x2E22C55E) : const Color(0x26EF4444),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
                color: correct
                    ? const Color(0x6622C55E)
                    : const Color(0x66EF4444)),
          ),
          child: Text(w,
              style: TextStyle(
                  fontFamily: NoorFonts.quran,
                  fontSize: 20,
                  height: 2.4,
                  color: correct
                      ? (dark
                          ? const Color(0xFF4ADE80)
                          : const Color(0xFF166534))
                      : (dark
                          ? const Color(0xFFF87171)
                          : const Color(0xFF991B1B)))),
        ));
      }
    }
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    );
  }
}

class _BlankWord extends StatelessWidget {
  final String word;
  final bool dark;
  const _BlankWord({required this.word, required this.dark});

  @override
  Widget build(BuildContext context) {
    final color = dark ? const Color(0xFFC19A6B) : const Color(0xFF8B6340);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFC19A6B).withValues(alpha: dark ? 0.08 : 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Stack(
        children: [
          Text(word,
              style: const TextStyle(
                  fontFamily: NoorFonts.quran,
                  fontSize: 20,
                  height: 2.4,
                  color: Colors.transparent)),
          Positioned(
            left: 0,
            right: 0,
            bottom: 8,
            child: CustomPaint(
              size: const Size(double.infinity, 3),
              painter: _DashedLinePainter(color),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;
  _DashedLinePainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    const dash = 6.0, gap = 4.0;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(
          Offset(x, size.height / 2),
          Offset(min(x + dash, size.width), size.height / 2),
          paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter old) => old.color != color;
}

/// Linen texture: base color + fine warp/weft line patterns, matching the
/// original's SVG patterns (the turbulence noise layer is approximated).
class _LinenPainter extends CustomPainter {
  final bool dark;
  _LinenPainter(this.dark);
  @override
  void paint(Canvas canvas, Size size) {
    final base = dark ? const Color(0xFF1C1108) : const Color(0xFFD0BC9C);
    canvas.drawRect(Offset.zero & size, Paint()..color = base);
    final warp = Paint()
      ..color = dark
          ? const Color.fromRGBO(80, 50, 20, 0.5)
          : const Color.fromRGBO(140, 110, 70, 0.25);
    final weft = Paint()
      ..color = dark
          ? const Color.fromRGBO(80, 50, 20, 0.3)
          : const Color.fromRGBO(140, 110, 70, 0.16);
    for (var y = 0.0; y < size.height; y += 1) {
      canvas.drawRect(Rect.fromLTWH(0, y + 0.28, size.width, 0.45), warp);
    }
    for (var x = 0.0; x < size.width; x += 1) {
      canvas.drawRect(Rect.fromLTWH(x + 0.28, 0, 0.45, size.height), weft);
    }
  }

  @override
  bool shouldRepaint(_LinenPainter old) => old.dark != dark;
}
