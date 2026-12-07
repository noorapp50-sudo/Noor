import 'package:flutter/material.dart';

/// Noor design tokens — ported 1:1 from the React app's index.css
/// (HSL values converted exactly).
class NoorColors {
  // Light
  static const bgLight = Color(0xFFFDFBF2); // 51 71% 97%
  static const fgLight = Color(0xFF2A1E18); // 20 28% 13%
  static const cardLight = Color(0xFFFFFFFF);
  static const primary = Color(0xFFC29B6B); // 33 42% 59% golden
  static const secondaryLight = Color(0xFFEBE6E0); // 33 20% 90%
  static const mutedLight = Color(0xFFF1EDE4); // 40 30% 92%
  static const mutedFgLight = Color(0xFF756357); // 25 15% 40%
  static const borderLight = Color(0xFFE0DBD1); // 40 20% 85%
  static const destructiveLight = Color(0xFFEF4343);

  // Dark
  static const bgDark = Color(0xFF0B1F17); // 20 18% 8%
  static const fgDark = Color(0xFFFDFBF2);
  static const cardDark = Color(0xFF12291F); // 20 18% 12%
  static const secondaryDark = Color(0xFF163326); // 20 15% 15%
  static const mutedFgDark = Color(0xFF9FB3A5); // 40 10% 60%
  static const borderDark = Color(0xFF264A38); // 20 15% 20%
  static const destructiveDark = Color(0xFF7C1D1D);

  static const double cardOpacity = 0.92;
  static const double radius = 16.0; // --radius: 1rem
}

class NoorFonts {
  static const sans = 'Tajawal';
  static const serif = 'Amiri';
  static const quran = 'Scheherazade New';
}

ThemeData noorLightTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: NoorColors.primary,
    onPrimary: Colors.white,
    secondary: NoorColors.secondaryLight,
    onSecondary: NoorColors.fgLight,
    error: NoorColors.destructiveLight,
    onError: Colors.white,
    surface: NoorColors.cardLight,
    onSurface: NoorColors.fgLight,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: NoorColors.bgLight,
    fontFamily: NoorFonts.sans,
    splashFactory: InkRipple.splashFactory,
  );
}

ThemeData noorDarkTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: NoorColors.primary,
    onPrimary: NoorColors.fgLight,
    secondary: NoorColors.secondaryDark,
    onSecondary: NoorColors.fgDark,
    error: NoorColors.destructiveDark,
    onError: NoorColors.fgDark,
    surface: NoorColors.cardDark,
    onSurface: NoorColors.fgDark,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: NoorColors.bgDark,
    fontFamily: NoorFonts.sans,
  );
}

extension NoorThemeX on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get noorCard => isDark ? NoorColors.cardDark : NoorColors.cardLight;
  Color get noorFg => isDark ? NoorColors.fgDark : NoorColors.fgLight;
  Color get noorMutedFg => isDark ? NoorColors.mutedFgDark : NoorColors.mutedFgLight;
  Color get noorBorder => isDark ? NoorColors.borderDark : NoorColors.borderLight;
}

/// Tiled islamic-pattern background, blend multiply (light) / screen (dark),
/// exactly like the web app's body rule.
class NoorPatternBackground extends StatelessWidget {
  final Widget child;
  const NoorPatternBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    return Container(
      color: dark ? NoorColors.bgDark : NoorColors.bgLight,
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: dark ? 0.05 : 0.06,
              child: Image.asset(
                'assets/images/islamic-pattern.webp',
                repeat: ImageRepeat.repeat,
                width: 300,
                height: 300,
                filterQuality: FilterQuality.low,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
