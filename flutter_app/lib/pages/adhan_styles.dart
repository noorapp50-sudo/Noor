import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../character.dart';
import '../theme.dart';

/// Ink for the styles that sit on a bright photograph (white marble, olive on
/// a white wall). Dark themes keep the theme's own dark ink; the pale theme's
/// is cream and would vanish on a white photo, so it gets a fixed dark set.
const _creamDarkInk = Color(0xFF2C1E16);
const _creamDarkSecondary = Color(0xFF2C2421);
const _creamDarkEdge = Color(0xFF3B302B);

/// Ink for the dark photographs. On the dark themes this screen keeps each
/// theme's own ink, exactly as it looked before. The pale theme's ink is dark
/// and vanished into the photo, so it gets this fixed cream instead.
const _creamInk = Color(0xFFF7F1E3);
const _creamGold = Color(0xFFE8C98A);
const _creamMuted = Color(0xFFA39C8F);

bool get _dark => NoorTheme.current.dark;
Color get _darkInk => _dark ? NoorColors.panel : _creamDarkInk;
Color get _darkSecondary => _dark ? NoorColors.secondary : _creamDarkSecondary;
Color get _darkEdge => _dark ? NoorColors.border : _creamDarkEdge;
Color get _ink => _dark ? NoorColors.fg : _creamInk;
Color get _gold => _dark ? NoorColors.accentSoft : _creamGold;
Color get _muted => _dark ? NoorColors.mutedFg : _creamMuted;

/// One visual style of the adhan screen.
class _Spec {
  final String bg;
  final Color ink;
  final Color accent;
  final List<Color> scrim;
  final List<double> stops;
  final double nameSize;
  final double clockSize;
  final String label;
  final bool frame;
  final bool liftLabel;
  /// Overrides the label colour when the label sits on something other than
  /// the wall the name and clock sit on (style 05's olive leaves are pale
  /// sage, so its label takes a dark olive ink, not the lifted bone).
  final Color? labelInk;

   _Spec({
    required this.bg,
    required this.ink,
    required this.accent,
    required this.scrim,
    required this.stops,
    this.nameSize = 88,
    this.clockSize = 28,
    this.label = 'حَانَ وَقْتُ الصَّلَاة',
    this.frame = false,
    this.liftLabel = false,
    this.labelInk,
  });
}

/// Visual styles for the adhan screen.
///
/// One composed layout for every style: a single centred column of label,
/// prayer name and clock, the column optically centred slightly above true
/// centre, and the close button alone at the foot of the screen. Styles differ
/// in background, palette and treatment only, so the composition never moves.
///
/// No play button anywhere: the only control is the close button.
class AdhanStyle extends StatelessWidget {
  /// 0-based index into [_specs]; the shipped screens number them 01 to 15.
  final int style;
  final String prayer;
  final String? timeLabel;
  final double progress;
  /// Entrance clock in milliseconds.
  final double elapsedMs;
  /// 0 = light fade-up (L1, approved), 1 = scale-and-settle (L2)
  final int textMotion;
  final VoidCallback? onClose;

  const AdhanStyle({
    super.key,
    required this.style,
    required this.prayer,
    this.timeLabel,
    this.progress = 1.0,
    this.elapsedMs = 99999,
    this.textMotion = 0,
    this.onClose,
  });

  /// The background Seif picked for each prayer, one per prayer:
  /// Fajr 02 «ندى الرخام», Dhuhr 05 «زيتون الظهيرة», Asr 07 «أسطح العصر»,
  /// Maghrib 10 «شمس المغرب», Isha 13 «نجوم». Indices are 0-based into
  /// [_specs], so 02 is 1, 05 is 4, 07 is 6, 10 is 9 and 13 is 12.
  static const Map<String, int> chosenStyles = {
    'Fajr': 1,
    'Dhuhr': 4,
    'Asr': 6,
    'Maghrib': 9,
    'Isha': 12,
  };

  /// The style this prayer shows. Fajr is the fallback for an unknown name.
  static int styleForPrayer(String prayer) => chosenStyles[prayer] ?? 1;

  static const _ar = {
    'Fajr': 'الفجر',
    'Dhuhr': 'الظهر',
    'Asr': 'العصر',
    'Maghrib': 'المغرب',
    'Isha': 'العشاء',
  };

  static List<_Spec> get _specs => [
    // 01 فجر — misty first light over the Nile
    _Spec(
      bg: 'assets/images/adhan/p15_01.webp',
      ink: _ink,
      accent: _gold,
      scrim: [Color(0x59140E14), Color(0xA60F0C14), Color(0x8C140E14)],
      stops: [0.0, 0.42, 1.0],
      nameSize: 88,
    ),
    // 02 ندى — wet marble, silver dawn
    _Spec(
      bg: 'assets/images/adhan/p15_02.webp',
      ink: _ink,
      accent: _muted,
      scrim: [Color(0x66090D16), Color(0xB3090D16), Color(0x99090D16)],
      stops: [0.0, 0.45, 1.0],
      nameSize: 86,
      label: 'أَذَانُ',
      liftLabel: true,
    ),
    // 03 صبح — deep pre-dawn blue, city silhouette
    _Spec(
      bg: 'assets/images/adhan/p15_03.webp',
      ink: _ink,
      accent: _gold,
      scrim: [Color(0x40080C1E), Color(0x8C080C1E), Color(0x99080C1E)],
      stops: [0.0, 0.45, 1.0],
      nameSize: 90,
    ),
    // 04 ظهيرة — white marble at high noon
    _Spec(
      bg: 'assets/images/adhan/p15_04.webp',
      ink: _darkInk,
      accent: _darkEdge,
      scrim: [_gold.withValues(alpha: 0.25), _gold.withValues(alpha: 0.55), _gold.withValues(alpha: 0.4)],
      stops: [0.0, 0.45, 1.0],
      nameSize: 92,
      label: 'أَذَانُ',
      frame: true,
    ),
    // 05 زيتون — olive tree on a white wall
    _Spec(
      bg: 'assets/images/adhan/p15_05.webp',
      ink: _darkSecondary,
      accent: _darkEdge,
      scrim: [_gold.withValues(alpha: 0.2), _gold.withValues(alpha: 0.5), _gold.withValues(alpha: 0.35)],
      stops: [0.0, 0.45, 1.0],
      nameSize: 90,
      label: 'أَذَانُ',
      labelInk: _darkSecondary,
    ),
    // 06
    _Spec(
      bg: 'assets/images/adhan/p15_06.webp',
      ink: _ink,
      accent: _gold,
      scrim: [Color(0x8C0F0A06), Color(0xB80F0A06), Color(0x8C0F0A06)],
      stops: [0.0, 0.42, 1.0],
      nameSize: 90,
      label: 'أَذَانُ',
    ),
    // 07
    _Spec(
      bg: 'assets/images/adhan/p15_07.webp',
      ink: _ink,
      accent: _ink,
      scrim: [Color(0x7A2A1608), Color(0xA62A1608), Color(0x992A1608)],
      stops: [0.0, 0.40, 1.0],
      nameSize: 92,
    ),
    // 08
    _Spec(
      bg: 'assets/images/adhan/p15_08.webp',
      ink: _ink,
      accent: _ink,
      scrim: [Color(0x8C140C04), Color(0xBB140C04), Color(0x8C140C04)],
      stops: [0.0, 0.45, 1.0],
      nameSize: 88,
    ),
    // 09
    _Spec(
      bg: 'assets/images/adhan/p15_09.webp',
      ink: _darkInk,
      accent: _darkEdge,
      scrim: [_gold.withValues(alpha: 0.2), _gold.withValues(alpha: 0.55), _gold.withValues(alpha: 0.35)],
      stops: [0.0, 0.45, 1.0],
      nameSize: 92,
      label: 'أَذَانُ',
    ),
    // 10
    _Spec(
      bg: 'assets/images/adhan/p15_10.webp',
      ink: _ink,
      accent: _ink,
      scrim: [Color(0x7A0F0610), Color(0xAA0F0610), Color(0x990F0610)],
      stops: [0.0, 0.42, 1.0],
      nameSize: 90,
    ),
    // 11
    _Spec(
      bg: 'assets/images/adhan/p15_11.webp',
      ink: _ink,
      accent: _muted,
      scrim: [Color(0x8C07101C), Color(0xB307101C), Color(0x8C07101C)],
      stops: [0.0, 0.45, 1.0],
      nameSize: 90,
    ),
    // 12
    _Spec(
      bg: 'assets/images/adhan/p15_12.webp',
      ink: _ink,
      accent: _gold,
      scrim: [Color(0x590A0603), Color(0x990A0603), Color(0x660A0603)],
      stops: [0.0, 0.42, 1.0],
      nameSize: 90,
    ),
    // 13
    _Spec(
      bg: 'assets/images/adhan/p15_13.webp',
      ink: _ink,
      accent: _muted,
      scrim: [Color(0x66040A14), Color(0x99040A14), Color(0x73040A14)],
      stops: [0.0, 0.45, 1.0],
      nameSize: 94,
    ),
    // 14
    _Spec(
      bg: 'assets/images/adhan/p15_14.webp',
      ink: _ink,
      accent: _gold,
      scrim: [Color(0x800A0704), Color(0xB80A0704), Color(0x8C0A0704)],
      stops: [0.0, 0.45, 1.0],
      nameSize: 90,
    ),
    // 15
    _Spec(
      bg: 'assets/images/adhan/p15_15.webp',
      ink: _ink,
      accent: _muted,
      scrim: [Color(0x66000000), Color(0xA6000000), Color(0x73000000)],
      stops: [0.0, 0.45, 1.0],
      nameSize: 96,
    ),
  ];

  _Spec get _s => _specs[style.clamp(0, _specs.length - 1)];

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final k = (w / 411).clamp(0.85, 1.30);
    final name = _ar[prayer] ?? prayer;
    final el = elapsedMs;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Stack(fit: StackFit.expand, children: [
          _background(),
          _scrim(),
          SafeArea(child: _stack(context, name, k, el)),
          // The character is present here as a face only, small, in the corner
          // the composition leaves empty: the prayer screen keeps its design.
          Positioned(
            left: 14,
            top: 14,
            child: SafeArea(
              child: IgnorePointer(
                child: Opacity(
                  opacity: 0.92,
                  child: CharacterFace(size: 54),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  // ------------------------------------------------------------- background

  Widget _background() => Image.asset(_s.bg,
      fit: BoxFit.cover, alignment: const Alignment(0, 0.05));

  Widget _scrim() => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: _s.stops,
            colors: _s.scrim,
          ),
        ),
      );

  // --------------------------------------------------------------- composed

  /// One stack for every style: label, name, clock as a single unit, centred
  /// and lifted just above true centre; the close button alone at the foot.
  Widget _stack(BuildContext ctx, String name, double k, double el) {
    return Stack(fit: StackFit.expand, children: [
      if (_s.frame)
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.all(18 * k),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(
                    color: _s.accent.withValues(alpha: 0.30), width: 1),
              ),
            ),
          ),
        ),
      Column(children: [
        const Spacer(flex: 6),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 28 * k),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _stage(el, 700, 400, k, _labelText(k)),
              SizedBox(height: 18 * k),
              _motionName(name, k, el, (n) => Text(n,
                  style: TextStyle(
                      fontFamily: 'NoorTitle',
                      fontSize: _s.nameSize * k,
                      height: 1.28,
                      fontWeight: FontWeight.w400,
                      color: _s.ink,
                      shadows:  [
                        Shadow(color: Color(0x99000000), blurRadius: 24)
                      ]))),
              SizedBox(height: 28 * k),
              _stage(el, 1000, 400, k, _clockPlain(k)),
            ],
          ),
        ),
        const Spacer(flex: 7),
        _stage(el, 1150, 400, k, _closeButton(ctx, k)),
        SizedBox(height: 40 * k),
      ]),
    ]);
  }

  /// On the bright styles the label is lifted toward bone so it holds its
  /// contrast over a pale background; the dark styles keep the accent.
  Color get _labelColor => _s.labelInk != null
      ? _s.labelInk!.withValues(alpha: 0.95)
      : _s.liftLabel
      ? Color.lerp(_s.accent,  _ink, 0.45)!
      : _s.accent.withValues(alpha: 0.95);

  Widget _labelText(double k) => Text(_s.label,
      style: TextStyle(
          fontFamily: 'Amiri',
          fontSize: 13 * k,
          letterSpacing: 1.5 * k,
          fontWeight: FontWeight.w500,
          color: _labelColor,
          // A dark label on a bright photo needs a light halo to hold its
          // edge; a light label needs the opposite. Style 05 (olive leaves)
          // is what showed this: black behind olive text did nothing.
          shadows: [
            Shadow(
                color: _labelColor.computeLuminance() < 0.4
                    ?  _gold.withValues(alpha: 0.8)
                    : const Color(0xCC000000),
                blurRadius: 18)
          ]));

  /// One element of the staggered entrance: fades in over [dur] ms after
  /// [delay] ms. L1 moves it up 6px, L2 does not move it at all.
  Widget _stage(double el, double delay, double dur, double k, Widget child) {
    final t = Curves.easeInOutCubic
        .transform(((el - delay) / dur).clamp(0.0, 1.0));
    if (textMotion == 1) return Opacity(opacity: t, child: child);
    return Opacity(
      opacity: t,
      child: Transform.translate(offset: Offset(0, (1 - t) * 6 * k), child: child),
    );
  }

  Widget _motionName(
      String name, double k, double el, Widget Function(String) build) {
    if (textMotion == 1) {
      final t = Curves.easeOutCubic.transform((el / 420).clamp(0.0, 1.0));
      final sigma = (1 - t) * 5.0;
      return Opacity(
        opacity: t,
        child: Transform.scale(
          scale: 0.97 + 0.03 * t,
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(
                sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.decal),
            child: build(name),
          ),
        ),
      );
    }
    // approved: fades in while rising 14px, gentle ease-in-out, 800ms
    final t = Curves.easeInOutCubic.transform((el / 800).clamp(0.0, 1.0));
    return Opacity(
      opacity: t,
      child: Transform.translate(
          offset: Offset(0, (1 - t) * 14 * k), child: build(name)),
    );
  }

  /// The only control on the screen: a wide button at the foot of it, with
  /// the word «إغلاق» written on it.
  Widget _closeButton(BuildContext ctx, double k) {
    final onPaper = _s.ink.computeLuminance() < 0.4;
    return Center(
      child: Semantics(
        button: true,
        label: 'إغلاق',
        child: Material(
          color: onPaper ? const Color(0x142A1A12) : const Color(0x2E000000),
          shape: StadiumBorder(
            side: BorderSide(
                color: _s.accent.withValues(alpha: 0.65), width: 1.2),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onClose ?? () => Navigator.pop(ctx),
            child: Container(
              width: 176 * k,
              height: 54 * k,
              alignment: Alignment.center,
              child: Text('إغلاق',
                  style: TextStyle(
                      fontFamily: 'Lalezar',
                      fontSize: 19 * k,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1.5 * k,
                      color: _s.ink)),
            ),
          ),
        ),
      ),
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
    final st = TextStyle(
      fontFamily: 'NoorTitle',
      fontSize: _s.clockSize * k,
      fontWeight: FontWeight.w700,
      letterSpacing: 1,
      color: _s.ink,
      shadows:  [Shadow(color: Color(0x99000000), blurRadius: 16)],
    );
    final runs = <Widget>[];
    if (suffix.isNotEmpty) {
      runs.add(Text(suffix, style: st));
      runs.add(SizedBox(width: 9 * k));
    }
    for (final ch in (hm.first + ':' + (hm.length > 1 ? hm[1] : '')).split('')) {
      runs.add(Text(ch, style: st));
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
