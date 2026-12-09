import 'package:flutter/material.dart';
import '../theme.dart';

/// دليل الوضوء — port of WuduGuide.tsx.
class WuduPage extends StatefulWidget {
  const WuduPage({super.key});

  @override
  State<WuduPage> createState() => _WuduPageState();
}

class _Step {
  final String title, subtitle, type;
  final String? arabic, transliteration, meaning;
  final List<String> points;
  final String img;
  const _Step(this.title, this.subtitle, this.type, this.points, this.img,
      {this.arabic, this.transliteration, this.meaning});
}

class _WuduPageState extends State<WuduPage> {
  static const _steps = <_Step>[
    _Step('النية والبسملة', 'الخطوة الأولى', 'سنة', [
      'انوِ بقلبك أن تتطهر لأداء الصلاة أو رفع الحدث',
      'النية محلها القلب ولا تُلفظ',
      'قُل «بسم الله» قبل البدء',
    ], 'assets/images/wudu/step-01-niyyah.webp',
        arabic: 'بِسْمِ اللَّهِ',
        transliteration: 'Bismillah',
        meaning: 'بسم الله'),
    _Step('غسل الكفين', 'ثلاث مرات', 'سنة', [
      'اغسل كلتا يديك حتى الرسغ ثلاث مرات',
      'أدخِل الماء بين الأصابع',
      'ابدأ باليمنى ثم اليسرى',
    ], 'assets/images/wudu/step-02-hands.webp'),
    _Step('المضمضة', 'ثلاث مرات', 'سنة', [
      'خذ ماءً في فمك وحرّكه جيداً',
      'ثم أخرجه — ثلاث مرات',
      'يُستحب المبالغة في المضمضة في غير الصيام',
    ], 'assets/images/wudu/step-03-mouth.webp'),
    _Step('الاستنشاق والاستنثار', 'ثلاث مرات', 'سنة', [
      'الاستنشاق: شُدّ الماء للأنف باليد اليمنى',
      'الاستنثار: أخرج الماء من الأنف باليد اليسرى',
      'كرر ثلاث مرات',
    ], 'assets/images/wudu/step-04-nose.webp'),
    _Step('غسل الوجه', 'ثلاث مرات — فرض', 'فرض', [
      'من منابت الشعر (الجبهة) إلى أسفل الذقن',
      'ومن الأذن اليمنى إلى الأذن اليسرى',
      'المسافة الطولية من قمة الجبهة للذقن، والعرضية بين الأذنين',
    ], 'assets/images/wudu/step-05-face.webp'),
    _Step('غسل اليدين إلى المرفقين', 'ثلاث مرات — فرض', 'فرض', [
      'ابدأ باليد اليمنى ثم اليسرى',
      'يشمل الغسل المرفق نفسه',
      'أدخِل الماء بين الأصابع',
    ], 'assets/images/wudu/step-06-arms.webp'),
    _Step('مسح الرأس', 'مرة واحدة — فرض', 'فرض', [
      'امسح بيديك مبلولتين من مقدمة الرأس إلى مؤخرته',
      'ثم أعِد يديك إلى المقدمة مرةً واحدة',
      'يكفي مسح بعض الرأس عند الحنفية والشافعية',
    ], 'assets/images/wudu/step-07-head.webp',
        arabic: 'يمسح من مقدمة الرأس إلى مؤخرته ثم يُعيد إلى المقدمة'),
    _Step('مسح الأذنين', 'مرة واحدة — سنة', 'سنة', [
      'أدخِل السبّابتين في صِماخ الأذنين',
      'وامسح بالإبهامين ظاهر الأذنين',
      'بنفس ماء مسح الرأس',
    ], 'assets/images/wudu/step-08-ears.webp'),
    _Step('غسل القدمين', 'ثلاث مرات — فرض', 'فرض', [
      'ابدأ بالقدم اليمنى ثم اليسرى',
      'يشمل الغسل الكعبين',
      'أدخِل الماء بين أصابع القدم بخنصر اليد اليسرى',
    ], 'assets/images/wudu/step-09-feet.webp'),
    _Step('دعاء ما بعد الوضوء', 'مستحب', 'مستحب', [
      'اقرأ هذا الدعاء بعد الانتهاء من الوضوء',
      '«اللهم اجعلني من التوابين واجعلني من المتطهرين»',
      'يُفضّل استقبال القبلة عند قراءة الدعاء',
    ], 'assets/images/wudu/step-10-dua.webp',
        arabic:
            'أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، وَأَشْهَدُ أَنَّ مُحَمَّداً عَبْدُهُ وَرَسُولُهُ',
        transliteration:
            'Ash-hadu allā ilāha illallāh, wahdahu lā sharīka lah, wa ash-hadu anna Muhammadan ʿabduhu wa rasūluh',
        meaning:
            'أشهد أن لا إله إلا الله وحده لا شريك له، وأشهد أن محمداً عبده ورسوله'),
  ];

  static const _typeColors = <String, Color>{
    'فرض': Color(0xFFEF4444),
    'سنة': Color(0xFFC19A6B),
    'مستحب': Color(0xFF22C55E),
  };

  int _step = 0;
  final Set<int> _completed = {};

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    const accent = Color(0xFF60B8D4);
    final bg = dark ? const Color(0xFF0D1117) : const Color(0xFFF0F8FF);
    final cardBg = dark ? const Color(0xFF161B22) : Colors.white;
    final border =
        accent.withValues(alpha: dark ? 0.18 : 0.25);
    final textColor =
        dark ? const Color(0xFFE0F0F8) : const Color(0xFF1A3A4A);
    final mutedColor = textColor.withValues(alpha: 0.5);

    final current = _steps[_step];
    final total = _steps.length;
    final allDone = _completed.length == total;

    return Scaffold(
      backgroundColor: noorPhotoBg(bg),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_forward,
                          size: 18, color: accent),
                    ),
                  ),
                  Column(
                    children: [
                      Text('دليل الوضوء',
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: textColor)),
                      Text('${_step + 1} / $total',
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 11,
                              color: mutedColor)),
                    ],
                  ),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text('${_completed.length}/$total',
                          style: const TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: accent)),
                    ),
                  ),
                ],
              ),
            ),
            // Progress bar
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              height: 6,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(3),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerRight,
                widthFactor: (_step + 1) / total,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [Color(0xFF3A8FA8), accent]),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
            // Step dots
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < total; i++)
                    GestureDetector(
                      onTap: () => setState(() => _step = i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _step ? 20 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _completed.contains(i)
                              ? const Color(0xFF22C55E)
                              : i == _step
                                  ? accent
                                  : accent.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Main card
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Image area
                        Container(
                          height: 200,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: dark
                                  ? const [
                                      Color(0xFF1A2E3A),
                                      Color(0xFF0D1F2A)
                                    ]
                                  : const [
                                      Color(0xFFDFF2FB),
                                      Color(0xFFB8E4F5)
                                    ],
                            ),
                          ),
                          child: Stack(
                            children: [
                              Center(
                                child: Opacity(
                                  opacity: 0.2,
                                  child: Container(
                                    width: 190,
                                    height: 190,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(colors: [
                                        accent,
                                        accent.withValues(alpha: 0),
                                      ]),
                                    ),
                                  ),
                                ),
                              ),
                              // the step pictures are full scenes shot on a cream
                              // background, so they get a matching cream frame
                              // with soft edges instead of a bright rectangle on
                              // the card
                              Center(
                                child: Container(
                                  height: 200,
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xFFFDF7F0),
                                        Color(0xFFF1E3D1)
                                      ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                          color: Colors.black
                                              .withValues(alpha: 0.18),
                                          blurRadius: 14,
                                          offset: const Offset(0, 4)),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: AspectRatio(
                                      aspectRatio: 1086 / 1448,
                                      child: ShaderMask(
                                        blendMode: BlendMode.dstIn,
                                        shaderCallback: (r) =>
                                            const RadialGradient(
                                          radius: 0.92,
                                          colors: [
                                            Colors.white,
                                            Colors.white,
                                            Color(0x00FFFFFF)
                                          ],
                                          stops: [0.0, 0.80, 1.0],
                                        ).createShader(r),
                                        child: Image.asset(current.img,
                                            fit: BoxFit.cover),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 12,
                                left: 12,
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color:
                                        Colors.black.withValues(alpha: 0.35),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text('${_step + 1}',
                                        style: const TextStyle(
                                            fontFamily: 'Tajawal',
                                            fontSize: 14,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Badge + title
                        Padding(
                          padding:
                              const EdgeInsets.fromLTRB(20, 14, 20, 8),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding:
                                        const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: _typeColors[current.type]!
                                          .withValues(alpha: 0.13),
                                      borderRadius:
                                          BorderRadius.circular(20),
                                      border: Border.all(
                                          color:
                                              _typeColors[current.type]!
                                                  .withValues(
                                                      alpha: 0.27)),
                                    ),
                                    child: Text(current.type,
                                        style: TextStyle(
                                            fontFamily: 'Tajawal',
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: _typeColors[
                                                current.type])),
                                  ),
                                  Text(current.subtitle,
                                      style: TextStyle(
                                          fontFamily: 'Tajawal',
                                          fontSize: 11,
                                          color: mutedColor)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(current.title,
                                  style: TextStyle(
                                      fontFamily: 'Tajawal',
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                      color: textColor)),
                            ],
                          ),
                        ),
                        // Arabic
                        if (current.arabic != null)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.symmetric(
                                horizontal: 20),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: accent.withValues(
                                  alpha: dark ? 0.06 : 0.07),
                              borderRadius:
                                  BorderRadius.circular(16),
                              border: Border.all(color: border),
                            ),
                            child: Column(
                              children: [
                                Text(current.arabic!,
                                    textAlign: TextAlign.center,
                                    textDirection: TextDirection.rtl,
                                    style: TextStyle(
                                        fontFamily: 'Scheherazade New',
                                        fontSize: 18,
                                        height: 2.0,
                                        color: textColor)),
                                if (current.transliteration != null)
                                  Text(current.transliteration!,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          fontSize: 11,
                                          fontStyle: FontStyle.italic,
                                          color: mutedColor)),
                                if (current.meaning != null &&
                                    current.meaning != current.arabic)
                                  Padding(
                                    padding:
                                        const EdgeInsets.only(top: 4),
                                    child: Text(current.meaning!,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                            fontFamily: 'Tajawal',
                                            fontSize: 11,
                                            color: mutedColor)),
                                  ),
                              ],
                            ),
                          ),
                        // Points
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              for (var i = 0;
                                  i < current.points.length;
                                  i++)
                                Padding(
                                  padding:
                                      const EdgeInsets.only(bottom: 8),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 20,
                                        height: 20,
                                        margin:
                                            const EdgeInsets.only(top: 2),
                                        decoration: BoxDecoration(
                                          color: accent.withValues(
                                              alpha: 0.15),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Center(
                                          child: Text('${i + 1}',
                                              style: const TextStyle(
                                                  fontFamily: 'Tajawal',
                                                  fontSize: 11,
                                                  fontWeight:
                                                      FontWeight.bold,
                                                  color: accent)),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                            current.points[i],
                                            style: TextStyle(
                                                fontFamily: 'Tajawal',
                                                fontSize: 13,
                                                height: 1.7,
                                                color: textColor)),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (allDone)
                    Container(
                      margin: const EdgeInsets.only(top: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color:
                            const Color(0xFF22C55E).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: const Color(0xFF22C55E)
                                .withValues(alpha: 0.3)),
                      ),
                      child: const Column(
                        children: [
                          Text('✅', style: TextStyle(fontSize: 24)),
                          SizedBox(height: 4),
                          Text('أتممت الوضوء! تقبّل الله منك',
                              style: TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF16A34A))),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            // Bottom controls
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Row(
                children: [
                  _navBtn(Icons.arrow_forward, _step > 0,
                      () => setState(() => _step--), border),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _completed.add(_step);
                          if (_step < total - 1) _step++;
                        });
                      },
                      child: Container(
                        height: 54,
                        decoration: BoxDecoration(
                          gradient: _completed.contains(_step)
                              ? null
                              : const LinearGradient(colors: [
                                  Color(0xFF60B8D4),
                                  Color(0xFF3A8FA8)
                                ]),
                          color: _completed.contains(_step)
                              ? const Color(0xFF16A34A)
                              : null,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_completed.contains(_step)) ...[
                                const Icon(Icons.check_circle,
                                    size: 18, color: Colors.white),
                                const SizedBox(width: 6),
                              ],
                              Text(
                                  _completed.contains(_step)
                                      ? 'تم'
                                      : _step == total - 1
                                          ? 'إنهاء ✓'
                                          : 'التالي →',
                                  style: const TextStyle(
                                      fontFamily: 'Tajawal',
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _navBtn(
                      Icons.arrow_back,
                      _step < total - 1,
                      () => setState(() => _step++),
                      border),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _navBtn(
      IconData icon, bool enabled, VoidCallback onTap, Color border) {
    return Opacity(
      opacity: enabled ? 1 : 0.3,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: const Color(0xFF60B8D4).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border, width: 1.5),
          ),
          child: Icon(icon, size: 22, color: const Color(0xFF60B8D4)),
        ),
      ),
    );
  }
}
