import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../asma_data.dart';
import '../pack_audio.dart';
import '../asset_packs.dart';
import '../theme.dart';
import '../ui_kit.dart';
import 'quran.dart' show normalizeArabic;

/// أسماء الله الحسنى — port of Asma.tsx.
class AsmaPage extends StatefulWidget {
  const AsmaPage({super.key});

  @override
  State<AsmaPage> createState() => _AsmaPageState();
}

class _AsmaPageState extends State<AsmaPage> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final q = normalizeArabic(_search);
    final filtered = asmaHusna
        .where((a) =>
            normalizeArabic(a.$2).contains(q) ||
            a.$3.toLowerCase().contains(_search.toLowerCase()))
        .toList();
    return Scaffold(
      backgroundColor: noorPhotoBg(NoorColors.bgA),
      appBar: noorHeroBar(context, 'أسماء الله الحسنى', subtitle: '٩٩ اسماً مع معانيها وشرحها', icon: Icons.auto_awesome_rounded),
      body: SafeArea(
        child: Column(
          children: [
            // Search
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: TextField(
                onChanged: (v) => setState(() => _search = v),
                style: TextStyle(
                    fontFamily: 'Tajawal', fontSize: 14, color: context.noorFg),
                decoration: InputDecoration(
                  hintText: 'ابحث في ٩٩ اسماً...',
                  hintStyle: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 14,
                      color: context.noorMutedFg),
                  prefixIcon:
                      Icon(Icons.search, color: context.noorMutedFg, size: 18),
                  filled: true,
                  fillColor: NoorColors.panel
                      .withValues(alpha: NoorColors.cardOpacity),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                        color: context.noorBorder.withValues(alpha: 0.5)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                        color: context.noorBorder.withValues(alpha: 0.5)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                        color: NoorColors.primary, width: 1.5),
                  ),
                ),
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.92),
                itemCount: filtered.length,
                itemBuilder: (_, i) {
                  final item = filtered[i];
                  return GestureDetector(
                    onTap: () => _showDetail(item),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: NoorColors.card
                            .withValues(alpha: NoorColors.cardOpacity),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: context.noorBorder.withValues(alpha: 0.5)),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color:
                                  NoorColors.primary.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(arNum(item.$1),
                                  style: TextStyle(
                                      fontFamily: 'Tajawal',
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: NoorColors.primary)),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 34,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(item.$2,
                                  maxLines: 1,
                                  style: TextStyle(
                                      fontFamily: 'Amiri',
                                      fontSize: 22,
                                      height: 1.3,
                                      color: NoorColors.primary)),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(item.$3,
                              style: TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 11,
                                  color: context.noorMutedFg)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _backBtn(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: NoorColors.panel.withValues(alpha: NoorColors.cardOpacity),
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.arrow_forward, size: 18, color: context.noorFg),
      ),
    );
  }

  void _showDetail((int, String, String, String) item) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: NoorColors.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 48,
                height: 6,
                decoration: BoxDecoration(
                    color: context.noorBorder,
                    borderRadius: BorderRadius.circular(3))),
            const SizedBox(height: 24),
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: NoorColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text('${item.$1}',
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: NoorColors.primary)),
              ),
            ),
            const SizedBox(height: 12),
            Text(item.$2,
                style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 42,
                    height: 1.4,
                    color: NoorColors.primary)),
            Text(item.$3,
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 14,
                    color: context.noorMutedFg)),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: NoorColors.primary.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: NoorColors.primary.withValues(alpha: 0.2)),
              ),
              child: Text(item.$4,
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 15,
                      height: 1.9,
                      color: context.noorFg)),
            ),
            _NameAudioButton(index: item.$1),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: NoorColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () => Navigator.pop(ctx),
                child:  Text('إغلاق',
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: NoorColors.bgA)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Plays the bundled pronunciation + meaning clip for a name.
/// Hidden when the clip is not bundled (silent fallback).
class _NameAudioButton extends StatefulWidget {
  final int index;
  const _NameAudioButton({required this.index});
  @override
  State<_NameAudioButton> createState() => _NameAudioButtonState();
}

class _NameAudioButtonState extends State<_NameAudioButton> {
  final _player = AudioPlayer();
  bool _has = false;
  bool _playing = false;

  String get _key =>
      'audio/names/${widget.index.toString().padLeft(2, '0')}.m4a';

  @override
  void initState() {
    super.initState();
    // The clip lives in the downloaded audio pack, not in the APK.
    if (AssetPacks.instance.fileFor(_key) != null) {
      setState(() => _has = true);
    }
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playing = false);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_playing) {
      await _player.stop();
      setState(() => _playing = false);
    } else {
      setState(() => _playing = true);
      final f = AssetPacks.instance.fileFor(_key);
      if (f == null) return;
      await _player.play(DeviceFileSource(f.path));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AssetPacks.instance,
      builder: (ctx, _) {
        if (AssetPacks.instance.stateOf('audio') != PackState.ready) {
          return const Padding(
              padding: EdgeInsets.only(top: 16),
              child: AudioPackButton(compact: true));
        }
        if (!_has && AssetPacks.instance.fileFor(_key) != null) _has = true;
        if (!_has) return const SizedBox.shrink();
        return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: OutlinedButton.icon(
        onPressed: _toggle,
        icon: Icon(_playing ? Icons.stop_rounded : Icons.volume_up_rounded,
            color: NoorColors.primary),
        label: Text(_playing ? 'إيقاف' : 'استمع للنطق والمعنى',
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontWeight: FontWeight.bold,
                color: NoorColors.primary)),
        style: OutlinedButton.styleFrom(
            side: BorderSide(color: NoorColors.primary.withValues(alpha: 0.5)),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16))),
      ),
        );
      },
    );
  }
}
