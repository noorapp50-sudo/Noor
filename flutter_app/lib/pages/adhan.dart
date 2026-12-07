import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../notifications_service.dart';
import '../theme.dart';

final GlobalKey<NavigatorState> appNavKey = GlobalKey<NavigatorState>();

const _ar = {
  'Fajr': 'الفجر',
  'Dhuhr': 'الظهر',
  'Asr': 'العصر',
  'Maghrib': 'المغرب',
  'Isha': 'العشاء',
};

/// Cinematic adhan screen: slow light rays, big prayer name, play/stop adhan.
class AdhanPage extends StatefulWidget {
  final String prayer;
  final bool autoPlay;
  const AdhanPage({super.key, required this.prayer, this.autoPlay = false});
  @override
  State<AdhanPage> createState() => _AdhanPageState();
}

class _AdhanPageState extends State<AdhanPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 12))
        ..repeat();
  final AudioPlayer _p = AudioPlayer();
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _p.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playing = false);
    });
    if (widget.autoPlay) _toggle();
  }

  Future<void> _toggle() async {
    if (_playing) {
      await _p.stop();
      setState(() => _playing = false);
    } else {
      final v = await NoorNotifications.adhanVoiceFor(widget.prayer);
      await _p.play(AssetSource('audio/adhan/$v.ogg'));
      setState(() => _playing = true);
    }
  }

  @override
  void dispose() {
    _p.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = _ar[widget.prayer] ?? widget.prayer;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Stack(fit: StackFit.expand, children: [
          Image.asset('assets/images/splash_dome.webp',
              fit: BoxFit.cover, alignment: const Alignment(0, 0.35)),
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.0, 0.38, 0.62, 1.0],
                  colors: [Color(0xFF05060F), Color(0xDD120D1C), Color(0x55120D1C), Color(0xD90E0904)]),
            ),
          ),
          AnimatedBuilder(
            animation: _c,
            builder: (_, __) => CustomPaint(painter: _RaysPainter(_c.value)),
          ),
          SafeArea(
            child: Column(children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                    icon: const Icon(Icons.close, color: Color(0xCCE8D9B8)),
                    onPressed: () => Navigator.pop(context)),
              ),
              const Spacer(flex: 2),
              const Text('حان الآن موعد أذان',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 18,
                      color: Color(0xCCE8D9B8))),
              const SizedBox(height: 6),
              Text(name,
                  style: const TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 84,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFF1D9A6),
                      shadows: [Shadow(color: Color(0x88E0A64A), blurRadius: 32)])),
              const SizedBox(height: 10),
              const Text('حيّ على الصلاة، حيّ على الفلاح',
                  style: TextStyle(
                      fontFamily: 'Amiri', fontSize: 20, color: Color(0xAAE8D9B8))),
              const Spacer(flex: 3),
              GestureDetector(
                onTap: _toggle,
                child: Container(
                  width: 78,
                  height: 78,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [Color(0xFFE0BC85), Color(0xFF7A5020)]),
                    boxShadow: [
                      BoxShadow(
                          color: Color(0x66C19A6B), blurRadius: 28, offset: Offset(0, 6))
                    ],
                  ),
                  child: Icon(
                      _playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
                      size: 46,
                      color: const Color(0xFF1A1208)),
                ),
              ),
              const SizedBox(height: 10),
              Text(_playing ? 'إيقاف الأذان' : 'تشغيل الأذان',
                  style: const TextStyle(
                      fontFamily: 'Tajawal', fontSize: 13, color: Color(0xAAE8D9B8))),
              const SizedBox(height: 40),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _RaysPainter extends CustomPainter {
  final double t;
  _RaysPainter(this.t);
  @override
  void paint(Canvas canvas, Size s) {
    final c = Offset(s.width / 2, s.height * 0.12);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(t * 2 * pi);
    for (var i = 0; i < 14; i++) {
      final a = i * 2 * pi / 14;
      final path = Path()
        ..moveTo(0, 0)
        ..lineTo(cos(a - 0.05) * s.height, sin(a - 0.05) * s.height)
        ..lineTo(cos(a + 0.05) * s.height, sin(a + 0.05) * s.height)
        ..close();
      canvas.drawPath(
          path,
          Paint()
            ..shader = RadialGradient(
                    colors: const [Color(0x14F1D9A6), Color(0x00F1D9A6)],
                    radius: 1.0)
                .createShader(Rect.fromCircle(center: Offset.zero, radius: s.height)));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RaysPainter o) => true;
}

/// "Why didn't my adhan fire?" checklist.
class AdhanDiagnosticPage extends StatefulWidget {
  const AdhanDiagnosticPage({super.key});
  @override
  State<AdhanDiagnosticPage> createState() => _AdhanDiagnosticPageState();
}

class _AdhanDiagnosticPageState extends State<AdhanDiagnosticPage> {
  List<(String, bool, String)>? _r;
  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    final r = await NoorNotifications.instance.diagnose();
    if (mounted) setState(() => _r = r);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: NoorColors.bgA,
        appBar: AppBar(
          backgroundColor: NoorColors.bgA,
          foregroundColor: const Color(0xFFE8D9B8),
          title: const Text('لماذا لم يعمل الأذان؟',
              style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
          actions: [
            IconButton(icon: const Icon(Icons.refresh), onPressed: _run),
          ],
        ),
        body: _r == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.all(16), children: [
                for (final e in _r!)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: NoorColors.panel,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: e.$2 ? const Color(0x55C19A6B) : const Color(0x99D9534F)),
                    ),
                    child: Row(children: [
                      Icon(e.$2 ? Icons.check_circle : Icons.error,
                          color: e.$2 ? const Color(0xFFC19A6B) : const Color(0xFFD9534F)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(e.$1,
                                  style: const TextStyle(
                                      fontFamily: 'Tajawal',
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFE8D9B8))),
                              const SizedBox(height: 3),
                              Text(e.$3,
                                  style: const TextStyle(
                                      fontFamily: 'Tajawal',
                                      fontSize: 12,
                                      color: Color(0xAAC19A6B))),
                            ]),
                      ),
                    ]),
                  ),
                const SizedBox(height: 8),
                const Text(
                    'لو كل شيء سليم والأذان لسه مش بيشتغل: استثنِ نور من توفير البطارية في إعدادات الجهاز، وتأكد إن وضع عدم الإزعاج مش مانع التنبيهات.',
                    style: TextStyle(
                        fontFamily: 'Tajawal', fontSize: 12, height: 1.7, color: Color(0x99C19A6B))),
              ]),
      ),
    );
  }
}


/// Choose the adhan voice (Makkah, Madinah, classic) and the Fajr variant.
class AdhanVoicePage extends StatefulWidget {
  final VoidCallback? onChanged;
  const AdhanVoicePage({super.key, this.onChanged});
  @override
  State<AdhanVoicePage> createState() => _AdhanVoicePageState();
}

class _AdhanVoicePageState extends State<AdhanVoicePage> {
  final AudioPlayer _p = AudioPlayer();
  String _voice = 'qatami';
  bool _fajrSpecial = true;
  String? _playing;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((pr) {
      if (!mounted) return;
      setState(() {
        _voice = pr.getString('adhan_voice') ?? 'qatami';
        if (_voice == 'afasy_fajr') _voice = 'qatami';
        _fajrSpecial = (pr.getString('adhan_fajr_special') ?? 'on') == 'on';
      });
    });
    _p.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playing = null);
    });
  }

  @override
  void dispose() {
    _p.dispose();
    super.dispose();
  }

  Future<void> _save(String k, String v) async {
    final pr = await SharedPreferences.getInstance();
    await pr.setString(k, v);
    widget.onChanged?.call();
  }

  Future<void> _preview(String id) async {
    if (_playing == id) {
      await _p.stop();
      setState(() => _playing = null);
      return;
    }
    await _p.stop();
    setState(() => _playing = id);
    await _p.play(AssetSource('audio/adhan/$id.ogg'));
  }

  Widget _row(String id) {
    final info = NoorNotifications.adhanVoices[id]!;
    final selected = id == _voice;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: context.noorCard.withValues(alpha: NoorColors.cardOpacity),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: selected
                ? NoorColors.primary
                : context.noorBorder.withValues(alpha: 0.5),
            width: selected ? 1.6 : 1),
      ),
      child: ListTile(
        onTap: id == 'afasy_fajr'
            ? null
            : () {
                setState(() => _voice = id);
                _save('adhan_voice', id);
              },
        leading: id == 'afasy_fajr'
            ? Icon(Icons.nightlight_round, color: NoorColors.primary)
            : Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: NoorColors.primary),
        title: Text(info.$1,
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontWeight: FontWeight.bold,
                color: context.noorFg)),
        subtitle: Text(info.$2,
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 11,
                color: context.noorMutedFg)),
        trailing: IconButton(
          icon: Icon(_playing == id ? Icons.stop_circle : Icons.play_circle,
              size: 32, color: NoorColors.primary),
          onPressed: () => _preview(id),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('صوت الأذان',
              style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final id in NoorNotifications.adhanVoices.keys)
              if (id != 'afasy_fajr') _row(id),
            const SizedBox(height: 8),
            SwitchListTile(
              value: _fajrSpecial,
              activeColor: NoorColors.primary,
              onChanged: (v) {
                setState(() => _fajrSpecial = v);
                _save('adhan_fajr_special', v ? 'on' : 'off');
              },
              title: Text('أذان خاص بالفجر (الصلاة خير من النوم)',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontWeight: FontWeight.bold,
                      color: context.noorFg)),
            ),
            _row('afasy_fajr'),
            const SizedBox(height: 12),
            Text(
                'التسجيلات مفتوحة الترخيص ومصدر كل واحد مكتوب تحته. يتغير الصوت من تنبيه الصلاة القادم.',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 12,
                    color: context.noorMutedFg)),
          ],
        ),
      ),
    );
  }
}
