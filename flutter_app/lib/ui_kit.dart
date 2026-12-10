import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'theme.dart';

// Theme-aware inks: gold reads as pale cream on the dark themes and as deep
// gold on the light ones, so the same pages stay legible in every theme.
Color get kGold =>
    NoorTheme.current.dark ? NoorColors.accentSoft : NoorColors.accentDeep;
Color get kGoldDeep => NoorColors.accentDeep;
Color get kCream => NoorColors.fg;

const kArabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

/// Arabic-Indic digits for counts and dates. Clock times stay Latin on purpose:
/// a colon between Arabic-Indic digits reorders inside an RTL run.
String arNum(Object v) => '$v'.split('').map((c) {
      final i = int.tryParse(c);
      return i == null ? c : kArabicDigits[i];
    }).join();
Color get kMuted => NoorColors.mutedFg;

/// Ink for a glyph or label on a gold or pale fill. The dark themes used the
/// near-black background; on the pale themes that colour is cream, so the deep
/// accent carries it instead.
Color get kOnGold => NoorTheme.current.dark ? NoorColors.bgA : NoorColors.accentDeep;

/// One card rule for the era/prophet carousels: every card in a row uses this
/// radius, this border width and this gap, so the picture edge, the card edge
/// and the space to the neighbour all agree.
const double kEraCardRadius = 18;
const double kEraCardBorder = 1.5;
const double kEraCardGap = 10;

/// Paints soft concentric 8-point star outlines, used as hero ornament.
class StarRingsPainter extends CustomPainter {
  final Color color;
  StarRingsPainter({Color? color})
      : color = color ?? NoorColors.accentSoft.withValues(alpha: 0.2);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = color;
    for (var k = 1; k <= 5; k++) {
      final r = size.shortestSide * (0.10 + 0.09 * k);
      final path = Path();
      for (var i = 0; i < 16; i++) {
        final a = math.pi * 2 * i / 16 - math.pi / 2;
        final rr = i.isEven ? r : r * 0.78;
        final pt = Offset(c.dx + rr * math.cos(a), c.dy + rr * math.sin(a));
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      path.close();
      canvas.drawPath(path, p..color = color.withValues(alpha: color.a * (1.1 - k * 0.15)));
    }
  }

  @override
  bool shouldRepaint(covariant StarRingsPainter old) => old.color != color;
}

Widget goldText(String s, TextStyle st) {
  final h = (st.fontSize ?? 20) * 1.8;
  // On the light themes the ink runs from deep gold to the text colour: a pale
  // gold gradient on a cream page is unreadable.
  final stops = NoorTheme.current.dark
      ? [NoorColors.accentSoft, NoorColors.fg, NoorColors.accent]
      : [NoorColors.accentDeep, NoorColors.accent, NoorColors.fg];
  return Text(
    s,
    style: st.copyWith(
      color: null,
      foreground: Paint()
        ..shader = LinearGradient(
                colors: stops,
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter)
            .createShader(Rect.fromLTWH(0, -h * 0.2, 400, h)),
    ),
  );
}

/// Large screen header: ornament, back button, gold title, subtitle, chips.
class NoorHero extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData? icon;
  final List<String> chips;
  final Widget? bottom;
  final Widget? trailing;
  final VoidCallback? onBack;
  const NoorHero({
    this.onBack,
    super.key,
    required this.title,
    this.subtitle = '',
    this.icon,
    this.chips = const [],
    this.bottom,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: noorPhotoActive
              ? (NoorTheme.current.dark
                  ? [NoorColors.card.withValues(alpha: 0.8), NoorColors.bgB.withValues(alpha: 0.85)]
                  : [NoorColors.bg.withValues(alpha: 0.9), NoorColors.panel])
              :  NoorColors.surfaceGradient,
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
        border:  Border(bottom: BorderSide(color: NoorColors.accentSoft.withValues(alpha: 0.4))),
        // The 40% black shadow that gives the hero depth on dark themes reads
        // as a grey band under the card on cream, so light themes separate by
        // the hairline border alone.
        boxShadow: NoorTheme.current.dark
            ? [const BoxShadow(color: Color(0x66000000), blurRadius: 18, offset: Offset(0, 8))]
            : null,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
        child: Stack(children: [
          Positioned(
            left: -70,
            top: -70,
            child: SizedBox(width: 260, height: 260, child: CustomPaint(painter: StarRingsPainter())),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onBack ?? () => Navigator.of(context).maybePop(),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color:  NoorColors.accent.withValues(alpha: 0.12),
                      border: Border.all(color:  NoorColors.accentSoft.withValues(alpha: 0.4)),
                    ),
                    child:  Icon(Icons.arrow_back_rounded, size: 21, color: kGold),
                  ),
                ),
                const Spacer(),
                if (trailing != null) trailing!,
              ]),
              const SizedBox(height: 10),
              Row(children: [
                if (icon != null)
                  Container(
                    width: 58,
                    height: 58,
                    margin: const EdgeInsetsDirectional.only(end: 14),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient:  LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: NoorColors.cardGradient),
                      border: Border.all(color: kGold, width: 1.4),
                      boxShadow:  [BoxShadow(color: NoorColors.accent.withValues(alpha: 0.33), blurRadius: 18)],
                    ),
                    child: Icon(icon, color: kGold, size: 26),
                  ),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    goldText(title,
                        const TextStyle(fontFamily: 'Amiri', fontSize: 34, fontWeight: FontWeight.bold, height: 1.35)),
                    if (subtitle.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(subtitle,
                            style:  TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, color: kMuted)),
                      ),
                  ]),
                ),
              ]),
              if (chips.isNotEmpty) ...[
                const SizedBox(height: 14),
                Wrap(spacing: 8, runSpacing: 8, children: [for (final c in chips) goldChip(c)]),
              ],
              if (bottom != null) ...[const SizedBox(height: 14), bottom!],
            ]),
          ),
        ]),
      ),
    );
  }
}

Widget goldChip(String s, {Color? ink}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color:  NoorColors.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color:  NoorColors.accentSoft.withValues(alpha: 0.33)),
      ),
      child: Text(s, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 12, fontWeight: FontWeight.w700, color: ink ?? kGold)),
    );

/// Standard card surface: gradient, gold edge, depth.
BoxDecoration noorCardDeco({bool active = false, double radius = 22}) => BoxDecoration(
      gradient:  LinearGradient(
          begin: Alignment.topRight, end: Alignment.bottomLeft, colors: NoorColors.surfaceGradient),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: active ? kGold :  NoorColors.accentSoft.withValues(alpha: 0.25), width: active ? 1.6 : 1),
      // Cards sit flat on light themes: the hairline border carries the edge,
      // and the dark-theme drop shadow would read as grey dirt on cream.
      boxShadow: NoorTheme.current.dark
          ? [
              const BoxShadow(color: Color(0x55000000), blurRadius: 14, offset: Offset(0, 6)),
              if (active) BoxShadow(color: NoorColors.accent.withValues(alpha: 0.27), blurRadius: 18),
            ]
          : null,
    );

/// Round medallion with a letter or icon.
class Medallion extends StatelessWidget {
  final String? text;
  final IconData? icon;
  final List<Color> colors;
  final double size;
  final bool selected;
  const Medallion({super.key, this.text, this.icon, required this.colors, this.size = 60, this.selected = false});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: colors),
        border: Border.all(color: selected ? kGold :  NoorColors.accentSoft.withValues(alpha: 0.4), width: selected ? 2.4 : 1.2),
        boxShadow: [
          if (selected) BoxShadow(color: colors.first.withValues(alpha: 0.7), blurRadius: 18, spreadRadius: 1),
           BoxShadow(color: Color(0x55000000), blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Center(
        child: icon != null
            ? Icon(icon, color: Colors.white, size: size * 0.45)
            : Text(text ?? '',
                style: TextStyle(fontFamily: 'Amiri', fontSize: size * 0.46, fontWeight: FontWeight.bold, color: Colors.white)),
      ),
    );
  }
}

/// Vertical gold timeline row: [card] ——● badge.
/// The thread between timeline dots: strongest between two rows, fading as it
/// meets each badge, so the line reads as one continuous path rather than a
/// stack of segments that stop dead against the circles.
BoxDecoration _thread(bool hidden, {required bool up}) {
  final gold = NoorColors.accentSoft;
  const stops = [0.0, 1.0];
  if (hidden) {
    return const BoxDecoration();
  }
  return BoxDecoration(
    gradient: LinearGradient(
      begin: up ? Alignment.bottomCenter : Alignment.topCenter,
      end: up ? Alignment.topCenter : Alignment.bottomCenter,
      colors: [
        gold.withValues(alpha: 0.10),
        gold.withValues(alpha: 0.46),
      ],
      stops: stops,
    ),
  );
}

class TimelineRow extends StatelessWidget {
  final Widget badge;
  final Widget child;
  final bool first, last;
  const TimelineRow({super.key, required this.badge, required this.child, this.first = false, this.last = false});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 46,
          child: Column(children: [
            Expanded(flex: 0, child: Container(width: 2, height: 10, decoration: _thread(first, up: true))),
            badge,
            Expanded(child: Container(width: 2, decoration: _thread(last, up: false))),
          ]),
        ),
        Expanded(child: Padding(padding: const EdgeInsets.only(bottom: 12), child: child)),
      ]),
    );
  }
}

Widget timelineDot(String s) => Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient:  LinearGradient(colors: NoorColors.cardGradient),
        border: Border.all(color: kGold, width: 1.3),
      ),
      child: Text(s, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, fontWeight: FontWeight.w800, color: kGold)),
    );

/// Search field in the app style.
Widget noorSearch(String hint, ValueChanged<String> onChanged) => TextField(
      onChanged: onChanged,
      style:  TextStyle(fontFamily: 'Tajawal', fontSize: 14, color: kCream),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle:  TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 13.5,
            color: NoorTheme.current.dark
                ? kMuted
                : NoorColors.fg.withValues(alpha: 0.8)),
        prefixIcon:  Icon(Icons.search_rounded, size: 20, color: kGoldDeep),
        filled: true,
        fillColor: NoorColors.card
            .withValues(alpha: NoorTheme.current.dark ? 0.55 : 0.92),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide:  BorderSide(color: NoorColors.accentSoft.withValues(alpha: 0.25))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide:  BorderSide(color: NoorColors.accentSoft.withValues(alpha: 0.25))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide:  BorderSide(color: kGold, width: 1.5)),
      ),
    );

/// Hero header usable as a Scaffold appBar (accounts for the status bar).
PreferredSizeWidget noorHeroBar(BuildContext context, String title,
    {String subtitle = '', IconData? icon}) {
  final top = MediaQuery.of(context).padding.top;
  // 14 top pad + 40 back row + 10 + 71 title/subtitle + 18 bottom pad = 153
  return PreferredSize(
    preferredSize: Size.fromHeight(top + 160),
    child: Padding(
      padding: EdgeInsets.only(top: top),
      child: NoorHero(title: title, subtitle: subtitle, icon: icon),
    ),
  );
}

