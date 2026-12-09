import 'package:flutter/material.dart';
import 'theme.dart';
import 'audio_service.dart';
import 'now_playing.dart';

/// Slim global mini player. Swipe it sideways or tap the close button to
/// dismiss it completely (this also stops playback).
class MiniPlayerBar extends StatelessWidget {
  const MiniPlayerBar({super.key});

  static String _fmtTime(Duration d) {
    final s = d.inSeconds;
    if (s <= 0) return '0:00';
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: NoorAudio.instance,
      builder: (context, _) {
        final audio = NoorAudio.instance;
        if (audio.surahNum == null) return const SizedBox.shrink();
        final progress = audio.duration.inMilliseconds > 0
            ? (audio.position.inMilliseconds / audio.duration.inMilliseconds).clamp(0.0, 1.0)
            : 0.0;
        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
          child: Dismissible(
            key: ValueKey('mini-${audio.surahNum}'),
            direction: DismissDirection.horizontal,
            onDismissed: (_) => audio.stop(),
            child: GestureDetector(
              onTap: () => Navigator.of(context, rootNavigator: true)
                  .push(MaterialPageRoute(builder: (_) => const NowPlayingPage())),
              child: Container(
                height: 54,
                decoration: BoxDecoration(
                  color:  NoorColors.bgA,
                  borderRadius: BorderRadius.circular(27),
                  border: Border.all(color:  NoorColors.accent.withValues(alpha: 0.2)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(children: [
                  Positioned(
                    left: 0, right: 0, bottom: 0,
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: FractionallySizedBox(
                          widthFactor: progress,
                          child: Container(height: 2, color:  NoorColors.accent),
                        ),
                      ),
                    ),
                  ),
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(children: [
                        GestureDetector(
                          onTap: () => audio.togglePlay(),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration:  BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(colors: [NoorColors.accentSoft, NoorColors.accentDeep]),
                            ),
                            child: audio.isLoading
                                ?  Padding(
                                    padding: EdgeInsets.all(11),
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : Icon(audio.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                    size: 24, color: Colors.white),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('سورة ${audio.surahName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style:  TextStyle(
                                      fontFamily: 'Tajawal',
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: NoorColors.fg)),
                              Text(audio.reciterName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style:  TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: NoorColors.accent.withValues(alpha: 0.6))),
                            ],
                          ),
                        ),
                        Text(_fmtTime(audio.position),
                            style:  TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: NoorColors.accent.withValues(alpha: 0.6))),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon:  Icon(Icons.close_rounded, size: 20, color: NoorColors.accent.withValues(alpha: 0.67)),
                          onPressed: () => audio.stop(),
                        ),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }
}
