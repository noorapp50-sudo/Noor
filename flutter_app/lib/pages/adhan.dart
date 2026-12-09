import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../adhan_player.dart';
import '../notifications_service.dart';
import '../theme.dart';
import '../ui_kit.dart';
import 'adhan_styles.dart';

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

class _AdhanPageState extends State<AdhanPage> {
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The approved screen: one composed column on the background chosen for
    // this prayer, in the faces Seif picked (Aref Ruqaa name and clock, Amiri
    // label, Lalezar close word) with the approved entrance motion. The audio
    // side of this page is unchanged and lives in _start/_stop above.
    return AdhanStyle(
      style: AdhanStyle.styleForPrayer(widget.prayer),
      prayer: widget.prayer,
      timeLabel: widget.timeLabel ?? _clockText(null),
      onClose: () => Navigator.of(context).maybePop(),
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

String _clockText(String? pinned) {
  if (pinned != null) return pinned;
  final n = DateTime.now();
  final h12 = n.hour % 12 == 0 ? 12 : n.hour % 12;
  final m = n.minute.toString().padLeft(2, '0');
  return _arNum('$h12:$m') + (n.hour < 12 ? ' ص' : ' م');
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
          foregroundColor:  NoorColors.mutedFg,
          title: const Text('لماذا لم يعمل الأذان؟',
              style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
          actions: [
            IconButton(icon: const Icon(Icons.refresh), onPressed: _run),
          ],
        ),
        body: _r == null
            ?  Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.all(16), children: [
                for (final e in _r!)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: NoorColors.panel,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: e.$2 ?  NoorColors.accent.withValues(alpha: 0.33) : const Color(0x99D9534F)),
                    ),
                    child: Row(children: [
                      Icon(e.$2 ? Icons.check_circle : Icons.error,
                          color: e.$2 ?  NoorColors.accent :  NoorColors.border),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(e.$1,
                                  style:  TextStyle(
                                      fontFamily: 'Tajawal',
                                      fontWeight: FontWeight.bold,
                                      color: NoorColors.mutedFg)),
                              const SizedBox(height: 3),
                              Text(e.$3,
                                  style:  TextStyle(
                                      fontFamily: 'Tajawal',
                                      fontSize: 12,
                                      color: NoorColors.accent.withValues(alpha: 0.67))),
                            ]),
                      ),
                    ]),
                  ),
                const SizedBox(height: 8),
                 Text(
                    'لو كل شيء سليم والأذان لسه مش بيشتغل: استثنِ نور من توفير البطارية في إعدادات الجهاز، وتأكد إن وضع عدم الإزعاج مش مانع التنبيهات.',
                    style: TextStyle(
                        fontFamily: 'Tajawal', fontSize: 12, height: 1.7, color: NoorColors.accent.withValues(alpha: 0.6))),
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
          gradient:  LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [NoorColors.panel, NoorColors.bgA]),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? kGold :  NoorColors.accentSoft.withValues(alpha: 0.2), width: selected ? 1.8 : 1),
          boxShadow: selected ?  [BoxShadow(color: NoorColors.accentSoft.withValues(alpha: 0.2), blurRadius: 14)] : null,
        ),
        child: Row(children: [
          Icon(selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              color: selected ? kGold :  NoorColors.accentSoft.withValues(alpha: 0.4), size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(info.$1,
                  style:  TextStyle(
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
                gradient:  LinearGradient(colors: [NoorColors.accentSoft, NoorColors.accent]),
              ),
              child: Icon(playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
                  size: 28, color:  NoorColors.panel2),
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
        backgroundColor: noorPhotoBg( NoorColors.bgA),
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
                        color:  NoorColors.card.withValues(alpha: 0.8), borderRadius: BorderRadius.circular(14)),
                    child:  Text(
                        'التسجيلات من مكتبة Kiwifu/adhan-mp3 المنشورة بلا ترخيص موثق، للاستخدام الشخصي فقط. يتغير الصوت من تنبيه الصلاة القادم.',
                        style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, height: 1.6, color: NoorColors.accentSoft)),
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
