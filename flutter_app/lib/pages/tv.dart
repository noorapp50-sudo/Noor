import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../character.dart';
import '../character_coach.dart';
import '../theme.dart';
import '../ui_kit.dart';

/// القنوات الإسلامية — port of IslamicTV.tsx (live HLS channels).

class _Channel {
  final int id;
  final String name, url, description;
  final List<Color> grad;
  const _Channel(this.id, this.name, this.url, this.description, this.grad);
}

final _channels = <_Channel>[
  _Channel(1, 'قناة القرآن الكريم',
      'https://win.holol.com/live/quran/playlist.m3u8',
      'البث الحي لتلاوة القرآن الكريم على مدار اليوم',
      [NoorColors.border, NoorColors.card]),
  _Channel(2, 'قناة السنة النبوية',
      'https://win.holol.com/live/sunnah/playlist.m3u8',
      'البث الحي للمحاضرات والدروس من السنة النبوية الشريفة',
      [NoorColors.accentDeep, NoorColors.card]),
];

const _dhikr =
    'وَتَعَاوَنُوا عَلَى الْبِرِّ وَالتَّقْوَىٰ وَلَا تَعَاوَنُوا عَلَى الْإِثْمِ وَالْعُدْوَانِ ۝ المائدة: ٢';

bool _demoPushed = false;

class TvPage extends StatelessWidget {
  const TvPage({super.key});

  @override
  Widget build(BuildContext context) {
    if (kIsWeb && Uri.base.queryParameters['tvplay'] == '1' && !_demoPushed) {
      _demoPushed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => _VideoPlayerPage(channel: _channels.first)));
      });
    }
    final dark = context.isDark;
    final bg = dark ? NoorColors.bgB :  NoorColors.bg;
    final cardBg = dark ? NoorColors.bgA : Colors.white;
    final border =
         NoorColors.accent.withValues(alpha: dark ? 0.15 : 0.2);
    final textPrimary =
        dark ?  NoorColors.accentSoft :  NoorColors.fg;
    final textSec =
        dark ?  NoorColors.accentDeep :  NoorColors.accentDeep;

    return Scaffold(
      backgroundColor: noorPhotoBg(bg),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 512),
            child: Column(
              children: [
                NoorHero(
                  title: 'القنوات الإسلامية',
                  subtitle: '${arNum(_channels.length)} قنوات بث مباشر',
                  icon: Icons.live_tv_rounded,
                  onBack: () => Navigator.of(context).maybePop(),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Container(
                        margin: const EdgeInsets.only(bottom: 20),
                        padding: const EdgeInsets.all(12),
                        decoration: noorCardDeco(radius: 16),
                        child: Row(
                          children: [
                             Icon(Icons.wifi,
                                size: 16, color: NoorColors.accent),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                  'تأكد من الاتصال بالإنترنت لمشاهدة البث المباشر بجودة عالية',
                                  style: TextStyle(
                                      fontFamily: NoorFonts.sans,
                                      fontSize: 12,
                                      color: textSec)),
                            ),
                          ],
                        ),
                      ),
                      for (final ch in _channels) ...[
                        GestureDetector(
                          onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) =>
                                      _VideoPlayerPage(channel: ch))),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: border),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                        colors: dark
                                            ? ch.grad
                                            : [NoorColors.accentDeep, NoorColors.accentDeep],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight),
                                    borderRadius:
                                        BorderRadius.circular(16),
                                  ),
                                  child:  Icon(Icons.tv,
                                      size: 22, color: Colors.white),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(ch.name,
                                          style: TextStyle(
                                              fontFamily:
                                                  NoorFonts.sans,
                                              fontWeight:
                                                  FontWeight.bold,
                                              fontSize: 16,
                                              height: 1.2,
                                              color: textPrimary)),
                                      const SizedBox(height: 4),
                                      Text(ch.description,
                                          maxLines: 2,
                                          overflow:
                                              TextOverflow.ellipsis,
                                          style: TextStyle(
                                              fontFamily:
                                                  NoorFonts.sans,
                                              fontSize: 12,
                                              color: textSec)),
                                      const SizedBox(height: 6),
                                       Row(
                                        children: [
                                          _PulseDot(),
                                          SizedBox(width: 6),
                                          Text('بث مباشر',
                                              style: TextStyle(
                                                  fontFamily:
                                                      NoorFonts.sans,
                                                  fontSize: 12,
                                                  fontWeight:
                                                      FontWeight.w500,
                                                  color: Color(
                                                      0xFFEF4444))),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color:  NoorColors.accent
                                        .withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child:  Icon(Icons.play_arrow,
                                      size: 16,
                                      color: NoorColors.accent),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      const SizedBox(height: 20),
                      Container(
                        height: 1,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [
                            Colors.transparent,
                            border,
                            Colors.transparent,
                          ]),
                        ),
                      ),
                      Text(_dhikr,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontFamily: NoorFonts.serif,
                              fontSize: 14,
                              height: 2.2,
                              color: dark
                                  ?  NoorColors.accentDeep
                                  :  NoorColors.accent)),
                      const SizedBox(height: 16),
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
}

class _PulseDot extends StatefulWidget {
  const _PulseDot();
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(seconds: 1))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.4, end: 1.0).animate(_c),
      child: Container(
          width: 6,
          height: 6,
          decoration:  BoxDecoration(
              color: Color(0xFFEF4444), shape: BoxShape.circle)),
    );
  }
}

/// Fullscreen live player (port of VideoPlayer).
class _VideoPlayerPage extends StatefulWidget {
  final _Channel channel;
  const _VideoPlayerPage({required this.channel});

  @override
  State<_VideoPlayerPage> createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<_VideoPlayerPage> {
  VideoPlayerController? _ctrl;
  String _status = 'loading'; // loading | playing | error
  bool _muted = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final c = VideoPlayerController.networkUrl(
        Uri.parse(widget.channel.url));
    _ctrl = c;
    try {
      await c.initialize();
      await c.play();
      if (!mounted) return;
      setState(() => _status = 'playing');
    } catch (_) {
      if (mounted) {
        setState(() => _status = 'error');
        CharacterController.instance.show(CharacterState.netError);
      }
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  Future<void> _retry() async {
    setState(() => _status = 'loading');
    // Only a slow stream earns the line.
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted && _status == 'loading') {
        CharacterController.instance.show(CharacterState.loadingSlow);
      }
    });
    await _ctrl?.dispose();
    _ctrl = null;
    await _init();
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final bg = dark ? NoorColors.bgB :  NoorColors.bgC;
    return Scaffold(
      backgroundColor: noorPhotoBg(bg),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: CharacterLine(title: 'القناة'),
            ),
            NoorHero(
              title: widget.channel.name,
              subtitle: _status == 'playing'
                  ? 'بث مباشر الآن'
                  : _status == 'error'
                      ? 'تعذّر التحميل'
                      : 'جارٍ التحميل...',
              icon: Icons.live_tv_rounded,
              chips: [if (_status == 'playing') 'مباشر'],
              onBack: () => Navigator.of(context).maybePop(),
              trailing: GestureDetector(
                onTap: () {
                  setState(() => _muted = !_muted);
                  _ctrl?.setVolume(_muted ? 0 : 1);
                },
                child: Icon(_muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                    size: 24, color:  NoorColors.accentSoft),
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                clipBehavior: Clip.antiAlias,
                decoration: noorCardDeco(active: true, radius: 28),
                child: Stack(
                alignment: Alignment.center,
                children: [
                  Opacity(
                    opacity: 0.35,
                    child: Icon(Icons.live_tv_rounded,
                        size: 84, color: widget.channel.grad.first),
                  ),
                  if (_ctrl != null &&
                      _ctrl!.value.isInitialized)
                    Center(
                      child: AspectRatio(
                        aspectRatio: _ctrl!.value.aspectRatio,
                        child: VideoPlayer(_ctrl!),
                      ),
                    ),
                  if (_status == 'loading')
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                                colors: widget.channel.grad,
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight),
                            shape: BoxShape.circle,
                          ),
                          child:  Icon(Icons.tv,
                              size: 26, color: Colors.white),
                        ),
                         SizedBox(
                            width: 32,
                            height: 32,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: NoorColors.accent)),
                        const SizedBox(height: 12),
                        Text('جارٍ تحميل البث...',
                            style: TextStyle(
                                fontFamily: NoorFonts.sans,
                                fontSize: 14,
                                color: Colors.white
                                    .withValues(alpha: 0.6))),
                      ],
                    ),
                  if (_status == 'error')
                    Padding(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            margin:
                                const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444)
                                  .withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child:  Icon(Icons.wifi_off,
                                size: 28,
                                color: NoorColors.border),
                          ),
                           Text('تعذّر تشغيل البث',
                              style: TextStyle(
                                  fontFamily: NoorFonts.sans,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white)),
                          const SizedBox(height: 8),
                          Text(
                              'قد يكون البث غير متاح حالياً أو يتطلب اتصالاً أقوى',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontFamily: NoorFonts.sans,
                                  fontSize: 14,
                                  color: Colors.white
                                      .withValues(alpha: 0.5))),
                          const SizedBox(height: 24),
                          GestureDetector(
                            onTap: _retry,
                            child: Container(
                              padding:
                                  const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 12),
                              decoration: BoxDecoration(
                                gradient:  LinearGradient(
                                    colors: [
                                      NoorColors.accentSoft,
                                      NoorColors.accent
                                    ],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter),
                                borderRadius:
                                    BorderRadius.circular(22),
                              ),
                              child:  Text('إعادة المحاولة',
                                  style: TextStyle(
                                      fontFamily: NoorFonts.sans,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: NoorColors.onAccent)),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _roundBtn({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color:  NoorColors.accent.withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 18, color:  NoorColors.accent),
      ),
    );
  }
}
