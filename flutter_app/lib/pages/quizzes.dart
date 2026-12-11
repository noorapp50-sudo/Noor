import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme.dart';
import '../ui_kit.dart';
import '../character.dart';
import '../character_coach.dart';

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

/// One tile treatment for all six categories, built from the active palette:
/// the original app gave each category its own hue, but six hues from another
/// palette read as tiles from a different app. The category is carried by the
/// icon and the label; the surface is the same accent-washed panel in every
/// tile, and the ink is the theme's own text colour, which clears 7:1 on all
/// three themes' tiles.
({List<Color> grad, Color ink, Color watermark}) _catTile(bool dark) {
  return (
    grad: [
      Color.lerp(NoorColors.panel, NoorColors.accent, dark ? 0.30 : 0.22)!,
      Color.lerp(NoorColors.panel2, NoorColors.accent, dark ? 0.12 : 0.10)!,
    ],
    ink: NoorColors.fg,
    watermark: NoorColors.accent,
  );
}

const _levelNames = <String, String>{
  'level1': 'المستوى الأول',
  'level2': 'المستوى الثاني',
  'level3': 'المستوى الثالث',
};

final _levelColors = <String, List<Color>>{
  'level1': [NoorColors.border, NoorColors.border],
  'level2': [Color(0xFF1E4D7B), NoorColors.secondary],
  'level3': [NoorColors.border, NoorColors.border],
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

IconData _catIcon(int id) => const {1: Icons.menu_book_rounded, 2: Icons.balance_rounded, 3: Icons.history_edu_rounded, 4: Icons.gavel_rounded, 5: Icons.translate_rounded, 6: Icons.auto_stories_rounded}[id] ?? Icons.quiz_rounded;

String _arNum(Object n) => n
    .toString()
    .replaceAllMapped(RegExp(r'\d'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m.group(0)!)]);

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
        final qd = Uri.base.queryParameters['quizdemo'];
        if (qd != null && cats.isNotEmpty) {
          _selectedCat = cats.first;
          _selectedTopic = cats.first.topics.first;
          _screen = _Screen.levels;
          if (qd != 'levels') {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _startQuiz('level1');
              if (qd == 'answer' || qd == 'results') {
                final qq = _questions[0];
                _handleAnswer(qq.answers.indexWhere((a) => a.t != 1) == -1 ? 0 : qq.answers.indexWhere((a) => a.t != 1));
              }
              if (qd == 'results') {
                for (var i = 0; i < _questions.length; i++) {
                  if (i > 0) _handleAnswer(i % 3 == 0 ? 1 : (_questions[i].answers.indexWhere((a) => a.t == 1)));
                  _handleNext();
                }
              }
            });
          }
        }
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
      CharacterController.instance.show(CharacterState.quizStart);
    });
  }

  /// Misses in a row. Two of them switch the character from sad to
  /// encouraging, which is the quizWrongAgain state in the map.
  int _wrongStreak = 0;

  void _handleAnswer(int idx) {
    if (_selected != null) return;
    final correct = _questions[_qIndex].answers[idx].t == 1;
    // The character answers with the player: laughing on a right answer, sad on
    // a wrong one, and encouraging once the misses stack up. Same controller
    // the welcome screen uses.
    if (correct) {
      _wrongStreak = 0;
      CharacterController.instance.reactToAnswer(true);
    } else {
      _wrongStreak++;
      if (_wrongStreak >= 2) {
        CharacterController.instance.show(CharacterState.quizWrongAgain);
      } else {
        CharacterController.instance.reactToAnswer(false);
      }
    }
    setState(() {
      _selected = idx;
      if (correct) _score++;
      _answers.add(correct);
    });
  }

  void _handleNext() {
    if (_qIndex + 1 >= _questions.length) {
      final total = _questions.length;
      final pct = total == 0 ? 0 : (_score / total) * 100;
      CharacterController.instance.show(
          pct >= 70 ? CharacterState.quizGood : CharacterState.quizPoor);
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
    final bg = dark ? NoorColors.bgB :  NoorColors.bg;
    final border =  NoorColors.accent.withValues(alpha: dark ? 0.15 : 0.2);
    final textPrimary =
        dark ?  NoorColors.accentSoft :  NoorColors.accentDeep;
    final textSec = dark ?  NoorColors.accentDeep :  NoorColors.accentDeep;

    final headerTitle = switch (_screen) {
      _Screen.categories => 'الاختبارات الإسلامية',
      _Screen.topics => _selectedCat?.arabicName ?? '',
      _Screen.levels => _selectedTopic?.name ?? '',
      _Screen.quiz => _levelNames[_selectedLevel] ?? '',
      _Screen.results => 'نتيجتك',
    };

    return Scaffold(
      backgroundColor: noorPhotoBg(bg),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 512),
            child: Column(
              children: [
                NoorHero(
                  title: headerTitle,
                  subtitle: _screen == _Screen.quiz
                      ? 'السؤال ${_arNum(_qIndex + 1)} من ${_arNum(_questions.length)}'
                      : _screen == _Screen.categories
                          ? 'اختر تخصصاً واختبر معلوماتك'
                          : '',
                  icon: Icons.emoji_events_rounded,
                  onBack: _handleBack,
                  bottom: (_screen == _Screen.quiz && _questions.isNotEmpty)
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: (_qIndex + 1) / _questions.length,
                            minHeight: 7,
                            backgroundColor:  NoorColors.accent.withValues(alpha: 0.2),
                            valueColor:  AlwaysStoppedAnimation(kGold),
                          ),
                        )
                      : null,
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
                                    color:  NoorColors.accent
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
              childAspectRatio: 1.05,
              children: [
                for (final cat in _cats ??  <QuizCategory>[])
                  GestureDetector(
                    onTap: () => setState(() {
                      _selectedCat = cat;
                      _screen = _Screen.topics;
                    }),
                    child: Builder(builder: (context) {
                      final tile = _catTile(dark);
                      return Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                            colors: tile.grad,
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color:  NoorColors.accentSoft.withValues(alpha: 0.4)),
                        boxShadow:  [BoxShadow(color: Color(0x66000000), blurRadius: 12, offset: Offset(0, 6))],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(children: [
                        Positioned(left: -18, bottom: -22, child: Icon(_catIcon(cat.id), size: 110, color: tile.watermark.withValues(alpha: dark ? 0.09 : 0.07))),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(shape: BoxShape.circle, color: dark ? const Color(0x33000000) : Colors.white.withValues(alpha: 0.55), border: Border.all(color:  NoorColors.accentSoft.withValues(alpha: 0.53))),
                                child: Icon(_catIcon(cat.id), size: 21, color: tile.ink),
                              ),
                              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(cat.arabicName,
                                    style:  TextStyle(fontFamily: 'Amiri', fontSize: 21, fontWeight: FontWeight.bold, color: tile.ink)),
                                Text('${arNum(cat.topics.length)} موضوع', style: TextStyle(fontFamily: NoorFonts.sans, fontSize: 12, color: tile.ink.withValues(alpha: 0.8))),
                              ]),
                            ],
                          ),
                        ),
                      ]),
                      );
                    }),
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
                   NoorColors.accent.withValues(alpha: 0.3),
                  Colors.transparent,
                ]),
              ),
            ),
            Text(
              'قُلْ هَلْ يَسْتَوِي الَّذِينَ يَعْلَمُونَ وَالَّذِينَ لَا يَعْلَمُونَ ۝ الزمر: ٩',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: NoorFonts.serif,
                  fontSize: 14,
                  height: 2.2,
                  color: dark
                      ?  NoorColors.accentDeep
                      :  NoorColors.accent),
            ),
          ],
        );
      case _Screen.topics:
        final cat = _selectedCat!;
        final tile = _catTile(dark);
        return Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: tile.grad,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(cat.description,
                  style: TextStyle(
                      fontFamily: NoorFonts.sans,
                      fontSize: 12,
                      height: 1.6,
                      color: tile.ink.withValues(alpha: 0.8))),
            ),
            for (final topic in cat.topics) ...[
              GestureDetector(
                onTap: () => setState(() {
                  _selectedTopic = topic;
                  _screen = _Screen.levels;
                }),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: noorCardDeco(radius: 18),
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
                            Text('${arNum(3)} مستويات',
                                style: TextStyle(
                                    fontFamily: NoorFonts.sans,
                                    fontSize: 12,
                                    color: textSec)),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right,
                          size: 16,
                          color:  NoorColors.accent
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
        const lvlIcons = {
          'level1': Icons.looks_one_rounded,
          'level2': Icons.looks_two_rounded,
          'level3': Icons.looks_3_rounded
        };
        return Column(
          children: [
             Text('اختر مستوى الاختبار',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: NoorFonts.sans,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: NoorColors.accentSoft)),
            const SizedBox(height: 14),
            for (final lvl in  ['level1', 'level2', 'level3']) ...[
              Builder(builder: (_) {
                final count = (topic.levelsData[lvl] ?? const []).length;
                return GestureDetector(
                  onTap: () => _startQuiz(lvl),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                          colors: _levelColors[lvl]!,
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color:  NoorColors.accentSoft.withValues(alpha: 0.4)),
                      boxShadow:  [
                        BoxShadow(
                            color: Color(0x55000000),
                            blurRadius: 14,
                            offset: Offset(0, 6))
                      ],
                    ),
                    child: Row(children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.black.withValues(alpha: 0.25),
                          border: Border.all(color:  NoorColors.accentSoft, width: 1.4),
                        ),
                        child: Icon(lvlIcons[lvl], size: 30, color:  NoorColors.accentSoft),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_levelNames[lvl]!,
                                style:  TextStyle(
                                    fontFamily: NoorFonts.sans,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 19,
                                    color: Colors.white)),
                            const SizedBox(height: 4),
                            Text('${arNum(count < 20 ? count : 20)} سؤال • الإجابات من موقع الدرر السنية',
                                style: TextStyle(
                                    fontFamily: NoorFonts.sans,
                                    fontSize: 12.5,
                                    color: Colors.white.withValues(alpha: 0.75))),
                          ],
                        ),
                      ),
                       Icon(Icons.chevron_right_rounded, color: kGold, size: 28),
                    ]),
                  ),
                );
              }),
              const SizedBox(height: 14),
            ],
          ],
        );
      case _Screen.quiz:
        final q = _questions[_qIndex];
        const letters = ['أ', 'ب', 'ج', 'د', 'هـ', 'و'];
        const green = Color(0xFF22C55E);
        const red = Color(0xFFEF4444);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
              margin: const EdgeInsets.only(bottom: 18),
              decoration: noorCardDeco(active: true, radius: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    goldChip('السؤال \u202D${_arNum(_qIndex + 1)} / ${_arNum(_questions.length)}\u202C'),
                    const Spacer(),
                    const CharacterFace(size: 40),
                    const SizedBox(width: 8),
                     Icon(Icons.help_outline_rounded, color: NoorColors.accent, size: 22),
                  ]),
                  const SizedBox(height: 12),
                  Text(q.q,
                      style:  TextStyle(
                          fontFamily: NoorFonts.sans,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          height: 1.8,
                          color: NoorColors.fg)),
                ],
              ),
            ),
            for (var idx = 0; idx < q.answers.length; idx++) ...[
              Builder(builder: (_) {
                final ans = q.answers[idx];
                final isCorrect = ans.t == 1;
                final answered = _selected != null;
                final showGreen = answered && isCorrect;
                final showRed = answered && idx == _selected && !isCorrect;
                final accent = showGreen
                    ? green
                    : showRed
                        ? red
                        :  NoorColors.accentSoft;
                return GestureDetector(
                  onTap: () => _handleAnswer(idx),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: showGreen
                              ?  [NoorColors.border, NoorColors.secondary]
                              : showRed
                                  ?  [NoorColors.border, NoorColors.panel]
                                  :  NoorColors.surfaceGradient),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: (showGreen || showRed) ? accent :  NoorColors.accentSoft.withValues(alpha: 0.25),
                          width: (showGreen || showRed) ? 1.8 : 1),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black.withValues(alpha: 0.28),
                            border: Border.all(color: accent.withValues(alpha: 0.8)),
                          ),
                          child: showGreen
                              ?  Icon(Icons.check_rounded, size: 20, color: green)
                              : showRed
                                  ?  Icon(Icons.close_rounded, size: 20, color: red)
                                  : Text(idx < letters.length ? letters[idx] : '${idx + 1}',
                                      style:  TextStyle(
                                          fontFamily: NoorFonts.sans,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: NoorColors.accentSoft)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(ans.answer,
                              style: TextStyle(
                                  fontFamily: NoorFonts.sans,
                                  fontSize: 15,
                                  height: 1.5,
                                  fontWeight: FontWeight.w600,
                                  color: showGreen
                                      ?  NoorColors.mutedFg
                                      : showRed
                                          ?  NoorColors.mutedFg
                                          :  NoorColors.fg)),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 12),
            ],
            if (_selected != null) ...[
              const SizedBox(height: 6),
              if (q.link != null)
                GestureDetector(
                  onTap: () => launchUrl(Uri.parse(q.link!.trim()),
                      mode: LaunchMode.externalApplication),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: noorCardDeco(radius: 16),
                    child:  Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.open_in_new_rounded, size: 15, color: NoorColors.accent),
                        SizedBox(width: 8),
                        Text('مصدر الإجابة - الدرر السنية',
                            style: TextStyle(
                                fontFamily: NoorFonts.sans,
                                fontSize: 13,
                                color: NoorColors.accentSoft)),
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
                    gradient:  LinearGradient(
                        colors: [NoorColors.accentSoft, NoorColors.accent],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow:  [BoxShadow(color: NoorColors.accent.withValues(alpha: 0.33), blurRadius: 14)],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _qIndex + 1 >= _questions.length ? 'عرض النتيجة' : 'السؤال التالي',
                    style:  TextStyle(
                        fontFamily: NoorFonts.sans,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: NoorColors.onAccent),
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
        Widget statBox(String n, String label, Color c) => Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: noorCardDeco(radius: 20).copyWith(
                    border: Border.all(color: c.withValues(alpha: 0.6))),
                child: Column(children: [
                  Text(n,
                      style: TextStyle(
                          fontFamily: NoorFonts.sans,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: c)),
                  Text(label,
                      style: TextStyle(
                          fontFamily: NoorFonts.sans,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: c)),
                ]),
              ),
            );
        return Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
              decoration: noorCardDeco(active: true, radius: 28),
              child: Column(children: [
                SizedBox(
                  width: 150,
                  height: 150,
                  child: Stack(alignment: Alignment.center, children: [
                    SizedBox(
                      width: 150,
                      height: 150,
                      child: CircularProgressIndicator(
                        value: total == 0 ? 0 : _score / total,
                        strokeWidth: 10,
                        backgroundColor:  NoorColors.accent.withValues(alpha: 0.2),
                        valueColor:  AlwaysStoppedAnimation(NoorColors.accentSoft),
                      ),
                    ),
                    Column(mainAxisSize: MainAxisSize.min, children: [
                       Icon(Icons.emoji_events_rounded, size: 30, color: NoorColors.accentSoft),
                      Text('\u202D${_arNum(_score)} / ${_arNum(total)}\u202C',
                          style:  TextStyle(
                              fontFamily: NoorFonts.sans,
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: NoorColors.fg)),
                    ]),
                  ]),
                ),
                const SizedBox(height: 14),
                goldText(verdict,
                    const TextStyle(fontFamily: 'Amiri', fontSize: 28, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('نسبة النجاح: ${_arNum(pct)}٪',
                    style:  TextStyle(
                        fontFamily: NoorFonts.sans, fontSize: 14, color: NoorColors.accent)),
              ]),
            ),
            const SizedBox(height: 16),
            Row(children: [
              statBox(_arNum(_score), 'إجابات صحيحة', const Color(0xFF4ADE80)),
              const SizedBox(width: 12),
              statBox(_arNum(total - _score), 'إجابات خاطئة',  NoorColors.border),
            ]),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: noorCardDeco(radius: 22),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (var i = 0; i < _answers.length; i++)
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: (_answers[i] ? const Color(0xFF22C55E) : const Color(0xFFEF4444))
                            .withValues(alpha: 0.85),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white24),
                      ),
                      alignment: Alignment.center,
                      child: Text(_arNum(i + 1),
                          style:  TextStyle(
                              fontFamily: NoorFonts.sans,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            GestureDetector(
              onTap: () => _startQuiz(_selectedLevel),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  gradient:  LinearGradient(
                      colors: [NoorColors.accentSoft, NoorColors.accent],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow:  [BoxShadow(color: NoorColors.accent.withValues(alpha: 0.33), blurRadius: 14)],
                ),
                child:  Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.rotate_left_rounded, size: 20, color: NoorColors.onAccent),
                    SizedBox(width: 8),
                    Text('أعد الاختبار',
                        style: TextStyle(
                            fontFamily: NoorFonts.sans,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: NoorColors.onAccent)),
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
                decoration: noorCardDeco(radius: 22),
                alignment: Alignment.center,
                child:  Text('اختر مستوى آخر',
                    style: TextStyle(
                        fontFamily: NoorFonts.sans,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: NoorColors.accentSoft)),
              ),
            ),
            CharacterLine(title: 'نتيجتك'),
          ],
        );
    }
  }
}
