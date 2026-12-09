import 'theme.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// "Listen" button for bundled voice clips. [keys] are asset paths under
/// assets/ (for example 'audio/prophets/adam_02.m4a'); clips that are missing are
/// skipped and the button hides itself when none exist. Several clips play in order.
class ClipButton extends StatefulWidget {
  final List<String> keys;
  final String label;
  const ClipButton({super.key, required this.keys, this.label = 'استمع'});
  @override
  State<ClipButton> createState() => _ClipButtonState();
}

class _ClipButtonState extends State<ClipButton> {
  AudioPlayer? _p;
  List<String> _have = const [];
  bool _playing = false;
  int _i = 0;

  @override
  void initState() {
    super.initState();
    _probe();
  }

  Future<void> _probe() async {
    final ok = <String>[];
    for (final k in widget.keys) {
      try {
        await rootBundle.load('assets/$k');
        ok.add(k);
      } catch (_) {
        // not bundled
      }
    }
    if (mounted) setState(() => _have = ok);
  }

  @override
  void dispose() {
    _p?.dispose();
    super.dispose();
  }

  Future<void> _playAt(int i) async {
    if (i >= _have.length || !_playing) {
      if (mounted) setState(() => _playing = false);
      return;
    }
    _i = i;
    await _p!.play(AssetSource(_have[i]));
  }

  Future<void> _toggle() async {
    final p = _p ??= AudioPlayer()
      ..onPlayerComplete.listen((_) => _playAt(_i + 1));
    if (_playing) {
      setState(() => _playing = false);
      await p.stop();
    } else {
      setState(() => _playing = true);
      await _playAt(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_have.isEmpty) return const SizedBox.shrink();
    final gold = NoorColors.accent;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: OutlinedButton.icon(
        onPressed: _toggle,
        icon: Icon(_playing ? Icons.stop_rounded : Icons.volume_up_rounded, color: gold),
        label: Text(_playing ? 'إيقاف' : widget.label,
            style:  TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, color: gold)),
        style: OutlinedButton.styleFrom(side:  BorderSide(color: gold), shape: const StadiumBorder()),
      ),
    );
  }
}
