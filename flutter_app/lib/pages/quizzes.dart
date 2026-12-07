import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme.dart';

/// الاختبارات الإسلامية — port of IslamicQuizzes.tsx.

class QuizAnswer {
  final String answer;
  final int t;
  const QuizAnswer(this.answer, this.t);
}

class QuizQuestion {
  final int id;
  final String q;
  final List<QuizAnswer> answers;
  final String? link;
  const QuizQuestion(this.id, this.q, this.answers, this.link);

  factory QuizQuestion.fromJson(Map<String, dynamic> j) => QuizQuestion(
        j['id'] as int,
        j['q'] as String,
        (j['answers'] as List)
            .map((a) => QuizAnswer(a['answer'] as String? ?? '', a['t'] as int))
            .toList(),
        j['link'] as String?,
      );
}

class QuizTopic {
  final String name, slug;
  final Map<String, List<QuizQuestion>> levelsData;
  const QuizTopic(this.name, this.slug, this.levelsData);
}

class QuizCategory {
  final int id;
  final String arabicName, englishName, description;
  final List<QuizTopic> topics;
  const QuizCategory(
      this.id, this.arabicName, this.englishName, this.description, this.topics);
}

const _catGrads = <int, List<Color>>{
  1: [Color(0xFF1B4332), Color(0xFF0D2B1E)],
  2: [Color(0xFF1E3A6E), Color(0xFF0F2040)],
  3: [Color(0xFF4A2040), Color(0xFF2A1030)],
  4: [Color(0xFF6B3A0F), Color(0xFF3D2008)],
  5: [Color(0xFF3A1A5C), Color(0xFF1E0D30)],
  6: [Color(0xFF1A4A3A), Color(0xFF0D2B1E)],
};

const _levelNames = <String, String>{
  'level1': 'المستوى الأول',
  'level2': 'المستوى الثاني',
  'level3': 'المستوى الثالث',
};

const _levelColors = <String, List<Color>>{
  'level1': [Color(0xFF2D6A4F), Color(0xFF1B4332)],
  'level2': [Color(0xFF1E4D7B), Color(0xFF0F2D4D)],
  'level3': [Color(0xFF5C2D7A), Color(0xFF3A1A52)],
};

List<T> _shuffled<T>(List<T> arr) {
  final a = [...arr];
  final rnd = Random();
  for (var i = a.length - 1; i > 0; i--) {
    final j = rnd.nextInt(i + 1);
    final tmp = a[i];
    a[i] = a[j];
    a[j] = tmp;
  }
  return a;
}

enum _Screen { categories, topics, levels, quiz, results }

class QuizzesPage extends StatefulWidget {
  /// Demo/screenshot helper: open this category's topics directly.
  final int? initialCategoryId;
  const QuizzesPage({super.key, this.initialCategoryId});

  @override
  State<QuizzesPage> createState() => _QuizzesPageState();
}

class _QuizzesPageState extends State<QuizzesPage> {
  List<QuizCategory>? _cats;
  bool _loading = true;

  _Screen _screen = _Screen.categories;
  QuizCategory? _selectedCat;
  QuizTopic? _selectedTopic;
  String _selectedLevel = '';

  List<QuizQuestion> _questions = [];
  int _qIndex = 0;
  int? _selected;
  int _score = 0;
  final List<bool> _answers = [];

  @override
  void initState() {
    super.initState();
    rootBundle.loadString('assets/data/quizzes.json').then((raw) {
      final d = jsonDecode(raw) as Map<String, dynamic>;
      final cats = (d['mainCategories'] as List).map((c) {
        final topics = (c['topics'] as List).map((t) {
          final ld = (t['levelsData'] as Map).cast<String, dynamic>();
          return QuizTopic(
            t['name'] as String,
            (t['slug'] ?? '') as String,
            ld.map((k, v) => MapEntry(
                k,
                (v as List)
                    .map((q) =>
                        QuizQuestion.fromJson((q as Map).cast<String, dynamic>()))
                    .toList())),
          );
        }).toList();
        return QuizCategory(c['id'] as int, c['arabicName'] as String,
            c['englishName'] as String? ?? '', c['description'] as String? ?? '', topics);
      }).toList();
      if (!mounted) return;
      setState(() {
        _cats = cats;
        _loading = false;
        final cid = widget.initialCategoryId;
        if (cid != null) {
          for (final c in cats) {
            if (c.id == cid) {
              _selectedCat = c;
              _screen = _Screen.topics;
            }
          }
        }
      });
    }).catchError((_) {
      if (mounted) setState(() => _loading = false);
    });
  }

  void _startQuiz(String level) {
    final topic = _selectedTopic;
    if (topic == null) return;
    final qs =
        _shuffled(topic.levelsData[level] ?? const <QuizQuestion>[]).take(20).toList();
    setState(() {
      _questions = qs;
      _selectedLevel = level;
      _qIndex = 0;
      _selected = null;
      _score = 0;
      _answers.clear();
      _screen = _Screen.quiz;
    });
  }

  void _handleAnswer(int idx) {
    if (_selected != null) return;
    final correct = _questions[_qIndex].answers[idx].t == 1;
    setState(() {
      _selected = idx;
      if (correct) _score++;
      _answers.add(correct);
    });
  }

  void _handleNext() {
    if (_qIndex + 1 >= _questions.length) {
      setState(() => _screen = _Screen.results);
    } else {
      setState(() {
        _qIndex++;
        _selected = null;
      });
    }
  }

  void _handleBack() {
    setState(() {
      switch (_screen) {
        case _Screen.topics:
          _screen = _Screen.categories;
          _selectedCat = null;
        case _Screen.levels:
          _screen = _Screen.topics;
          _selectedTopic = null;
        case _Screen.quiz:
        case _Screen.results:
          _screen = _Screen.levels;
          _selected = null;
        case _Screen.categories:
          Navigator.of(context).maybePop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final bg = dark ? const Color(0xFF0A1F16) : const Color(0xFFFDFBF0);
    final border = const Color(0xFFC19A6B).withValues(alpha: dark ? 0.15 : 0.2);
    final textPrimary =
        dark ? const Color(0xFFD4B483) : const Color(0xFF5D4037);
    final textSec = dark ? const Color(0xFF8B6B3D) : const Color(0xFF9E7B4A);

    final headerTitle = switch (_screen) {
      _Screen.categories => 'الاختبارات الإسلامية',
      _Screen.topics => _selectedCat?.arabicName ?? '',
      _Screen.levels => _selectedTopic?.name ?? '',
      _Screen.quiz => _levelNames[_selectedLevel] ?? '',
      _Screen.results => 'نتيجتك',
    };

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 512),
            child: Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: border))),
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
                                color: const Color(0xFFC19A6B)
                                    .withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.chevron_right,
                                  size: 20, color: Color(0xFFC19A6B)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(headerTitle,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontFamily: NoorFonts.sans,
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: textPrimary)),
                                if (_screen == _Screen.quiz)
                                  Text(
                                      'السؤال ${_qIndex + 1} من ${_questions.length}',
                                      style: TextStyle(
                                          fontFamily: NoorFonts.sans,
                                          fontSize: 12,
                                          color: textSec)),
                              ],
                            ),
                          ),
                          const Icon(Icons.emoji_events_outlined,
                              size: 22, color: Color(0xFFC19A6B)),
                        ],
                      ),
                      if (_screen == _Screen.quiz && _questions.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: (_qIndex + 1) / _questions.length,
                            minHeight: 6,
                            backgroundColor: const Color(0xFFC19A6B)
                                .withValues(alpha: dark ? 0.15 : 0.2),
                            valueColor: const AlwaysStoppedAnimation(
                                Color(0xFFC19A6B)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // Content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: _loading
                        ? Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              for (var i = 0; i < 6; i++)
                                Container(
                                  width: 160,
                                  height: 128,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFC19A6B)
                                        .withValues(
                                            alpha: dark ? 0.08 : 0.1),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                            ],
                          )
                        : _buildBody(dark, textPrimary, textSec, border),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
      bool dark, Color textPrimary, Color textSec, Color border) {
    switch (_screen) {
      case _Screen.categories:
        return Column(
          children: [
            Text('اختر التخصص الذي تريد اختبار معلوماتك فيه',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: NoorFonts.sans,
                    fontSize: 12,
                    color: textSec)),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.35,
              children: [
                for (final cat in _cats ?? const <QuizCategory>[])
                  GestureDetector(
                    onTap: () => setState(() {
                      _selectedCat = cat;
                      _screen = _Screen.topics;
                    }),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                            colors: _catGrads[cat.id] ??
                                const [Color(0xFF1B4332), Color(0xFF0D2B1E)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(cat.arabicName,
                              style: const TextStyle(
                                  fontFamily: NoorFonts.sans,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white)),
                          Text('${cat.topics.length} موضوع',
                              style: TextStyle(
                                  fontFamily: NoorFonts.sans,
                                  fontSize: 12,
                                  color: Colors.white
                                      .withValues(alpha: 0.7))),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 32),
            Container(
              height: 1,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  Colors.transparent,
                  const Color(0xFFC19A6B).withValues(alpha: 0.3),
                  Colors.transparent,
                ]),
              ),
            ),
            Text(
              'قُلْ هَلْ يَسْتَوِي الَّذِينَ يَعْلَمُونَ وَالَّذِينَ لَا يَعْلَمُونَ ۝ الزمر: 9',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: NoorFonts.serif,
                  fontSize: 14,
                  height: 2.2,
                  color: dark
                      ? const Color(0xFF8B6B3D)
                      : const Color(0xFFB8946A)),
            ),
          ],
        );
      case _Screen.topics:
        final cat = _selectedCat!;
        return Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: _catGrads[cat.id] ??
                        const [Color(0xFF1B4332), Color(0xFF0D2B1E)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(cat.description,
                  style: TextStyle(
                      fontFamily: NoorFonts.sans,
                      fontSize: 12,
                      height: 1.6,
                      color: Colors.white.withValues(alpha: 0.8))),
            ),
            for (final topic in cat.topics) ...[
              GestureDetector(
                onTap: () => setState(() {
                  _selectedTopic = topic;
                  _screen = _Screen.levels;
                }),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF0F2A1F) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(topic.name,
                                style: TextStyle(
                                    fontFamily: NoorFonts.sans,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: textPrimary)),
                            const SizedBox(height: 2),
                            Text('3 مستويات',
                                style: TextStyle(
                                    fontFamily: NoorFonts.sans,
                                    fontSize: 12,
                                    color: textSec)),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_left,
                          size: 16,
                          color: const Color(0xFFC19A6B)
                              .withValues(alpha: 0.6)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        );
      case _Screen.levels:
        final topic = _selectedTopic!;
        return Column(
          children: [
            Text('اختر مستوى الاختبار',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: NoorFonts.sans,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: textSec)),
            const SizedBox(height: 16),
            for (final lvl in const ['level1', 'level2', 'level3']) ...[
              Builder(builder: (_) {
                final count = (topic.levelsData[lvl] ?? const []).length;
                return GestureDetector(
                  onTap: () => _startQuiz(lvl),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                          colors: _levelColors[lvl]!,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_levelNames[lvl]!,
                            style: const TextStyle(
                                fontFamily: NoorFonts.sans,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: Colors.white)),
                        const SizedBox(height: 4),
                        Text(
                            '${count < 20 ? count : 20} سؤال • الإجابات من موقع الدرر السنية',
                            style: TextStyle(
                                fontFamily: NoorFonts.sans,
                                fontSize: 14,
                                color: Colors.white.withValues(alpha: 0.7))),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 12),
            ],
          ],
        );
      case _Screen.quiz:
        final q = _questions[_qIndex];
        final cardBg = dark ? const Color(0xFF0F2A1F) : Colors.white;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border),
              ),
              child: Text(q.q,
                  style: TextStyle(
                      fontFamily: NoorFonts.sans,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      height: 1.7,
                      color: textPrimary)),
            ),
            for (var idx = 0; idx < q.answers.length; idx++) ...[
              Builder(builder: (_) {
                final ans = q.answers[idx];
                final isCorrect = ans.t == 1;
                var bg2 = cardBg;
                var border2 = border;
                var textColor = textPrimary;
                if (_selected != null) {
                  if (isCorrect) {
                    bg2 = const Color(0xFF22C55E).withValues(alpha: 0.12);
                    border2 = const Color(0xFF22C55E).withValues(alpha: 0.5);
                    textColor = dark
                        ? const Color(0xFF4ADE80)
                        : const Color(0xFF166534);
                  } else if (idx == _selected) {
                    bg2 = const Color(0xFFEF4444).withValues(alpha: 0.12);
                    border2 = const Color(0xFFEF4444).withValues(alpha: 0.5);
                    textColor = dark
                        ? const Color(0xFFF87171)
                        : const Color(0xFF991B1B);
                  }
                }
                return GestureDetector(
                  onTap: () => _handleAnswer(idx),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: bg2,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: border2, width: 1.5),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(ans.answer,
                              style: TextStyle(
                                  fontFamily: NoorFonts.sans,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: textColor)),
                        ),
                        if (_selected != null && isCorrect)
                          const Icon(Icons.check_circle,
                              size: 18, color: Color(0xFF22C55E)),
                        if (_selected != null &&
                            idx == _selected &&
                            !isCorrect)
                          const Icon(Icons.cancel,
                              size: 18, color: Color(0xFFEF4444)),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 12),
            ],
            if (_selected != null) ...[
              const SizedBox(height: 8),
              if (q.link != null)
                GestureDetector(
                  onTap: () =>
                      launchUrl(Uri.parse(q.link!.trim()),
                          mode: LaunchMode.externalApplication),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.open_in_new,
                            size: 12,
                            color: dark
                                ? const Color(0xFF8B6B3D)
                                : const Color(0xFF9E7B4A)),
                        const SizedBox(width: 6),
                        Text('مصدر الإجابة - الدرر السنية',
                            style: TextStyle(
                                fontFamily: NoorFonts.sans,
                                fontSize: 12,
                                color: dark
                                    ? const Color(0xFF8B6B3D)
                                    : const Color(0xFF9E7B4A))),
                      ],
                    ),
                  ),
                ),
              GestureDetector(
                onTap: _handleNext,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [Color(0xFF8B6340), Color(0xFFC19A6B)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _qIndex + 1 >= _questions.length
                        ? 'عرض النتيجة'
                        : 'السؤال التالي',
                    style: const TextStyle(
                        fontFamily: NoorFonts.sans,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.white),
                  ),
                ),
              ),
            ],
          ],
        );
      case _Screen.results:
        final total = _questions.length;
        final pct = total == 0 ? 0 : ((_score / total) * 100).round();
        final verdict = _score == total
            ? 'ممتاز! أحسنت'
            : _score >= total * 0.7
                ? 'جيد جداً'
                : _score >= total * 0.5
                    ? 'جيد، استمر في التعلم'
                    : 'لا بأس، حاول مجدداً';
        return Column(
          children: [
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF22C55E).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: const Color(0xFF22C55E)
                              .withValues(alpha: 0.25)),
                    ),
                    child: Column(
                      children: [
                        Text('$_score',
                            style: const TextStyle(
                                fontFamily: NoorFonts.sans,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF22C55E))),
                        const Text('إجابات صحيحة',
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
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: const Color(0xFFEF4444)
                              .withValues(alpha: 0.25)),
                    ),
                    child: Column(
                      children: [
                        Text('${total - _score}',
                            style: const TextStyle(
                                fontFamily: NoorFonts.sans,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFEF4444))),
                        const Text('إجابات خاطئة',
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
            const Icon(Icons.emoji_events,
                size: 56, color: Color(0xFFC19A6B)),
            const SizedBox(height: 12),
            Text('$_score / $total',
                style: TextStyle(
                    fontFamily: NoorFonts.sans,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: textPrimary)),
            const SizedBox(height: 4),
            Text(verdict,
                style: TextStyle(
                    fontFamily: NoorFonts.sans,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: dark
                        ? const Color(0xFFC19A6B)
                        : const Color(0xFF8B6340))),
            const SizedBox(height: 4),
            Text('نسبة النجاح: $pct٪',
                style: TextStyle(
                    fontFamily: NoorFonts.sans,
                    fontSize: 14,
                    color: textSec)),
            const SizedBox(height: 24),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (var i = 0; i < _answers.length; i++)
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: _answers[i]
                          ? const Color(0xFF22C55E)
                          : const Color(0xFFEF4444),
                      shape: BoxShape.circle,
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
            const SizedBox(height: 32),
            GestureDetector(
              onTap: () => _startQuiz(_selectedLevel),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFF8B6340), Color(0xFFC19A6B)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(16),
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
                            color: Colors.white)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => setState(() => _screen = _Screen.levels),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFC19A6B)
                      .withValues(alpha: dark ? 0.1 : 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: border),
                ),
                alignment: Alignment.center,
                child: Text('اختر مستوى آخر',
                    style: TextStyle(
                        fontFamily: NoorFonts.sans,
                        fontWeight: FontWeight.bold,
                        color: dark
                            ? const Color(0xFFC19A6B)
                            : const Color(0xFF8B6340))),
              ),
            ),
          ],
        );
    }
  }
}
