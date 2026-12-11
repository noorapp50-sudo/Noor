import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import 'asset_packs.dart';
import 'theme.dart';

/// Arabic-Indic digits, the way the app counts everywhere else.
String packAr(int n) => n.toString().replaceAllMapped(
    RegExp(r'[0-9]'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)]);

/// Whole megabytes, rounded up so a data allowance is never understated, in
/// Arabic-Indic digits: 45,654,299 bytes reads ٤٤ م.ب.
String packMb(int bytes) => '${packAr((bytes / (1024 * 1024)).ceil())} م.ب';

/// "باقي حوالي ٣ دقايق" from the bytes actually left and the speed actually
/// measured, or null while there is no speed to divide by yet.
String? packMinutesText(int? mins) {
  if (mins == null) return null;
  if (mins <= 1) return 'باقي حوالي دقيقة';
  if (mins == 2) return 'باقي حوالي دقيقتين';
  return 'باقي حوالي ${packAr(mins)} دقايق';
}

/// The audio pack is optional, so it is offered where the audio is rather than
/// forced at setup: every screen that has a clip shows this when the pack is
/// not on the phone yet. Nothing here when it is ready.
class AudioPackButton extends StatelessWidget {
  /// Tighter paddings for a dock or a footer.
  final bool compact;
  const AudioPackButton({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final packs = AssetPacks.instance;
    return AnimatedBuilder(
      animation: packs,
      builder: (ctx, _) {
        final state = packs.stateOf('audio');
        if (state == PackState.ready) return const SizedBox.shrink();
        final total = packs.packOf('audio')?.bytes ?? 45654299;
        final have = packs.haveOf('audio');
        final pct = (have / total).clamp(0.0, 1.0);
        final busy = state == PackState.downloading ||
            state == PackState.verifying ||
            state == PackState.unpacking;
        final failed = state == PackState.failed;
        final canRetry = failed && !packs.retryPending;
        final mins = packMinutesText(packs.minutesLeftOf('audio'));
        final gold = NoorColors.accent;
        final pad = compact
            ? const EdgeInsets.fromLTRB(12, 8, 12, 9)
            : const EdgeInsets.fromLTRB(14, 11, 14, 12);
        return Container(
          padding: pad,
          decoration: BoxDecoration(
            color: context.noorCard,
            borderRadius: BorderRadius.circular(compact ? 18 : 22),
            border: Border.all(color: gold.withValues(alpha: 0.35)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Icon(failed ? Icons.wifi_off_rounded : Icons.volume_up_rounded,
                    size: compact ? 17 : 19, color: gold),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    failed
                        ? (canRetry
                            ? 'مش قادرين ننزّل الصوتيات'
                            : 'بنحاول ننزّل الصوتيات تاني…')
                        : busy
                            ? (mins ?? 'بننزّل الصوتيات…')
                            : 'الصوتيات مش متحمّلة (${packMb(total)})',
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: compact ? 12.5 : 13.5,
                        fontWeight: FontWeight.w700,
                        color: context.noorFg),
                  ),
                ),
                if (canRetry)
                  TextButton(
                    onPressed: packs.retry,
                    child: Text('جرّب تاني',
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 12,
                            color: gold)),
                  )
                else if (!busy && !failed)
                  TextButton(
                    onPressed: () => packs.ensurePack('audio'),
                    child: Text('نزّل',
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: gold)),
                  ),
              ]),
              if (busy) ...[
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 5,
                    backgroundColor: gold.withValues(alpha: 0.15),
                    color: gold,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// One recorded clip, or several played in order, read from the downloaded
/// pack. When the pack is not on the phone the button offers it instead of
/// hiding: a hidden button is why the stories looked like they had no audio.
class AudioClipButton extends StatefulWidget {
  /// Asset-relative keys, for example 'audio/prophets/adam_02.ogg'.
  final List<String> keys;
  final String label;
  const AudioClipButton(
      {super.key, required this.keys, this.label = 'استمع'});

  @override
  State<AudioClipButton> createState() => _AudioClipButtonState();
}

class _AudioClipButtonState extends State<AudioClipButton> {
  AudioPlayer? _p;
  bool _playing = false;
  int _i = 0;

  List<File> get _files => [
        for (final k in widget.keys)
          if (AssetPacks.instance.fileFor(k) case final f?) f
      ];

  @override
  void dispose() {
    _p?.dispose();
    super.dispose();
  }

  Future<void> _playAt(int i) async {
    final files = _files;
    if (i >= files.length || !_playing) {
      if (mounted) setState(() => _playing = false);
      return;
    }
    _i = i;
    await _p!.play(DeviceFileSource(files[i].path));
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
    final packs = AssetPacks.instance;
    return AnimatedBuilder(
      animation: packs,
      builder: (ctx, _) {
        if (packs.stateOf('audio') != PackState.ready) {
          return const AudioPackButton(compact: true);
        }
        if (_files.isEmpty) return const SizedBox.shrink();
        final gold = NoorColors.accent;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: OutlinedButton.icon(
            onPressed: _toggle,
            icon: Icon(_playing ? Icons.stop_rounded : Icons.volume_up_rounded,
                color: gold),
            label: Text(_playing ? 'إيقاف' : widget.label,
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontWeight: FontWeight.bold,
                    color: gold)),
            style: OutlinedButton.styleFrom(
                side: BorderSide(color: gold),
                shape: const StadiumBorder()),
          ),
        );
      },
    );
  }
}
