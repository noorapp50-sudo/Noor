import 'dart:ui' as ui;

import 'package:flutter/material.dart';


/// The scene each prayer wears on the countdown card: the same background the
/// adhan screen uses for that prayer. Sunrise has no screen of its own, so it
/// borrows the dawn.
const kHeroScenes = <String, String>{
  'الفجر': 'assets/images/adhan/p15_01.png',
  'الشروق': 'assets/images/adhan/p15_01.png',
  'الظهر': 'assets/images/adhan/p15_05.png',
  'العصر': 'assets/images/adhan/p15_07.png',
  'المغرب': 'assets/images/adhan/p15_10.png',
  'العشاء': 'assets/images/adhan/p15_13.png',
};

/// Each scene's tint, deepened at the foot so the countdown always sits on a
/// dark anchor and the cream type never has to fight the photograph.
const kHeroGradients = <String, List<Color>>{
  'الفجر': [Color(0xB3140E14), Color(0x59140E14), Color(0x73140E14), Color(0xB3140E14), Color(0xF20A0704)],
  'الشروق': [Color(0xB3140E14), Color(0x59140E14), Color(0x73140E14), Color(0xB3140E14), Color(0xF20A0704)],
  'الظهر': [Color(0xCC2A3320), Color(0x8C2A3320), Color(0x992A3320), Color(0xCC2A3320), Color(0xF2141608)],
  'العصر': [Color(0xB32A1608), Color(0x7A2A1608), Color(0x8C2A1608), Color(0xB32A1608), Color(0xF20F0A04)],
  'المغرب': [Color(0xB30F0610), Color(0x7A0F0610), Color(0x8C0F0610), Color(0xB30F0610), Color(0xF2080406)],
  'العشاء': [Color(0xB3040A14), Color(0x66040A14), Color(0x73040A14), Color(0xB3040A14), Color(0xF2020408)],
};

const kHeroFallback = 'assets/images/v2/home_night.jpg';

const kHeroFallbackGradient = [
  Color(0xB3000000),
  Color(0x33000000),
  Color(0x55000000),
  Color(0xB3000000),
  Color(0xF20A0704),
];

({String asset, List<Color> gradient}) heroSceneFor(String? prayer) {
  if (prayer == null) {
    return (asset: kHeroFallback, gradient: kHeroFallbackGradient);
  }
  return (
    asset: kHeroScenes[prayer] ?? kHeroFallback,
    gradient: kHeroGradients[prayer] ?? kHeroFallbackGradient,
  );
}

/// The home screen's countdown card. It wears the scene of whichever prayer is
/// next, with that scene's own tint, and moves on to the following prayer when
/// that one passes. Split out of the page so it can be rendered on its own.
class HomeHero extends StatelessWidget {
  const HomeHero({
    super.key,
    required this.hijriLabel,
    required this.gregorianLabel,
    required this.hijriAdjustLabel,
    required this.onAdjustMinus,
    required this.onAdjustPlus,
    required this.onPrevDay,
    required this.onNextDay,
    required this.showReturnToday,
    required this.onReturnToday,
    required this.offsetLabel,
    required this.sceneAsset,
    required this.sceneGradient,
    this.nextName,
    this.nextTimeLabel,
    this.countdown = '00:00:00',
    this.progress = 0,
  });

  final String hijriLabel;
  final String gregorianLabel;
  final String hijriAdjustLabel;
  final VoidCallback onAdjustMinus;
  final VoidCallback onAdjustPlus;
  final VoidCallback onPrevDay;
  final VoidCallback onNextDay;
  final bool showReturnToday;
  final VoidCallback onReturnToday;
  final String offsetLabel;
  final String sceneAsset;
  final List<Color> sceneGradient;
  final String? nextName;
  final String? nextTimeLabel;
  final String countdown;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 400,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              blurRadius: 30,
              offset: const Offset(0, 14)),
        ],
        border: Border.all(color: const Color(0x33E8C98A)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(fit: StackFit.expand, children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 900),
          child: SizedBox.expand(
            key: ValueKey(sceneAsset),
            child: Image.asset(sceneAsset,
                fit: BoxFit.cover, alignment: Alignment.topCenter),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: sceneGradient,
              stops: const [0.0, 0.34, 0.5, 0.7, 1.0],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _roundArrow(Icons.chevron_right, onPrevDay),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0x8C140E06),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0x4DE8C98A)),
                ),
                child: Column(children: [
                  Text(hijriLabel,
                      style: const TextStyle(
                          fontFamily: 'Tajawal',
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Colors.white,
                          shadows: [Shadow(blurRadius: 8, color: Colors.black54)])),
                  const SizedBox(height: 2),
                  Text(gregorianLabel,
                      style: const TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 12,
                          color: Color(0xCCFFFFFF),
                          shadows: [Shadow(blurRadius: 8, color: Colors.black54)])),
                ])),
              _roundArrow(Icons.chevron_left, onNextDay),
            ]),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                    color: const Color(0x73140E06),
                    borderRadius: BorderRadius.circular(16)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  _adjBtn('−', onAdjustMinus),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(hijriAdjustLabel,
                        style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 11,
                            color: Color(0xCCFFFFFF))),
                  ),
                  _adjBtn('+', onAdjustPlus),
                ])),
            ),
            if (showReturnToday)
              GestureDetector(
                onTap: onReturnToday,
                child: const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('العودة لليوم',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 12,
                          color: Color(0xFFE8C98A),
                          decoration: TextDecoration.underline)),
                ),
              ),
            const Spacer(),
            if (nextName != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0x99140E06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0x66E8C98A)),
                ),
                child: const Text('الصلاة القادمة',
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFE8C98A))),
              ),
              const SizedBox(height: 10),
              ShaderMask(
                shaderCallback: (r) => const LinearGradient(
                        colors: [Color(0xFFFFF1CC), Color(0xFFE8C98A), Color(0xFFC19A6B)])
                    .createShader(r),
                child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Text(nextName!,
                        style: const TextStyle(
                            fontFamily: 'NoorTitle',
                            fontWeight: FontWeight.bold,
                            fontSize: 54,
                            height: 1.45,
                            color: Colors.white))),
              ),
              Directionality(
                textDirection: ui.TextDirection.ltr,
                child: Text(countdown,
                    style: const TextStyle(
                        fontFamily: 'NoorDisplay',
                        fontSize: 44,
                        height: 1.1,
                        letterSpacing: 2,
                        fontFeatures: [FontFeature.tabularFigures()],
                        color: Colors.white,
                        shadows: [Shadow(blurRadius: 14, color: Color(0x88E8C98A))])),
              ),
              const SizedBox(height: 8),
              Text('الساعة ${nextTimeLabel ?? ''}',
                  style: const TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 14,
                      color: Color(0xCCFFFFFF))),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  minHeight: 5,
                  value: progress,
                  backgroundColor: const Color(0x33FFFFFF),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFFE8C98A)),
                ),
              ),
            ] else
              Text(offsetLabel,
                  style: const TextStyle(
                      fontFamily: 'NoorTitle', fontSize: 30, color: Colors.white)),
          ]),
        ),
      ]),
    );
  }

  Widget _adjBtn(String t, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0x33FFFFFF),
              border: Border.all(color: const Color(0x55E8C98A))),
          child: Text(t,
              style: const TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 15,
                  height: 1.1,
                  color: Color(0xFFE8C98A))),
        ),
      );

  Widget _roundArrow(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 16, color: Colors.white),
      ),
    );
  }
}
