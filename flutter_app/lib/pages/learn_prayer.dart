import 'package:flutter/material.dart';
import '../theme.dart';

/// تعلم الصلاة — port of LearnPrayer.tsx.
class LearnPrayerPage extends StatefulWidget {
  const LearnPrayerPage({super.key});

  @override
  State<LearnPrayerPage> createState() => _LearnPrayerPageState();
}

class _Step {
  final String title, position, arabic, transliteration, meaning, img;
  final String? note;
  final int? repetitions;
  final Color color;
  const _Step(this.title, this.position, this.arabic, this.transliteration,
      this.meaning, this.img, this.color,
      {this.note, this.repetitions});
}

class _Prayer {
  final String name;
  final int rakaas;
  final Color color;
  final Widget Function(double size) icon;
  const _Prayer(this.name, this.rakaas, this.color, this.icon);
}

Widget _prayIcon(_PrayerGlyph g, double size) => CustomPaint(
    size: Size(size, size), painter: _PrayerGlyphPainter(g));

enum _PrayerGlyph { fajr, duhr, asr, maghrib, isha }

class _PrayerGlyphPainter extends CustomPainter {
  final _PrayerGlyph g;
  _PrayerGlyphPainter(this.g);

  Paint _p(Color c) => Paint()
    ..color = c
    ..style = PaintingStyle.fill;

  void _line(Canvas canvas, Offset a, Offset b, Color c, double w) {
    canvas.drawLine(
        a,
        b,
        Paint()
          ..color = c
          ..strokeWidth = w
          ..strokeCap = StrokeCap.round);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 36;
    Offset o(double x, double y) => Offset(x * s, y * s);
    final white = Colors.white.withValues(alpha: 0.95);
    switch (g) {
      case _PrayerGlyph.fajr:
        // crescent: big circle with offset cutout
        final p = Path()
          ..addOval(Rect.fromCircle(center: o(18, 16), radius: 11 * s));
        final cut = Path()
          ..addOval(Rect.fromCircle(center: o(23, 11), radius: 9.5 * s));
        canvas.drawPath(
            Path.combine(PathOperation.difference, p, cut), _p(white));
        canvas.drawCircle(o(26, 8), 1.5 * s,
            _p(Colors.white.withValues(alpha: 0.7)));
        canvas.drawCircle(o(30, 13), 1 * s,
            _p(Colors.white.withValues(alpha: 0.55)));
        canvas.drawCircle(o(24, 5.5), 0.9 * s,
            _p(Colors.white.withValues(alpha: 0.6)));
        _line(canvas, o(4, 31), o(32, 31),
            Colors.white.withValues(alpha: 0.4), 1.5 * s);
      case _PrayerGlyph.duhr:
        canvas.drawCircle(o(18, 18), 8 * s, _p(white));
        final ray = Colors.white.withValues(alpha: 0.8);
        _line(canvas, o(18, 4), o(18, 8), ray, 2 * s);
        _line(canvas, o(18, 28), o(18, 32), ray, 2 * s);
        _line(canvas, o(4, 18), o(8, 18), ray, 2 * s);
        _line(canvas, o(28, 18), o(32, 18), ray, 2 * s);
        final ray2 = Colors.white.withValues(alpha: 0.65);
        _line(canvas, o(8.7, 8.7), o(11.5, 11.5), ray2, 2 * s);
        _line(canvas, o(24.5, 24.5), o(27.3, 27.3), ray2, 2 * s);
        _line(canvas, o(27.3, 8.7), o(24.5, 11.5), ray2, 2 * s);
        _line(canvas, o(11.5, 24.5), o(8.7, 27.3), ray2, 2 * s);
      case _PrayerGlyph.asr:
        canvas.drawCircle(o(18, 17), 7 * s, _p(white));
        final ray = Colors.white.withValues(alpha: 0.7);
        _line(canvas, o(18, 4), o(18, 8), ray, 2 * s);
        _line(canvas, o(28, 17), o(32, 17), ray, 2 * s);
        _line(canvas, o(4, 17), o(8, 17), ray, 2 * s);
        final ray2 = Colors.white.withValues(alpha: 0.55);
        _line(canvas, o(8.7, 7.7), o(11.5, 10.5), ray2, 2 * s);
        _line(canvas, o(27.3, 7.7), o(24.5, 10.5), ray2, 2 * s);
        _line(canvas, o(4, 29), o(32, 29),
            Colors.white.withValues(alpha: 0.4), 1.5 * s);
        final hill = Path()
          ..moveTo(11 * s, 29 * s)
          ..quadraticBezierTo(18 * s, 20 * s, 25 * s, 29 * s);
        canvas.drawPath(
            hill,
            Paint()
              ..color = Colors.white.withValues(alpha: 0.15)
              ..style = PaintingStyle.fill);
        canvas.drawPath(
            hill,
            Paint()
              ..color = Colors.white.withValues(alpha: 0.35)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1 * s);
      case _PrayerGlyph.maghrib:
        // sun clipped above horizon y=27
        canvas.save();
        canvas.clipRect(Rect.fromLTWH(0, 0, size.width, 27 * s));
        canvas.drawCircle(o(18, 27), 10 * s, _p(white));
        canvas.restore();
        final ray = Colors.white.withValues(alpha: 0.75);
        _line(canvas, o(18, 4), o(18, 9), ray, 2 * s);
        _line(canvas, o(4, 18), o(9, 18), ray, 2 * s);
        _line(canvas, o(27, 18), o(32, 18), ray, 2 * s);
        final ray2 = Colors.white.withValues(alpha: 0.55);
        _line(canvas, o(7.5, 8.5), o(11, 12), ray2, 2 * s);
        _line(canvas, o(28.5, 8.5), o(25, 12), ray2, 2 * s);
        _line(canvas, o(2, 27), o(34, 27),
            Colors.white.withValues(alpha: 0.6), 1.5 * s);
      case _PrayerGlyph.isha:
        canvas.drawCircle(o(18, 18), 9 * s,
            _p(Colors.white.withValues(alpha: 0.9)));
        canvas.drawCircle(o(22, 14), 5.5 * s,
            _p(Colors.white.withValues(alpha: 0.12)));
        canvas.drawCircle(o(28, 8), 1.3 * s,
            _p(Colors.white.withValues(alpha: 0.75)));
        canvas.drawCircle(o(9, 7), 0.9 * s,
            _p(Colors.white.withValues(alpha: 0.6)));
        canvas.drawCircle(o(30, 22), 1 * s,
            _p(Colors.white.withValues(alpha: 0.55)));
        canvas.drawCircle(o(6, 26), 0.8 * s,
            _p(Colors.white.withValues(alpha: 0.5)));
        canvas.drawCircle(o(26, 28), 1.1 * s,
            _p(Colors.white.withValues(alpha: 0.6)));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Mosque icon (white silhouette) — port of MosqueIcon.
class _MosquePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 44;
    final white = Paint()..color = Colors.white.withValues(alpha: 0.88);
    final solid = Paint()..color = Colors.white;
    Rect r(double x, double y, double w, double h) =>
        Rect.fromLTWH(x * s, y * s, w * s, h * s);
    // minarets
    canvas.drawRRect(
        RRect.fromRectAndRadius(r(3, 14, 5, 24), Radius.circular(1.5 * s)),
        white);
    canvas.drawRRect(
        RRect.fromRectAndRadius(r(36, 14, 5, 24), Radius.circular(1.5 * s)),
        white);
    // minaret tops
    for (final x in [2.0, 35.0]) {
      final top = Path()
        ..moveTo(x * s, 10.5 * s)
        ..lineTo((x + 7) * s, 10.5 * s)
        ..cubicTo((x + 7) * s, 12.5 * s, (x + 5.5) * s, 14 * s,
            (x + 3.5) * s, 14 * s)
        ..cubicTo((x + 1.5) * s, 14 * s, x * s, 12.5 * s, x * s, 10.5 * s)
        ..close();
      canvas.drawPath(top, white);
    }
    canvas.drawRRect(
        RRect.fromRectAndRadius(r(4.5, 7, 2, 4), Radius.circular(1 * s)),
        white);
    canvas.drawRRect(
        RRect.fromRectAndRadius(r(37.5, 7, 2, 4), Radius.circular(1 * s)),
        white);
    canvas.drawCircle(Offset(5.5 * s, 6.5 * s), 1.2 * s,
        Paint()..color = Colors.white.withValues(alpha: 0.7));
    canvas.drawCircle(Offset(38.5 * s, 6.5 * s), 1.2 * s,
        Paint()..color = Colors.white.withValues(alpha: 0.7));
    // base + dome
    canvas.drawRRect(
        RRect.fromRectAndRadius(r(8, 28, 28, 10), Radius.circular(1 * s)),
        solid);
    final dome = Path()
      ..moveTo(8 * s, 28 * s)
      ..quadraticBezierTo(8 * s, 14 * s, 22 * s, 14 * s)
      ..quadraticBezierTo(36 * s, 14 * s, 36 * s, 28 * s)
      ..close();
    canvas.drawPath(dome, solid);
    // door
    final door = Path()
      ..moveTo(17 * s, 38 * s)
      ..lineTo(17 * s, 32 * s)
      ..quadraticBezierTo(17 * s, 28 * s, 22 * s, 28 * s)
      ..quadraticBezierTo(27 * s, 28 * s, 27 * s, 32 * s)
      ..lineTo(27 * s, 38 * s)
      ..close();
    canvas.drawPath(
        door, Paint()..color = Colors.black.withValues(alpha: 0.25));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Tashahhud hand-position guide (step 12) — port of the two hand SVGs.
class _HandsPainter extends CustomPainter {
  final bool right; // right hand = fist + index; left = flat open
  _HandsPainter(this.right);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 80;
    final skin = Paint()..color = const Color(0xFFE8C9A0);
    final outline = Paint()
      ..color = const Color(0xFFC8A070)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * s;
    Rect rc(double x, double y, double w, double h) =>
        Rect.fromLTWH(x * s, y * s, w * s, h * s);
    void rrect(double x, double y, double w, double h, double rad) {
      final rr = RRect.fromRectAndRadius(rc(x, y, w, h), Radius.circular(rad * s));
      canvas.drawRRect(rr, skin);
      canvas.drawRRect(rr, outline);
    }

    // forearm (shared)
    rrect(28, 58, 24, 28, 10);
    if (right) {
      // fist
      rrect(22, 36, 36, 30, 12);
      // thumb
      final thumb = Path()
        ..moveTo(22 * s, 50 * s)
        ..quadraticBezierTo(14 * s, 48 * s, 14 * s, 42 * s)
        ..quadraticBezierTo(14 * s, 37 * s, 20 * s, 37 * s);
      canvas.drawPath(
          thumb,
          Paint()
            ..color = const Color(0xFFC8A070)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4 * s
            ..strokeCap = StrokeCap.round);
      // folded fingers
      for (final f in [(32.0, 36.0, 36.0, 30.0), (40.0, 36.0, 44.0, 29.0)]) {
        final p = Path()
          ..moveTo(f.$1 * s, f.$2 * s)
          ..quadraticBezierTo(f.$1 * s, f.$4 * s, f.$3 * s, f.$4 * s);
        canvas.drawPath(
            p,
            Paint()
              ..color = const Color(0xFFC8A070)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3 * s
              ..strokeCap = StrokeCap.round);
      }
      // index finger at 45°
      canvas.drawLine(
          Offset(28 * s, 38 * s),
          Offset(14 * s, 18 * s),
          Paint()
            ..color = const Color(0xFFE8C9A0)
            ..strokeWidth = 9 * s
            ..strokeCap = StrokeCap.round);
      canvas.drawLine(
          Offset(28 * s, 38 * s),
          Offset(14 * s, 18 * s),
          Paint()
            ..color = const Color(0xFFC8A070)
            ..strokeWidth = 1.5 * s
            ..strokeCap = StrokeCap.round);
      canvas.drawCircle(Offset(13 * s, 17 * s), 4.5 * s, skin);
      canvas.drawCircle(Offset(13 * s, 17 * s), 4.5 * s, outline);
    } else {
      // flat palm
      rrect(18, 28, 44, 32, 12);
      rrect(20, 14, 8, 16, 4);
      rrect(31, 11, 8, 19, 4);
      rrect(42, 12, 8, 18, 4);
      rrect(52, 15, 7, 15, 3.5);
      final thumb = Path()
        ..moveTo(18 * s, 35 * s)
        ..quadraticBezierTo(10 * s, 32 * s, 10 * s, 26 * s)
        ..quadraticBezierTo(10 * s, 20 * s, 16 * s, 20 * s);
      canvas.drawPath(
          thumb,
          Paint()
            ..color = const Color(0xFFC8A070)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4 * s
            ..strokeCap = StrokeCap.round);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LearnPrayerPageState extends State<LearnPrayerPage> {
  static const _steps = <_Step>[
    _Step('النية', 'قيام', 'نويتُ أن أصلي', 'Nawaytu an uṣallī',
        'أنوي الصلاة بقلبك — ولا تُلفظ النية',
        'assets/images/prayer/step-01-niyyah.webp', Color(0xFF2D6A4F),
        note: 'النية محلها القلب فقط، ولا يشترط التلفظ بها'),
    _Step('تكبيرة الإحرام', 'قيام — يرفع يديه', 'اللَّهُ أَكْبَرُ',
        'Allāhu Akbar', 'الله أكبر',
        'assets/images/prayer/step-02-takbir.webp', Color(0xFF1E4D7B),
        note: 'يرفع يديه حذو منكبيه أو شحمتي أذنيه عند التكبير'),
    _Step(
        'دعاء الاستفتاح',
        'قيام — سنة',
        'سُبْحَانَكَ اللَّهُمَّ وَبِحَمْدِكَ، وَتَبَارَكَ اسْمُكَ، وَتَعَالَى جَدُّكَ، وَلَا إِلَهَ غَيْرُكَ',
        'Subḥānaka Allāhumma wa biḥamdik, wa tabāraka ismuk, wa taʿālā jadduk, wa lā ilāha ghayruk',
        'سبحانك اللهم وبحمدك، وتبارك اسمك، وتعالى جدك، ولا إله غيرك',
        'assets/images/prayer/step-03-istiftah.webp', Color(0xFF4A2A7A),
        note: 'دعاء مستحب في أول كل صلاة — يُقرأ في السر'),
    _Step(
        'التعوذ والبسملة',
        'قيام',
        'أَعُوذُ بِاللَّهِ مِنَ الشَّيْطَانِ الرَّجِيمِ ۝ بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
        'Aʿūdhu billāhi min ash-shayṭān ir-rajīm · Bismillāh ir-Raḥmān ir-Raḥīm',
        'أعوذ بالله من الشيطان الرجيم — بسم الله الرحمن الرحيم',
        'assets/images/prayer/step-04-basmala.webp', Color(0xFF7A3A1E),
        note: 'يُقرأ سراً في الصلاة الجهرية وسراً في السرية'),
    _Step(
        'قراءة الفاتحة',
        'قيام — ركن',
        'ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ ۝ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ ۝ مَٰلِكِ يَوْمِ ٱلدِّينِ ۝ إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ ۝ ٱهْدِنَا ٱلصِّرَٰطَ ٱلْمُسْتَقِيمَ ۝ صِرَٰطَ ٱلَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ ٱلْمَغْضُوبِ عَلَيْهِمْ وَلَا ٱلضَّآلِّينَ',
        'Al-ḥamdu lillāhi rabb il-ʿālamīn...',
        'سورة الفاتحة كاملة — ركن من أركان الصلاة',
        'assets/images/prayer/step-05-fatiha.webp', Color(0xFF2D6A4F),
        note: 'لا صلاة لمن لم يقرأ بفاتحة الكتاب — ثم يقول: آمين'),
    _Step(
        'قراءة سورة قصيرة',
        'قيام — سنة',
        'قُلْ هُوَ ٱللَّهُ أَحَدٌ ۝ ٱللَّهُ ٱلصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُۥ كُفُوًا أَحَدٌ',
        'Qul huwa Allāhu aḥad...',
        'سورة الإخلاص — مثال على السورة القصيرة',
        'assets/images/prayer/step-06-surah.webp', Color(0xFF5C3A7A),
        note: 'في الركعة الأولى والثانية فقط — يمكن قراءة أي سورة'),
    _Step('الركوع', 'ركوع — ركن', 'سُبْحَانَ رَبِّيَ الْعَظِيمِ',
        'Subḥāna Rabbiya al-ʿAẓīm', 'سبحان ربي العظيم',
        'assets/images/prayer/step-07-ruku.webp', Color(0xFF1A5C5C),
        note: 'يكبّر عند الانحناء، ويضع يديه على ركبتيه، وتستوي ظهره',
        repetitions: 3),
    _Step(
        'الاعتدال من الركوع',
        'قيام — ركن',
        'سَمِعَ اللَّهُ لِمَنْ حَمِدَهُ ۝ رَبَّنَا وَلَكَ الْحَمْدُ، حَمْدًا كَثِيرًا طَيِّبًا مُبَارَكًا فِيهِ',
        'Samiʿa Allāhu liman ḥamidah · Rabbanā wa laka al-ḥamd',
        'سمع الله لمن حمده — ربنا ولك الحمد',
        'assets/images/prayer/step-08-itidal.webp', Color(0xFF6B3A0F),
        note: 'يرفع من الركوع قائلاً «سمع الله لمن حمده» ثم يكمل الدعاء'),
    _Step('السجدة الأولى', 'سجود — ركن', 'سُبْحَانَ رَبِّيَ الْأَعْلَى',
        'Subḥāna Rabbiya al-Aʿlā', 'سبحان ربي الأعلى',
        'assets/images/prayer/step-09-sujood1.webp', Color(0xFF3A1A5C),
        note: 'يسجد على سبعة أعضاء: الجبهة+الأنف، الكفّان، الركبتان، أطراف القدمين',
        repetitions: 3),
    _Step('الجلوس بين السجدتين', 'جلوس', 'رَبِّ اغْفِرْ لِي، رَبِّ اغْفِرْ لِي',
        'Rabb ighfir lī, Rabb ighfir lī', 'ربِّ اغفر لي',
        'assets/images/prayer/step-10-julus.webp', Color(0xFF7A3A1E),
        note: 'يجلس مفترشاً بين السجدتين ثم يسجد مرة ثانية'),
    _Step('السجدة الثانية', 'سجود — ركن', 'سُبْحَانَ رَبِّيَ الْأَعْلَى',
        'Subḥāna Rabbiya al-Aʿlā', 'سبحان ربي الأعلى',
        'assets/images/prayer/step-11-sujood2.webp', Color(0xFF3A1A5C),
        note: 'ثم يقوم للركعة التالية مكبِّراً، ويفعل مثل ذلك في كل ركعة',
        repetitions: 3),
    _Step(
        'التشهد الأخير',
        'جلوس — ركن',
        'التَّحِيَّاتُ لِلَّهِ وَالصَّلَوَاتُ وَالطَّيِّبَاتُ، السَّلَامُ عَلَيْكَ أَيُّهَا النَّبِيُّ وَرَحْمَةُ اللَّهِ وَبَرَكَاتُهُ، السَّلَامُ عَلَيْنَا وَعَلَى عِبَادِ اللَّهِ الصَّالِحِينَ، أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ',
        'At-taḥiyyātu lillāh waṣ-ṣalawātu waṭ-ṭayyibāt...',
        'التحيات لله — يُرفع السبّابة عند الشهادة',
        'assets/images/prayer/step-12-tashahhud.webp', Color(0xFF1E4D2B),
        note: 'في آخر ركعة يجلس جلسةً للتشهد ثم يُكمل الصلاة الإبراهيمية'),
    _Step(
        'الصلاة الإبراهيمية',
        'جلوس — بعد التشهد',
        'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ، كَمَا صَلَّيْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ، إِنَّكَ حَمِيدٌ مَجِيدٌ',
        'Allāhumma ṣalli ʿalā Muḥammad wa ʿalā āli Muḥammad...',
        'اللهم صلِّ على محمد وعلى آل محمد',
        'assets/images/prayer/step-13-salawat.webp', Color(0xFF0F3D2E),
        note: 'ثم يتعوذ ويدعو بما شاء قبل التسليم'),
    _Step('التسليم', 'جلوس — ركن', 'السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللَّهِ',
        'As-salāmu ʿalaykum wa raḥmatullāh', 'السلام عليكم ورحمة الله',
        'assets/images/prayer/step-14-tasleem.webp', Color(0xFF4A1E2A),
        note: 'يلتفت يميناً ثم يساراً — وبهذا تنتهي الصلاة'),
  ];

  late final List<_Prayer> _prayers = [
    _Prayer('الفجر', 2, const Color(0xFF1E3A5C),
        (sz) => _prayIcon(_PrayerGlyph.fajr, sz)),
    _Prayer('الظهر', 4, const Color(0xFF8B6340),
        (sz) => _prayIcon(_PrayerGlyph.duhr, sz)),
    _Prayer('العصر', 4, const Color(0xFF7A3A1E),
        (sz) => _prayIcon(_PrayerGlyph.asr, sz)),
    _Prayer('المغرب', 3, const Color(0xFF5C2D6E),
        (sz) => _prayIcon(_PrayerGlyph.maghrib, sz)),
    _Prayer('العشاء', 4, const Color(0xFF0F2D4D),
        (sz) => _prayIcon(_PrayerGlyph.isha, sz)),
  ];

  int _step = 0;
  int? _selectedPrayer;

  @override
  void initState() {
    super.initState();
    // Screenshot/demo helper: ?step=N opens the step screen directly.
    final st = int.tryParse(Uri.base.queryParameters['step'] ?? '');
    if (st != null && st >= 1 && st <= _steps.length) {
      _selectedPrayer = 0;
      _step = st - 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final bg = dark ? const Color(0xFF0A1F16) : const Color(0xFFFDFAF5);
    final cardBg = dark ? const Color(0xFF0F2A1F) : Colors.white;
    final border = dark
        ? const Color(0xFFC19A6B).withValues(alpha: 0.2)
        : const Color(0xFFC19A6B).withValues(alpha: 0.25);
    final textColor =
        dark ? const Color(0xFFE8D8B0) : const Color(0xFF3D2A0E);
    final mutedColor = textColor.withValues(alpha: dark ? 0.5 : 0.45);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: _selectedPrayer == null
            ? _selector(bg, cardBg, border, textColor, mutedColor)
            : _stepScreen(
                dark, cardBg, border, textColor, mutedColor),
      ),
    );
  }

  Widget _selector(Color bg, Color cardBg, Color border, Color textColor,
      Color mutedColor) {
    final total = _steps.length;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFC19A6B).withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.arrow_forward,
                      size: 18, color: Color(0xFFC19A6B)),
                ),
              ),
              const SizedBox(width: 12),
              Text('تعلم الصلاة',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: textColor)),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              // Intro
              Container(
                padding: const EdgeInsets.all(20),
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFF2D6A4F), Color(0xFF1B4332)],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CustomPaint(
                        size: const Size(44, 44), painter: _MosquePainter()),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('خطوات الصلاة كاملة',
                              style: TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white)),
                          SizedBox(height: 4),
                          Text(
                              'دليل مفصل لكل خطوة في الصلاة مع النص العربي والتشكيل والشرح — مناسب للمسلم الجديد والمراجع',
                              style: TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 12,
                                  height: 1.7,
                                  color: Color(0xBFFFFFFF))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                  'اختار الصلاة لمعرفة عدد ركعاتها — الخطوات واحدة لكل الصلوات',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: mutedColor)),
              const SizedBox(height: 12),
              for (var i = 0; i < _prayers.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _selectedPrayer = i;
                      _step = 0;
                    }),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _prayers[i].color,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.12)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                                child: _prayers[i].icon(32)),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text('صلاة ${_prayers[i].name}',
                                    style: const TextStyle(
                                        fontFamily: 'Tajawal',
                                        fontSize: 17,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white)),
                                Text('${_prayers[i].rakaas} ركعات',
                                    style: const TextStyle(
                                        fontFamily: 'Tajawal',
                                        fontSize: 12,
                                        color: Color(0xA6FFFFFF))),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_left,
                              size: 20, color: Color(0x80FFFFFF)),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              Text('الخطوات ($total خطوة)',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: mutedColor)),
              const SizedBox(height: 10),
              for (var i = 0; i < _steps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _selectedPrayer = 0;
                      _step = i;
                    }),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color:
                                  _steps[i].color.withValues(alpha: 0.13),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Image.asset(_steps[i].img,
                                fit: BoxFit.cover,
                                alignment: Alignment.topCenter),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(_steps[i].title,
                                style: TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: textColor)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFC19A6B)
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                                _steps[i].position.split(' — ')[0],
                                style: const TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontSize: 10,
                                    color: Color(0xFFC19A6B))),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stepScreen(bool dark, Color cardBg, Color border, Color textColor,
      Color mutedColor) {
    final prayer = _prayers[_selectedPrayer!];
    final current = _steps[_step];
    final total = _steps.length;
    return Column(
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () => setState(() => _selectedPrayer = null),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFC19A6B).withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.arrow_forward,
                      size: 18, color: Color(0xFFC19A6B)),
                ),
              ),
              Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: prayer.color,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(child: prayer.icon(18)),
                      ),
                      const SizedBox(width: 8),
                      Text('صلاة ${prayer.name}',
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: textColor)),
                    ],
                  ),
                  Text('خطوة ${_step + 1} من $total',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 11,
                          color: mutedColor)),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFC19A6B).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('${prayer.rakaas} ركعات',
                    style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFC19A6B))),
              ),
            ],
          ),
        ),
        // Progress
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          height: 6,
          decoration: BoxDecoration(
            color: const Color(0xFFC19A6B).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(3),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerRight,
            widthFactor: (_step + 1) / total,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: [const Color(0xFFC19A6B), current.color]),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
        // Dots
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 24),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 4,
            runSpacing: 4,
            children: [
              for (var i = 0; i < total; i++)
                GestureDetector(
                  onTap: () => setState(() => _step = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: i == _step ? 16 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: i == _step
                          ? const Color(0xFFC19A6B)
                          : i < _step
                              ? _steps[i].color
                              : const Color(0xFFC19A6B)
                                  .withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
            ],
          ),
        ),
        // Card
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
                      height: 220,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: dark
                              ? [
                                  current.color.withValues(alpha: 0.33),
                                  const Color(0xFF0A1F16)
                                ]
                              : [
                                  current.color.withValues(alpha: 0.13),
                                  const Color(0xFFFDFAF5)
                                ],
                        ),
                      ),
                      child: Stack(
                        children: [
                          Center(
                            child: Opacity(
                              opacity: 0.15,
                              child: Container(
                                width: 190,
                                height: 190,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(colors: [
                                    current.color,
                                    current.color.withValues(alpha: 0),
                                  ]),
                                ),
                              ),
                            ),
                          ),
                          Center(
                            child: Image.asset(current.img,
                                height: 200, fit: BoxFit.contain),
                          ),
                          Positioned(
                            top: 12,
                            right: 12,
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: current.color,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                      color: current.color
                                          .withValues(alpha: 0.53),
                                      blurRadius: 12,
                                      offset: const Offset(0, 2))
                                ],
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
                          Positioned(
                            bottom: 12,
                            right: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color:
                                    Colors.black.withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                  current.position.split(' — ')[0],
                                  style: const TextStyle(
                                      fontFamily: 'Tajawal',
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Title
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                      child: Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(current.title,
                                style: TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: textColor)),
                          ),
                          if (current.position.contains('ركن'))
                            _tag('ركن', const Color(0xFFEF4444)),
                          if (current.position.contains('سنة'))
                            _tag('سنة', const Color(0xFFC19A6B)),
                        ],
                      ),
                    ),
                    // Arabic box
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFC19A6B)
                            .withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: border),
                      ),
                      child: Column(
                        children: [
                          if (current.repetitions != null)
                            Padding(
                              padding:
                                  const EdgeInsets.only(bottom: 6),
                              child: Text(
                                  '× ${current.repetitions} مرات',
                                  style: const TextStyle(
                                      fontFamily: 'Tajawal',
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFC19A6B))),
                            ),
                          Text(current.arabic,
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                  fontFamily: 'Scheherazade New',
                                  fontSize:
                                      current.arabic.length > 100
                                          ? 16
                                          : 19,
                                  height: 2.2,
                                  color: textColor)),
                          const SizedBox(height: 6),
                          Text(current.transliteration,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 11,
                                  fontStyle: FontStyle.italic,
                                  color: mutedColor)),
                          const SizedBox(height: 4),
                          Text(current.meaning,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 11,
                                  color: mutedColor)),
                        ],
                      ),
                    ),
                    // Tashahhud hands guide (step 12)
                    if (_step == 11)
                      Container(
                        margin:
                            const EdgeInsets.fromLTRB(20, 0, 20, 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E4D2B)
                              .withValues(alpha: dark ? 0.18 : 0.07),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: const Color(0xFF1E4D2B)
                                  .withValues(alpha: 0.25)),
                        ),
                        child: Column(
                          children: [
                            const Text('وضع اليدين في التشهد',
                                style: TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1E4D2B))),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              crossAxisAlignment:
                                  CrossAxisAlignment.end,
                              children: [
                                _handCol(true, 'اليد اليمنى',
                                    'قبضة + سبابة ممتدة'),
                                const SizedBox(width: 24),
                                _handCol(false, 'اليد اليسرى',
                                    'مفتوحة مبسوطة'),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Text(
                                'كلتا اليدين على الركبتين — السبابة اليمنى ترفع عند قول «إلا الله»',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontSize: 10,
                                    color: Color(0xA61E4D2B))),
                          ],
                        ),
                      ),
                    // Note
                    if (current.note != null)
                      Container(
                        margin:
                            const EdgeInsets.fromLTRB(20, 0, 20, 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFC19A6B)
                              .withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: const Color(0xFFC19A6B)
                                  .withValues(alpha: 0.18)),
                        ),
                        child: Row(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.info_outline,
                                size: 16, color: Color(0xFFC19A6B)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(current.note!,
                                  style: TextStyle(
                                      fontFamily: 'Tajawal',
                                      fontSize: 12,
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
        // Controls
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
                    if (_step < total - 1) {
                      setState(() => _step++);
                    } else {
                      setState(() => _selectedPrayer = null);
                    }
                  },
                  child: Container(
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        current.color,
                        const Color(0xFFC19A6B)
                      ]),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                          _step == total - 1
                              ? 'انتهت الصلاة ✓'
                              : 'التالي — ${_steps[_step + 1].title} →',
                          style: const TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _navBtn(Icons.arrow_back, _step < total - 1,
                  () => setState(() => _step++), border),
            ],
          ),
        ),
      ],
    );
  }

  Widget _handCol(bool right, String label, String sub) {
    return Column(
      children: [
        CustomPaint(
            size: const Size(80, 90), painter: _HandsPainter(right)),
        const SizedBox(height: 4),
        Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E4D2B))),
        Text(sub,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 9,
                color: Color(0x991E4D2B))),
      ],
    );
  }

  Widget _tag(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.27)),
      ),
      child: Text(label,
          style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color)),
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
            color: const Color(0xFFC19A6B).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border, width: 1.5),
          ),
          child: Icon(icon, size: 22, color: const Color(0xFFC19A6B)),
        ),
      ),
    );
  }
}
