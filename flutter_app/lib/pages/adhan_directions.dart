import 'package:flutter/material.dart';

/// Three visual directions for the adhan screen.
///
/// One widget per direction, driven by [progress] (0..1, looping in the app),
/// so the still render and the animated preview come from the same code.
/// No play button anywhere: the only control is the close button.
class AdhanDirection extends StatelessWidget {
  final int dir; // 0 night sky, 1 arches, 2 dunes
  final String prayer;
  final String? timeLabel;
  final double progress;
  final VoidCallback? onClose;

  const AdhanDirection({
    super.key,
    required this.dir,
    required this.prayer,
    this.timeLabel,
    this.progress = 1.0,
    this.onClose,
  });

  static const _ar = {
    'Fajr': 'الفجر',
    'Dhuhr': 'الظهر',
    'Asr': 'العصر',
    'Maghrib': 'المغرب',
    'Isha': 'العشاء',
  };

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final k = (w / 411).clamp(0.85, 1.30);
    final name = _ar[prayer] ?? prayer;
    final p = progress.clamp(0.0, 1.0);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Stack(fit: StackFit.expand, children: [
          _background(p),
          _scrim(),
          if (dir == 1) _sweep(p),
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
                        icon: const Icon(Icons.close, color: Color(0xE6FFFFFF)),
                        onPressed: onClose ?? () => Navigator.pop(context)),
                  ),
                ),
              ),
              const Spacer(flex: 9),
              Opacity(opacity: 0.25 + 0.75 * p, child: _label(k)),
              SizedBox(height: 16 * k),
              Transform.translate(
                  offset: Offset(0, (1 - p) * 26 * k), child: _title(name, k)),
              SizedBox(height: 18 * k),
              if (dir == 1) _rule(p, k),
              if (dir == 1) SizedBox(height: 18 * k),
              if (dir == 2) SizedBox(height: 6 * k),
              _clockBlock(k),
              const Spacer(flex: 9),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _background(double p) {
    switch (dir) {
      case 1:
        return Image.asset('assets/images/adhan/bg_mihrab.jpg',
            fit: BoxFit.cover,
            alignment: Alignment(-0.05 + 0.10 * p, 0));
      case 2:
        return Transform.scale(
          scale: 1.10 - 0.05 * p,
          child: Image.asset('assets/images/adhan/bg_dunes.jpg',
              fit: BoxFit.cover, alignment: const Alignment(0, 0.1)),
        );
      default:
        return Transform.scale(
          scale: 1.0 + 0.06 * p,
          child: Image.asset('assets/images/adhan/bg_moon.jpg',
              fit: BoxFit.cover, alignment: const Alignment(0.30, 0.42)),
        );
    }
  }

  Widget _scrim() {
    switch (dir) {
      case 1:
        return const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.45, 1.0],
                colors: [Color(0xD90F0904), Color(0x4D000000), Color(0xF20D0703)]),
          ),
        );
      case 2:
        return const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
                center: Alignment(0, -0.15),
                radius: 0.9,
                colors: [Color(0x33000000), Color(0xE6000000)]),
          ),
        );
      default:
        return const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.40, 1.0],
                colors: [Color(0xE60A0F1A), Color(0x59000000), Color(0xD90A0F1A)]),
          ),
        );
    }
  }

  /// a slow band of warm light crossing the arches
  Widget _sweep(double p) {
    return IgnorePointer(
      child: Transform.rotate(
        angle: -0.35,
        child: Transform.translate(
          offset: Offset((-0.9 + 2.2 * p) * 600, 0),
          child: Opacity(
            opacity: 0.55,
            child: Container(
              width: 320,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Color(0x00FFE0A0), Color(0x14FFE7B8), Color(0x00FFE0A0)]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(double k) => Text('حان الآن موعد أذان',
      style: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: (dir == 0 ? 12 : 14) * k,
          letterSpacing: dir == 0 ? 5 : 1,
          fontWeight: FontWeight.w500,
          color: const Color(0xCCFFFFFF)));

  Widget _title(String name, double k) {
    switch (dir) {
      case 1:
        return Text(name,
            style: TextStyle(
                fontFamily: 'NoorDisplay',
                fontSize: 82 * k,
                fontWeight: FontWeight.w700,
                color: const Color(0xFFF0D9A8),
                shadows: const [
                  Shadow(color: Color(0x99000000), blurRadius: 24),
                ]));
      case 2:
        return Text(name,
            style: TextStyle(
                fontFamily: 'NoorTitle',
                fontSize: 96 * k,
                color: const Color(0xFFF7E9CB),
                shadows: const [
                  Shadow(color: Color(0xCC000000), blurRadius: 26),
                  Shadow(color: Color(0x44FFD79A), blurRadius: 56),
                ]));
      default:
        return Text(name,
            style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 104 * k,
                letterSpacing: 2,
                color: const Color(0xFFFFFFFF),
                shadows: const [
                  Shadow(color: Color(0xB3000000), blurRadius: 30),
                ]));
    }
  }

  Widget _rule(double p, double k) => Container(
        width: 130 * k * p,
        height: 2,
        color: const Color(0xFFC9A46B),
      );

  Widget _clockBlock(double k) {
    final clock = _clockRow(k);
    if (dir != 2) return clock;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20 * k, vertical: 8 * k),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x66C9A46B)),
        color: const Color(0x22000000),
      ),
      child: clock,
    );
  }

  /// One Text per glyph in an LTR row: an Arabic-script run lays digits out
  /// right to left, so «٥:٢٣» would otherwise come out as «٣٢:٥».
  Widget _clockRow(double k) {
    final raw = timeLabel ?? '٥:٢٣ م';
    final bits = raw.trim().split(' ');
    final hm = bits.first.split(':');
    final suffix = bits.length > 1 ? bits[1] : '';
    final style = TextStyle(
        fontFamily: 'Tajawal',
        fontSize: (dir == 1 ? 38 : 28) * k,
        fontWeight: dir == 0 ? FontWeight.w300 : FontWeight.w700,
        letterSpacing: dir == 0 ? 6 : 1,
        color: const Color(0xFFF3EAD8),
        shadows: const [Shadow(color: Color(0xCC000000), blurRadius: 18)]);
    final runs = <Widget>[];
    for (final ch in (hm.first + ':' + (hm.length > 1 ? hm[1] : '')).split('')) {
      runs.add(Text(ch, style: style));
    }
    if (suffix.isNotEmpty) {
      runs.add(SizedBox(width: 10 * k));
      runs.add(Text(suffix, style: style));
    }
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(mainAxisSize: MainAxisSize.min, textDirection: TextDirection.ltr, children: runs),
    );
  }
}
