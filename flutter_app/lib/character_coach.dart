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
