import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../theme.dart';

/// القنوات الإسلامية — port of IslamicTV.tsx (live HLS channels).

class _Channel {
  final int id;
  final String name, url, description;
  final List<Color> grad;
  const _Channel(this.id, this.name, this.url, this.description, this.grad);
}

const _channels = <_Channel>[
  _Channel(1, 'قناة القرآن الكريم',
      'https://win.holol.com/live/quran/playlist.m3u8',
      'البث الحي لتلاوة القرآن الكريم على مدار اليوم',
      [Color(0xFF1B4332), Color(0xFF0D2B1E)]),
  _Channel(2, 'قناة السنة النبوية',
      'https://win.holol.com/live/sunnah/playlist.m3u8',
      'البث الحي للمحاضرات والدروس من السنة النبوية الشريفة',
      [Color(0xFF3A1A5C), Color(0xFF1E0D30)]),
];

const _dhikr =
    'وَتَعَاوَنُوا عَلَى الْبِرِّ وَالتَّقْوَىٰ وَلَا تَعَاوَنُوا عَلَى الْإِثْمِ وَالْعُدْوَانِ ۝ المائدة: 2';

class TvPage extends StatelessWidget {
  const TvPage({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final bg = dark ? const Color(0xFF0A1F16) : const Color(0xFFFDFBF0);
    final cardBg = dark ? const Color(0xFF0F2A1F) : Colors.white;
    final border =
        const Color(0xFFC19A6B).withValues(alpha: dark ? 0.15 : 0.2);
    final textPrimary =
        dark ? const Color(0xFFD4B483) : const Color(0xFF5D4037);
    final textSec =
        dark ? const Color(0xFF8B6B3D) : const Color(0xFF9E7B4A);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 512),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  decoration: BoxDecoration(
                      color: bg,
                      border:
                          Border(bottom: BorderSide(color: border))),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).maybePop(),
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
                            Text('القنوات الإسلامية',
                                style: TextStyle(
                                    fontFamily: NoorFonts.sans,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: textPrimary)),
                            Text('${_channels.length} قنوات بث مباشر',
                                style: TextStyle(
                                    fontFamily: NoorFonts.sans,
                                    fontSize: 12,
                                    color: textSec)),
                          ],
                        ),
                      ),
                      const Icon(Icons.tv,
                          size: 22, color: Color(0xFFC19A6B)),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Container(
                        margin: const EdgeInsets.only(bottom: 20),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFC19A6B)
                              .withValues(alpha: dark ? 0.07 : 0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: border),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.wifi,
                                size: 16, color: Color(0xFFC19A6B)),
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
                                        colors: ch.grad,
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight),
                                    borderRadius:
                                        BorderRadius.circular(16),
                                  ),
                                  child: const Icon(Icons.tv,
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
                                      const Row(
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
                                    color: const Color(0xFFC19A6B)
                                        .withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.play_arrow,
                                      size: 16,
                                      color: Color(0xFFC19A6B)),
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
                                  ? const Color(0xFF8B6B3D)
                                  : const Color(0xFFB8946A))),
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
          decoration: const BoxDecoration(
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
      if (mounted) setState(() => _status = 'error');
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  Future<void> _retry() async {
    setState(() => _status = 'loading');
    await _ctrl?.dispose();
    _ctrl = null;
    await _init();
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final bg = dark ? const Color(0xFF0A1F16) : const Color(0xFF0A0A0A);
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _roundBtn(
                      icon: Icons.close,
                      onTap: () => Navigator.of(context).maybePop()),
                  Column(
                    children: [
                      Text(widget.channel.name,
                          style: const TextStyle(
                              fontFamily: NoorFonts.sans,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Colors.white)),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _status == 'playing'
                                    ? const Color(0xFF4ADE80)
                                    : _status == 'error'
                                        ? const Color(0xFFF87171)
                                        : const Color(0xFFFACC15),
                              )),
                          const SizedBox(width: 6),
                          Text(
                            _status == 'playing'
                                ? 'بث مباشر'
                                : _status == 'error'
                                    ? 'تعذّر التحميل'
                                    : 'جارٍ التحميل',
                            style: TextStyle(
                                fontFamily: NoorFonts.sans,
                                fontSize: 12,
                                color: _status == 'playing'
                                    ? const Color(0xFF4ADE80)
                                    : _status == 'error'
                                        ? const Color(0xFFF87171)
                                        : const Color(0xFFFACC15)),
                          ),
                        ],
                      ),
                    ],
                  ),
                  _roundBtn(
                      icon: _muted ? Icons.volume_off : Icons.volume_up,
                      onTap: () {
                        setState(() => _muted = !_muted);
                        _ctrl?.setVolume(_muted ? 0 : 1);
                      }),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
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
                          child: const Icon(Icons.tv,
                              size: 26, color: Colors.white),
                        ),
                        const SizedBox(
                            width: 32,
                            height: 32,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFFC19A6B))),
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
                            child: const Icon(Icons.wifi_off,
                                size: 28,
                                color: Color(0xFFF87171)),
                          ),
                          const Text('تعذّر تشغيل البث',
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
                                gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF8B6340),
                                      Color(0xFFC19A6B)
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight),
                                borderRadius:
                                    BorderRadius.circular(16),
                              ),
                              child: const Text('إعادة المحاولة',
                                  style: TextStyle(
                                      fontFamily: NoorFonts.sans,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: Colors.white)),
                            ),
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
    );
  }

  Widget _roundBtn({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: const Color(0xFFC19A6B).withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 18, color: const Color(0xFFC19A6B)),
      ),
    );
  }
}
