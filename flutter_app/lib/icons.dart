import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Renders one of the app's custom SVG icons. The SVGs were rendered
/// from the original React components 1:1 and use `currentColor`,
/// which we bind to [color].
class NoorIcon extends StatelessWidget {
  final String asset; // e.g. 'noor_tasbih' or 'nav_home'
  final double size;
  final Color color;
  const NoorIcon(this.asset, {super.key, this.size = 24, required this.color});

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/icons/$asset.svg',
      width: size,
      height: size,
      theme: SvgTheme(currentColor: color),
    );
  }
}

/// Icon asset name constants (match assets/icons/*.svg).
class NoorIcons {
  static const tasbih = 'noor_tasbih';
  static const morning = 'noor_morning';
  static const evening = 'noor_evening';
  static const sleep = 'noor_sleep';
  static const duaHands = 'noor_duahands';
  static const mosque = 'noor_mosque';
  static const quranBook = 'noor_quranbook';
  static const mic = 'noor_mic';
  static const smartReader = 'noor_smartreader';
  static const islamicStar = 'noor_islamicstar';
  static const moon = 'noor_moon';
  static const scroll = 'noor_scroll';
  static const headphones = 'noor_headphones';
  static const radio = 'noor_radio';
  static const mosqueMap = 'noor_mosquemap';
  static const homeEnter = 'noor_homeenter';
  static const food = 'noor_food';
  static const travel = 'noor_travel';
  static const rain = 'noor_rain';
  static const shieldHeart = 'noor_shieldheart';
  static const prophet = 'noor_prophet';
  static const supplication = 'noor_supplication';
  static const hadith = 'noor_hadith';
  static const qiblaCompass = 'noor_qiblacompass';
  static const hifz = 'noor_hifz';
  static const quranVideo = 'noor_quranvideo';
  static const wudu = 'noor_wudu';
  static const prayerSteps = 'noor_prayersteps';

  static const tv = 'noor_tv';
  static const navHome = 'nav_home';
  static const navQuran = 'nav_quran';
  static const navAzkar = 'nav_azkar';
  static const navTasbih = 'nav_tasbih';
  static const navRanking = 'nav_ranking';
  static const navMore = 'nav_more';
}
