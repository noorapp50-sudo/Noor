import '../pack_audio.dart';
import '../asset_packs.dart';
import '../theme.dart';
import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../ui_kit.dart';

/// Immersive story reader: swipe between stories, scene image, narration with
/// seek bar, auto-continue, speed, text size. Images are people-free scenes.
class StoryViewerPage extends StatefulWidget {
  /// Render tests run without the audio plugin: a player built there throws on
  /// every channel call and stalls the frame. The screen then simply has none.
  static bool audioEnabled = true;
  final String prophetId;
  final String prophetName;
  final List<Map<String, dynamic>> events;
  final int start;
  final String audioDir; // e.g. audio/prophets
  final String Function(Map<String, dynamic>) audioKey;
  final String Function(Map<String, dynamic>) imageKey;
  final String readPrefix;
  final String imageDir;
  final String chipSuffix;
  final bool showDock;
  final Widget Function(Map<String, dynamic>)? footer;
  const StoryViewerPage({
    this.imageDir = 'assets/images/stories',
    this.chipSuffix = ' عليه السلام',
    this.showDock = true,
    this.footer,
    super.key,
    required this.prophetId,
    required this.prophetName,
    required this.events,
    required this.start,
    required this.audioDir,
    required this.audioKey,
    required this.imageKey,
    required this.readPrefix,
  });

  @override
  State<StoryViewerPage> createState() => _StoryViewerPageState();
}

class _StoryViewerPageState extends State<StoryViewerPage> {
  late final PageController _pc = PageController(initialPage: widget.start);
  AudioPlayer? get _ap => StoryViewerPage.audioEnabled ? _player : null;
  late final AudioPlayer _player = AudioPlayer();
  late int _page = widget.start;
  bool _hasAudio = false, _playing = false, _auto = true;
  Duration _pos = Duration.zero, _dur = Duration.zero;
  double _speed = 1.0, _font = 16.5;
  final List<StreamSubscription> _subs = [];

  @override
  void initState() {
    super.initState();
    if (_ap != null) {
    _subs.add(_ap!.onPositionChanged.listen((d) => mounted ? setState(() => _pos = d) : null));
    _subs.add(_ap!.onDurationChanged.listen((d) => mounted ? setState(() => _dur = d) : null));
    _subs.add(_ap!.onPlayerStateChanged.listen((s) => mounted ? setState(() => _playing = s == PlayerState.playing) : null));
    _subs.add(_ap!.onPlayerComplete.listen((_) async {
      _markRead(_page);
      if (_auto && _page < widget.events.length - 1) {
        await _pc.nextPage(duration: const Duration(milliseconds: 450), curve: Curves.easeInOutCubic);
        await _play();
      } else if (mounted) {
        setState(() => _pos = Duration.zero);
      }
    }));
    }
    _prepare(_page);
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _ap?.dispose();
    _pc.dispose();
    super.dispose();
  }

  Future<void> _markRead(int i) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool('${widget.readPrefix}_${widget.events[i]['id']}', true);
  }

  Future<void> _prepare(int i) async {
    await _ap?.stop();
    final key = widget.audioKey(widget.events[i]);
    // The narration lives in the downloaded audio pack, not in the APK.
    final file = AssetPacks.instance.fileFor(key);
    final ok = file != null;
    if (!mounted) return;
    setState(() {
      _hasAudio = ok;
      _pos = Duration.zero;
      _dur = Duration.zero;
    });
    if (ok) {
      await _ap?.setSource(DeviceFileSource(file.path));
      await _ap?.setPlaybackRate(_speed);
    }
  }

  Future<void> _play() async {
    if (!_hasAudio) return;
    await _ap?.resume();
  }

  String _fmt(Duration d) =>
      '${d.inMinutes.remainder(60).toString().padLeft(2, '0')}:${d.inSeconds.remainder(60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final ev = widget.events;
    return Scaffold(
      backgroundColor:  NoorColors.bgB,
      body: Stack(children: [
        PageView.builder(
          controller: _pc,
          itemCount: ev.length,
          onPageChanged: (i) {
            setState(() => _page = i);
            _markRead(i);
            _prepare(i);
          },
          itemBuilder: (_, i) => _StoryPage(
            item: ev[i],
            index: i,
            total: ev.length,
            prophet: widget.prophetName,
            image: widget.imageKey(ev[i]),
            font: _font,
            imageDir: widget.imageDir,
            chipSuffix: widget.chipSuffix,
            footer: widget.footer,
            bottomPad: widget.showDock ? 190 : 40,
          ),
        ),
        // top controls
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              _round(Icons.arrow_forward_rounded, () => Navigator.pop(context)),
              const Spacer(),
              _round(Icons.text_decrease_rounded, () => setState(() => _font = (_font - 1).clamp(13, 26))),
              const SizedBox(width: 8),
              _round(Icons.text_increase_rounded, () => setState(() => _font = (_font + 1).clamp(13, 26))),
            ]),
          ),
        ),
        // audio dock
        if (widget.showDock)
          Positioned(
            left: 12,
            right: 12,
            bottom: 14,
            child: SafeArea(
                top: false,
                child: AnimatedBuilder(
                    animation: AssetPacks.instance,
                    builder: (_, __) => _dock())),
          ),
      ]),
    );
  }

  Widget _round(IconData i, VoidCallback f) => InkWell(
        customBorder: const CircleBorder(),
        onTap: f,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0x99120D07), border: Border.all(color:  NoorColors.accentSoft.withValues(alpha: 0.4))),
          child: Icon(i, size: 20, color: kGold),
        ),
      );

  Widget _dock() {
    // No audio on the phone yet: offer it here, where the narration is, rather
    // than hiding the dock and leaving the screen looking silent.
    if (AssetPacks.instance.stateOf('audio') != PackState.ready) {
      return const AudioPackButton(compact: true);
    }
    if (!_hasAudio &&
        AssetPacks.instance.fileFor(widget.audioKey(widget.events[_page])) !=
            null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _prepare(_page);
      });
    }
    final canPrev = _page > 0, canNext = _page < widget.events.length - 1;
    final max = _dur.inMilliseconds.toDouble();
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        gradient:  LinearGradient(colors: [NoorColors.card.withValues(alpha: 0.94), NoorColors.card.withValues(alpha: 0.94)]),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color:  NoorColors.accentSoft.withValues(alpha: 0.4)),
        boxShadow:  [BoxShadow(color: Color(0x99000000), blurRadius: 20, offset: Offset(0, 8))],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (_hasAudio)
          Row(children: [
            Text(_fmt(_pos), style:  TextStyle(fontFamily: 'Tajawal', fontSize: 11, color: kMuted)),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    activeTrackColor: kGold,
                    inactiveTrackColor:  NoorColors.accentSoft.withValues(alpha: 0.2),
                    thumbColor: kGold,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                    overlayShape: SliderComponentShape.noOverlay),
                child: Slider(
                  value: max <= 0 ? 0 : _pos.inMilliseconds.clamp(0, _dur.inMilliseconds).toDouble(),
                  max: max <= 0 ? 1 : max,
                  onChanged: (v) => _ap?.seek(Duration(milliseconds: v.toInt())),
                ),
              ),
            ),
            Text(_fmt(_dur - _pos < Duration.zero ? Duration.zero : _dur - _pos),
                style:  TextStyle(fontFamily: 'Tajawal', fontSize: 11, color: kMuted)),
          ]),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          _chipBtn(_auto ? 'تتابع تلقائي' : 'يدوي', Icons.playlist_play_rounded, _auto, () => setState(() => _auto = !_auto)),
          Row(children: [
            IconButton(
                onPressed: canNext ? () => _pc.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOut) : null,
                icon: Icon(Icons.skip_next_rounded, color: canNext ? kGold : kMuted.withValues(alpha: 0.4), size: 30)),
            GestureDetector(
              onTap: _hasAudio ? () => _playing ? _ap?.pause() : _play() : null,
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: _hasAudio ?  [NoorColors.accentSoft, NoorColors.border] :  [NoorColors.border, NoorColors.border]),
                  boxShadow:  [BoxShadow(color: NoorColors.accent.withValues(alpha: 0.4), blurRadius: 14)],
                ),
                child: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 34, color:  NoorColors.bgA),
              ),
            ),
            IconButton(
                onPressed: canPrev ? () => _pc.previousPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOut) : null,
                icon: Icon(Icons.skip_previous_rounded, color: canPrev ? kGold : kMuted.withValues(alpha: 0.4), size: 30)),
          ]),
          _chipBtn('${_speed == _speed.roundToDouble() ? _speed.toInt() : _speed}x', Icons.speed_rounded, false, () {
            setState(() => _speed = _speed >= 1.5 ? 1.0 : _speed + 0.25);
            _ap?.setPlaybackRate(_speed);
          }),
        ]),
      ]),
    );
  }

  Widget _chipBtn(String t, IconData i, bool on, VoidCallback f) => InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: f,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: on ?  NoorColors.accentSoft.withValues(alpha: 0.2) :  NoorColors.accent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: on ? kGold :  NoorColors.accentSoft.withValues(alpha: 0.33)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(i, size: 16, color: kGold),
            const SizedBox(width: 4),
            Text(t, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, fontWeight: FontWeight.w700, color: kGold)),
          ]),
        ),
      );
}

class _StoryPage extends StatelessWidget {
  final Map<String, dynamic> item;
  final int index, total;
  final String prophet, image;
  final double font, bottomPad;
  final String imageDir, chipSuffix;
  final Widget Function(Map<String, dynamic>)? footer;
  const _StoryPage({required this.imageDir, required this.chipSuffix, required this.bottomPad, this.footer, required this.item, required this.index, required this.total, required this.prophet, required this.image, required this.font});

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final paras = (item['text'] as String).split(RegExp(r'\n+')).where((s) => s.trim().isNotEmpty).toList();
    return ListView(padding: EdgeInsets.zero, children: [
      SizedBox(
        height: h * 0.42,
        child: Stack(fit: StackFit.expand, children: [
          Image.asset('$imageDir/$image.webp',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                  decoration:  BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [NoorColors.secondary, NoorColors.bgB])))),
           DecoratedBox(
              decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0, 0.35, 1], colors: [Color(0x99000000), Color(0x00000000), NoorColors.bgB]))),
          Positioned(
            right: 20,
            left: 20,
            bottom: 14,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                goldChip('$prophet$chipSuffix'),
                const SizedBox(width: 8),
                goldChip('${index + 1} / $total'),
              ]),
              const SizedBox(height: 8),
              goldText(item['title'] as String,
                   TextStyle(fontFamily: 'Amiri', fontSize: 30, fontWeight: FontWeight.bold, height: 1.5, shadows: [Shadow(color: Colors.black87, blurRadius: 12)])),
            ]),
          ),
        ]),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(22, 10, 22, bottomPad),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (footer != null) footer!(item),
          for (final p in paras)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(p, style: TextStyle(fontFamily: 'Tajawal', fontSize: font, height: 2.0, color:  NoorColors.mutedFg)),
            ),
        ]),
      ),
    ]);
  }
}
