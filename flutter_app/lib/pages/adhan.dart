import 'dart:io';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../adhan_player.dart';
import '../notifications_service.dart';
import '../theme.dart';
import '../ui_kit.dart';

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
  /// Off in render tests, where there is no audio host to talk to.
  static bool audioEnabled = true;
  /// Render tests pin the clock; the app leaves this null and shows the time.
  final String? timeLabel;
  const AdhanPage({super.key, required this.prayer, this.timeLabel});
  @override
  State<AdhanPage> createState() => _AdhanPageState();
}

class _AdhanPageState extends State<AdhanPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 12))
        ..repeat();
  late final AudioPlayer? _p = AdhanPage.audioEnabled ? AudioPlayer() : null;
  bool _viaService = false;

  @override
  void initState() {
    super.initState();
    // the screen opens because it is prayer time: the adhan starts by itself
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  /// Plays the adhan once, for this screen. On Android it goes through the
  /// foreground service, which is the only path that plays the full adhan and
  /// can be stopped. If the alarm that opened this screen already started it,
  /// it is left alone rather than restarted from the beginning.
  Future<void> _start() async {
    if (!AdhanPage.audioEnabled) return;
    final v = await NoorNotifications.adhanVoiceFor(widget.prayer);
    if (Platform.isAndroid) {
      _viaService = true;
      if (await AdhanPlayer.isPlaying()) return;
      if (await AdhanPlayer.play(v, label: 'أذان ${_ar[widget.prayer] ?? ''}')) {
        return;
      }
      _viaService = false;
    }
    try {
      await _p?.play(AssetSource('audio/adhan/$v.ogg'));
    } catch (_) {}
  }

  @override
  void dispose() {
    // closing the screen ends the adhan; it must not keep playing behind it
    if (_viaService) {
      AdhanPlayer.stop();
    } else {
      _p?.stop();
    }
    _p?.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = _ar[widget.prayer] ?? widget.prayer;
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= 600;
    // one scale factor for type, spacing and the button, so the same layout
    // reads properly on a phone and on a tablet
    final k = wide ? 1.70 : (size.width / 411).clamp(0.85, 1.10);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Stack(fit: StackFit.expand, children: [
          Image.asset('assets/images/splash_dome.webp',
              fit: BoxFit.cover,
              alignment: Alignment(0, wide ? 0.35 : 0.12)),
          // one smooth scrim: dark enough at the top and the bottom that the
          // words read, light enough in between that the photo still shows
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.0, 0.26, 0.60, 1.0],
                  colors: [Color(0xE6070910), Color(0xB0000000), Color(0xBD000000), Color(0xF2070402)]),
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
                child: Padding(
                  padding: EdgeInsets.only(right: 6 * k, top: 4 * k),
                  child: Material(
                    color: const Color(0x33000000),
                    shape: const CircleBorder(),
                    child: IconButton(
                        iconSize: 24 * k,
                        icon: const Icon(Icons.close, color: Color(0xE6E8D9B8)),
                        onPressed: () => Navigator.pop(context)),
                  ),
                ),
              ),
              const Spacer(flex: 6),
              Text('حان الآن موعد أذان',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 17 * k,
                      letterSpacing: 0.6,
                      color: const Color(0xB3E8D9B8),
                      shadows: const [
                        Shadow(color: Color(0xCC000000), blurRadius: 14)
                      ])),
              SizedBox(height: 18 * k),
              Text(name,
                  style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 92 * k,
                      height: 1.1,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFF3DCA8),
                      shadows: const [
                        Shadow(color: Color(0xCC000000), blurRadius: 26),
                        Shadow(color: Color(0x55E0A64A), blurRadius: 48)
                      ])),
              SizedBox(height: 26 * k),
              // the prayer clock. Flutter lays an Arabic-script run out
              // right-to-left, digits included, so «٥:٢٣» comes out as «٣٢:٥».
              // An LTR Directionality or a Unicode isolate does not fix that
              // (checked by rendering both), so each glyph is its own run in an
              // LTR row: the order is then structural, not a bidi decision.
              _clockRow(_clockParts(widget.timeLabel), 46 * k),
              const Spacer(flex: 5),
              Text('حيّ على الصلاة، حيّ على الفلاح',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 18 * k,
                      height: 1.5,
                      color: const Color(0xA6E8D9B8),
                      shadows: const [
                        Shadow(color: Color(0xFF000000), blurRadius: 16)
                      ])),
              SizedBox(height: 44 * k),
            ]),
          ),
        ]),
      ),
    );
  }
}

String _arNum(String s) => s.replaceAllMapped(
    RegExp(r'[0-9]'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)]);

/// (hour, minute, ص/م) for the clock, whether pinned by a render test or read
/// from the clock.
(String, String, String) _clockParts(String? pinned) {
  final raw = pinned ?? _clockText(null);
  final bits = raw.trim().split(' ');
  final hm = bits.first.split(':');
  return (hm.first, hm.length > 1 ? hm[1] : '', bits.length > 1 ? bits[1] : '');
}

/// One Text per glyph, in an LTR row, so no run can be reordered.
Widget _clockRow((String, String, String) parts, double size) {
  final style = TextStyle(
      fontFamily: 'Tajawal',
      fontSize: size,
      fontWeight: FontWeight.w700,
      color: const Color(0xFFEBDCB9),
      shadows: const [Shadow(color: Color(0xCC000000), blurRadius: 20)]);
  // Arabic reads right to left, so the ص/م marker is emitted first and lands
  // to the left of the number; the digits stay in LTR order inside the row.
  final runs = <Widget>[];
  if (parts.$3.isNotEmpty) {
    runs.add(Text(parts.$3, style: style));
    runs.add(SizedBox(width: size * 0.22));
  }
  for (final ch in (parts.$1 + ':' + parts.$2).split('')) {
    runs.add(Text(ch, style: style));
  }
  return Directionality(
    textDirection: TextDirection.ltr,
    child: Row(mainAxisSize: MainAxisSize.min, textDirection: TextDirection.ltr, children: runs),
  );
}

String _clockText(String? pinned) {
  if (pinned != null) return pinned;
  final n = DateTime.now();
  final h12 = n.hour % 12 == 0 ? 12 : n.hour % 12;
  final m = n.minute.toString().padLeft(2, '0');
  return _arNum('$h12:$m') + (n.hour < 12 ? ' ص' : ' م');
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
        backgroundColor: noorPhotoBg(NoorColors.bgA),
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
  final bool fajr;
  const AdhanVoicePage({super.key, this.onChanged, this.fajr = false});
  @override
  State<AdhanVoicePage> createState() => _AdhanVoicePageState();
}

class _AdhanVoicePageState extends State<AdhanVoicePage> {
  final AudioPlayer _p = AudioPlayer();
  String _voice = 'qatami';
  String? _playing;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((pr) {
      if (!mounted) return;
      setState(() {
        _voice = widget.fajr
            ? (pr.getString('adhan_fajr_voice') ?? 'fajr_cairo')
            : (pr.getString('adhan_voice') ?? 'qatami');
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
    final playing = _playing == id;
    return GestureDetector(
      onTap: () {
        setState(() => _voice = id);
        _save(widget.fajr ? 'adhan_fajr_voice' : 'adhan_voice', id);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF2E2418), Color(0xFF1A140C)]),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? kGold : const Color(0x33E8C98F), width: selected ? 1.8 : 1),
          boxShadow: selected ? const [BoxShadow(color: Color(0x33E8C98F), blurRadius: 14)] : null,
        ),
        child: Row(children: [
          Icon(selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              color: selected ? kGold : const Color(0x66E8C98F), size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(info.$1,
                  style: const TextStyle(
                      fontFamily: 'Tajawal', fontWeight: FontWeight.w800, fontSize: 15, color: kCream)),
              if (selected)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: goldChip('الصوت المختار'),
                ),
            ]),
          ),
          GestureDetector(
            onTap: () => _preview(id),
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(colors: [Color(0xFFF1D9A0), Color(0xFFC19A6B)]),
              ),
              child: Icon(playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
                  size: 28, color: const Color(0xFF2A1A08)),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ids = [
      for (final id in NoorNotifications.adhanVoices.keys)
        if (NoorNotifications.fajrVoiceIds.contains(id) == widget.fajr) id
    ];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: noorPhotoBg(const Color(0xFF14100A)),
        body: SafeArea(
          bottom: false,
          child: Column(children: [
            NoorHero(
              title: widget.fajr ? 'صوت أذان الفجر' : 'صوت الأذان',
              subtitle: 'اسمع كل صوت واختر اللي يعجبك',
              icon: Icons.volume_up_rounded,
              chips: ['${ids.length} أصوات'],
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
                children: [
                  for (final id in ids) _row(id),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: const Color(0xCC1A140C), borderRadius: BorderRadius.circular(14)),
                    child: const Text(
                        'التسجيلات من مكتبة Kiwifu/adhan-mp3 المنشورة بلا ترخيص موثق، للاستخدام الشخصي فقط. يتغير الصوت من تنبيه الصلاة القادم.',
                        style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, height: 1.6, color: Color(0xFFD9C8A4))),
                  ),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
