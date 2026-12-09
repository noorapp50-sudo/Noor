import 'package:flutter/material.dart';

/// Three complete visual styles for the adhan screen, each with its own
/// typefaces, palette and layout. One widget, driven by [style] and by
/// [progress] (0..1, looping in the app), so the still render and the
/// animated preview come from the same code.
///
/// No play button anywhere: the only control is the close button.
class AdhanStyle extends StatelessWidget {
  final int style; // 0 mashrabiya, 1 midad, 2 sukoon
  final String prayer;
  final String? timeLabel;
  final double progress;
  final VoidCallback? onClose;

  const AdhanStyle({
    super.key,
    required this.style,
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
          SafeArea(child: _body(context, name, k, p)),
        ]),
      ),
    );
  }

  // ---------------------------------------------------------------- palette

  Color get _ink {
    switch (style) {
      case 0:
        return const Color(0xFFF3E8D2); // bone on emerald
      case 1:
        return const Color(0xFF2A1A12); // ink on paper
      default:
        return const Color(0xFFEDF1F7); // silver on indigo
    }
  }

  Color get _accent {
    switch (style) {
      case 0:
        return const Color(0xFFC9A46B); // brass
      case 1:
        return const Color(0xFF8C3A24); // oxblood
      default:
        return const Color(0xFF8FA6C4); // cold silver-blue
    }
  }

  // ------------------------------------------------------------- background

  Widget _background(double p) {
    switch (style) {
      case 0:
        // afternoon light through the arcades
        return Transform.scale(
          scale: 1.08 - 0.04 * p,
          child: Image.asset('assets/images/adhan/bg_arches.jpg',
              fit: BoxFit.cover,
              alignment: Alignment(-0.10 + 0.20 * p, 0.05)),
        );
      case 1:
        // paper for the calligraphic style: a bright dawn, washed to sand
        return Stack(fit: StackFit.expand, children: [
          Image.asset('assets/images/adhan/bg_dunes.jpg',
              fit: BoxFit.cover, alignment: const Alignment(0, -0.15)),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.45, 1.0],
                colors: [Color(0xF2EFE2CB), Color(0xF7EFE6D4), Color(0xF7E2D2B6)],
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.34],
                colors: [Color(0x33C97B4A), Color(0x00C97B4A)],
              ),
            ),
          ),
        ]);
      default:
        // night sky for Isha
        return Transform.scale(
          scale: 1.0 + 0.05 * p,
          child: Image.asset('assets/images/adhan/bg_moon.jpg',
              fit: BoxFit.cover, alignment: const Alignment(0.32, 0.40)),
        );
    }
  }

  Widget _scrim() {
    switch (style) {
      case 0:
        // emerald wash: keeps the arches legible, pushes the palette green
        return const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.0, 0.45, 1.0],
              colors: [Color(0xB30B2B26), Color(0x550B2B26), Color(0xE60A221E)],
            ),
          ),
        );
      case 1:
        return const SizedBox.shrink();
      default:
        return const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.0, 0.42, 1.0],
              colors: [Color(0xF00A1024), Color(0x990A1024), Color(0xF00A1024)],
            ),
          ),
        );
    }
  }

  // ------------------------------------------------------------------ body

  Widget _body(BuildContext ctx, String name, double k, double p) {
    switch (style) {
      case 0:
        return _mashrabiya(ctx, name, k, p);
      case 1:
        return _midad(ctx, name, k, p);
      default:
        return _sukoon(ctx, name, k, p);
    }
  }

  Widget _close(BuildContext ctx, double k) => Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: EdgeInsets.only(right: 6 * k, top: 4 * k),
          child: Material(
            color: style == 1 ? const Color(0x1A2A1A12) : const Color(0x33000000),
            shape: const CircleBorder(),
            child: IconButton(
              iconSize: 24 * k,
              icon: Icon(Icons.close, color: _ink.withValues(alpha: 0.9)),
              onPressed: onClose ?? () => Navigator.pop(ctx),
            ),
          ),
        ),
      );

  // style 0: geometric, centred, clock in a ticked frame, brass hairlines
  Widget _mashrabiya(BuildContext ctx, String name, double k, double p) {
    return Column(children: [
      _close(ctx, k),
      const Spacer(flex: 7),
      Opacity(
        opacity: 0.30 + 0.70 * p,
        child: Text('حَانَ وَقْتُ الصَّلَاة',
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 13 * k,
                letterSpacing: 8 * k,
                fontWeight: FontWeight.w500,
                color: _accent.withValues(alpha: 0.95))),
      ),
      SizedBox(height: 26 * k),
      Text(name,
          style: TextStyle(
              fontFamily: 'NoorDisplay',
              fontSize: 86 * k,
              height: 1.25,
              color: _ink,
              shadows: const [Shadow(color: Color(0x99000000), blurRadius: 26)])),
      SizedBox(height: 30 * k),
      _hairline(p, k),
      const Spacer(flex: 6),
      Padding(
        padding: EdgeInsets.only(left: 34 * k),
        child: Align(alignment: Alignment.centerLeft, child: _clockFrame(k)),
      ),
      SizedBox(height: 54 * k),
    ]);
  }

  Widget _hairline(double p, double k) => Container(
      width: 210 * k * p,
      height: 1,
      color: _accent.withValues(alpha: 0.55));

  // style 1: calligraphic on paper, stacked, clock in Amiri
  Widget _midad(BuildContext ctx, String name, double k, double p) {
    return Stack(children: [
      Positioned.fill(
        child: Padding(
          padding: EdgeInsets.all(18 * k),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: _accent.withValues(alpha: 0.35), width: 1),
            ),
          ),
        ),
      ),
      Column(children: [
      _close(ctx, k),
      const Spacer(flex: 5),
      Container(width: 1.2, height: 46 * k * p, color: _accent.withValues(alpha: 0.6)),
      SizedBox(height: 22 * k),
      Text('أَذَانُ',
          style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 12 * k,
              letterSpacing: 12 * k,
              color: _accent.withValues(alpha: 0.9))),
      SizedBox(height: 10 * k),
      Opacity(
        opacity: 0.2 + 0.8 * p,
        child: Text(name,
            style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 92 * k,
                height: 1.55,
                color: _ink)),
      ),
      SizedBox(height: 4 * k),
      Text('اللَّهُ أَكْبَر',
          style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 15 * k,
              letterSpacing: 2 * k,
              color: _accent.withValues(alpha: 0.8))),
      const Spacer(flex: 6),
      _clockPlain(k),
      SizedBox(height: 56 * k),
      ],
      ),
    ]);
  }

  // style 2: editorial dark, clock at the top, name low
  Widget _sukoon(BuildContext ctx, String name, double k, double p) {
    return Column(children: [
      _close(ctx, k),
      SizedBox(height: 26 * k),
      Opacity(opacity: 0.35 + 0.65 * p, child: _clockPlain(k)),
      SizedBox(height: 10 * k),
      Container(width: 34 * k, height: 1, color: _accent.withValues(alpha: 0.7)),
      const Spacer(flex: 8),
      Transform.translate(
        offset: Offset(0, (1 - p) * 22 * k),
        child: Text(name,
            style: TextStyle(
                fontFamily: 'Scheherazade New',
                fontSize: 78 * k,
                height: 1.5,
                letterSpacing: 1.5 * k,
                color: _ink,
                shadows: const [Shadow(color: Color(0xCC000000), blurRadius: 30)])),
      ),
      SizedBox(height: 26 * k),
      Text('حَانَ الآنَ مَوْعِدُ أَذَان',
          style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 12 * k,
              letterSpacing: 6 * k,
              color: _ink.withValues(alpha: 0.82))),
      SizedBox(height: 64 * k),
    ]);
  }

  Widget _clockFrame(double k) {
    final clock = _clockPlain(k);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 22 * k, vertical: 12 * k),
      decoration: BoxDecoration(
        border: Border.all(color: _accent.withValues(alpha: 0.55)),
        color: const Color(0x33000000),
      ),
      child: clock,
    );
  }

  // ------------------------------------------------------------------ clock

  /// One Text per glyph in an LTR row: an Arabic-script run lays digits out
  /// right to left, so «٥:٢٣» would otherwise come out as «٣٢:٥». The ص/م
  /// marker is emitted first so it lands to the left of the number, which is
  /// how Arabic reads the row (number on the right, marker on the left).
  Widget _clockPlain(double k) {
    final raw = timeLabel ?? '٥:٢٣ م';
    final bits = raw.trim().split(' ');
    final hm = bits.first.split(':');
    final suffix = bits.length > 1 ? bits[1] : '';
    final size = style == 1 ? 34 * k : (style == 0 ? 30 * k : 26 * k);
    final style0 = TextStyle(
      fontFamily: style == 2 ? 'Tajawal' : 'Tajawal',
      fontSize: size,
      fontWeight: style == 1 ? FontWeight.w500 : FontWeight.w700,
      letterSpacing: style == 2 ? 5 * k : 1,
      color: _ink,
      shadows: const [Shadow(color: Color(0x99000000), blurRadius: 16)],
    );
    final runs = <Widget>[];
    if (suffix.isNotEmpty) {
      runs.add(Text(suffix, style: style0));
      runs.add(SizedBox(width: 9 * k));
    }
    for (final ch in (hm.first + ':' + (hm.length > 1 ? hm[1] : '')).split('')) {
      runs.add(Text(ch, style: style0));
    }
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
          mainAxisSize: MainAxisSize.min,
          textDirection: TextDirection.ltr,
          children: runs),
    );
  }
}
