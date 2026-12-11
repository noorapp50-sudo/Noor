import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'character.dart';
import 'theme.dart';

/// The coach: the character on the left, pointing at a card on the right that
/// carries the words. Used wherever a screen has something to explain before
/// the person acts.
class CharacterCoach extends StatelessWidget {
  final String title;
  final String text;
  final VoidCallback? onClose;
  const CharacterCoach({
    super.key,
    required this.title,
    required this.text,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final c = CharacterController.instance;
    // The welcome screens are cream, so the card there is plain white with the
    // design's own inks. On a dark page it follows the theme instead of
    // dropping a white block onto it.
    final dark = context.isDark;
    final cardColor = dark ? context.noorCard : Colors.white;
    final titleColor = dark ? NoorColors.accentSoft : const Color(0xFF6B482B);
    final bodyColor = dark ? context.noorFg : const Color(0xFF33241A);
    final closeColor = dark ? context.noorMutedFg : const Color(0x996B482B);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const SizedBox(width: 4),
        Expanded(
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [
                BoxShadow(color: Color(0x1A6B482B), blurRadius: 18, offset: Offset(0, 6)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(title,
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: titleColor)),
                    const Spacer(),
                    if (onClose != null)
                      GestureDetector(
                        onTap: onClose,
                        behavior: HitTestBehavior.opaque,
                        child: Icon(Icons.close_rounded,
                            size: 18, color: closeColor),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(text,
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 13.5,
                        height: 1.5,
                        color: bodyColor)),
              ],
            ),
          ),
        ),
        // The figure, carrying the original's own drop shadow.
        SizedBox(
          width: 104,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: c,
                builder: (_, __) =>
                    _ShadowedFigure(asset: c.poseAsset, dark: dark),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The coach as a page shows it: the character beside whatever line the
/// controller is holding. Nothing is drawn while the controller has no line,
/// and its two-second reactions clear themselves.
class CharacterLine extends StatelessWidget {
  final String title;
  final VoidCallback? onClose;
  const CharacterLine({super.key, required this.title, this.onClose});

  @override
  Widget build(BuildContext context) {
    final c = CharacterController.instance;
    return AnimatedBuilder(
      animation: c,
      builder: (_, __) {
        final msg = c.message;
        if (msg == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: CharacterCoach(title: title, text: msg, onClose: onClose),
        );
      },
    );
  }
}


/// The figure with the shadow the original gives it (drop-shadow 0 6px 18px):
/// a blurred, darkened copy of the same drawing sitting 6px lower. Cast from
/// the figure's own outline, so nothing sits on the floor as a box.
class _ShadowedFigure extends StatelessWidget {
  final String asset;
  final bool dark;
  const _ShadowedFigure({required this.asset, required this.dark});

  @override
  Widget build(BuildContext context) {
    final shadow = ImageFiltered(
      imageFilter: ui.ImageFilter.blur(sigmaX: 9, sigmaY: 9),
      child: ColorFiltered(
        colorFilter: ColorFilter.mode(
            Colors.black.withValues(alpha: dark ? 0.40 : 0.24),
            BlendMode.srcIn),
        child: Image.asset(asset, height: 176, fit: BoxFit.contain),
      ),
    );
    return Stack(
      alignment: Alignment.center,
      children: [
        Transform.translate(offset: const Offset(0, 6), child: shadow),
        Image.asset(asset, height: 176, fit: BoxFit.contain),
      ],
    );
  }
}


/// The coach as the page sees it: the figure and its words floating above the
/// screen instead of sitting inside the page's own column.
///
/// Laid out like the original's TutorialMascot: the figure at the bottom-left
/// corner, a small bubble beside it with the tail pointing at the figure's
/// hand, and the words inside. The original dismisses on a tap anywhere, which
/// would swallow every tap on the page underneath, so the dismissal here is
/// the تخطي pill in the bubble and the rest of the screen stays live.
class FloatingCoach extends StatelessWidget {
  /// In flow, the coach takes its own band in the layout instead of floating
  /// over the page: the shell uses this so nothing is ever drawn on top of the
  /// page's own rows. Floating is for pushed routes, which sit above the shell.
  final bool inFlow;
  const FloatingCoach({super.key, this.inFlow = false});

  @override
  Widget build(BuildContext context) {
    final c = CharacterController.instance;
    return AnimatedBuilder(
      animation: c,
      builder: (_, __) {
        final msg = c.message;
        if (msg == null) return const SizedBox.shrink();
        final dark = context.isDark;
        // The original's bubble is cream; on a dark page it follows the theme
        // instead of dropping a white block onto the night sky.
        final cardTop = dark ? context.noorCard : const Color(0xFFFFFEF9);
        final cardBottom = dark ? context.noorCard : const Color(0xFFFEF3D6);
        final titleColor = dark ? NoorColors.accentSoft : const Color(0xFF6B482B);
        final bodyColor = dark ? context.noorFg : const Color(0xFF6B4D22);
        // It floats above the Navigator, so nothing above it provides a
        // Material: without this the words paint yellow and underlined.
        final row = Row(
                // RTL: end is the left edge, so the figure sits at the left
                // corner and the bubble runs to its right, as in the original.
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 246),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 34),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            padding: const EdgeInsets.fromLTRB(14, 11, 14, 10),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [cardTop, cardBottom],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: NoorColors.accent
                                      .withValues(alpha: dark ? 0.35 : 0.45),
                                  width: 1.2),
                              boxShadow: const [
                                BoxShadow(
                                    color: Color(0x386B482B),
                                    blurRadius: 26,
                                    offset: Offset(0, 8)),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(msg,
                                    style: TextStyle(
                                        fontFamily: 'Tajawal',
                                        fontSize: 13,
                                        height: 1.5,
                                        fontWeight: FontWeight.w600,
                                        color: bodyColor)),
                                const SizedBox(height: 7),
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: GestureDetector(
                                    onTap: c.rest,
                                    behavior: HitTestBehavior.opaque,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 11, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: NoorColors.accent
                                            .withValues(alpha: 0.14),
                                        borderRadius:
                                            BorderRadius.circular(99),
                                        border: Border.all(
                                            color: NoorColors.accent
                                                .withValues(alpha: 0.38)),
                                      ),
                                      child: Text('تخطي',
                                          style: TextStyle(
                                              fontFamily: 'Tajawal',
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.bold,
                                              color: titleColor)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // The tail, pointing at the figure's hand.
                          Positioned(
                            left: -9,
                            bottom: 16,
                            child: CustomPaint(
                              size: const Size(11, 18),
                              painter: _TailPainter(
                                  fill: dark ? cardTop : const Color(0xFFFEF6E4),
                                  border: NoorColors.accent
                                      .withValues(alpha: dark ? 0.35 : 0.45)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 1),
                  SizedBox(
                    width: 116,
                    child: _ShadowedFigure(asset: c.poseAsset, dark: dark),
                  ),
                ],
              );
        if (inFlow) {
          // The shell extends its body behind the floating bottom bar, so the
          // band leaves the bar's own height (68 + its margins) free.
          return Material(
            type: MaterialType.transparency,
            child: Container(
              // A short fade at the top so the page's last row ends softly
              // against the band instead of being cut by a hard line.
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0, 0.35],
                  colors: [
                    (dark ? NoorColors.bg : NoorColors.bg).withValues(alpha: 0),
                    dark ? NoorColors.bg : NoorColors.bg,
                  ],
                ),
              ),
              padding: EdgeInsets.fromLTRB(
                  2, 4, 2, 84 + MediaQuery.of(context).padding.bottom),
              child: row,
            ),
          );
        }
        return Material(
          type: MaterialType.transparency,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(2, 0, 2, kCoachBottom),
              child: row,
            ),
          ),
        );
      },
    );
  }
}

/// How far the coach sits above the bottom edge, and how much room a page
/// should leave so its own last rows can be scrolled clear of it.
const double kCoachBottom = 86;
const double kCoachReserve = 150;

/// The bubble's tail: a small triangle with only its two outer edges drawn, so
/// it reads as the bubble's own outline folding toward the figure.
class _TailPainter extends CustomPainter {
  final Color fill;
  final Color border;
  const _TailPainter({required this.fill, required this.border});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width, 0)
      ..lineTo(0, size.height / 2)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = fill);
    final edge = Path()
      ..moveTo(size.width, 0)
      ..lineTo(0, size.height / 2)
      ..lineTo(size.width, size.height);
    canvas.drawPath(
        edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = border);
  }

  @override
  bool shouldRepaint(_TailPainter old) =>
      old.fill != fill || old.border != border;
}
