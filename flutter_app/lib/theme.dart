import 'package:flutter/material.dart';

/// Data-driven theme: one ThemeSpec per theme, everything else reads from [NoorTheme.current].
class ThemeSpec {
  final String id, nameAr;
  final bool dark;
  final Color bg, fg, card, secondary, mutedFg, border;
  final Color accent, accentSoft, accentDeep, accent2;
  final Color bgA, bgB, bgC, panel, panel2;
  final double hue, sat; // hue shift target for green-family art (-1 = keep) // deep surfaces for hero cards / gradients
  final Color onAccent;
  final String images; // asset folder key: assets/images/themes/<images>/
  final String tasbih; // device finish: green | brown | beige | white | gray
  final Color paper, paperInk; // mushaf page
  final Color linen; // weave tint for the verse-card linen texture
  const ThemeSpec({
    required this.id, required this.nameAr, required this.dark,
    required this.bg, required this.fg, required this.card, required this.secondary,
    required this.mutedFg, required this.border,
    required this.accent, required this.accentSoft, required this.accentDeep, required this.accent2,
    required this.bgA, required this.bgB, required this.bgC, required this.hue, required this.sat, required this.panel, required this.panel2,
    required this.onAccent, required this.images, required this.tasbih,
    required this.paper, required this.paperInk, required this.linen,
  });
}

class NoorTheme {
  static const green = ThemeSpec(
    id: 'green', nameAr: 'أخضر وذهبي', dark: true,
    bg: Color(0xFF0A2018), fg: Color(0xFFF7F4E8), card: Color(0xFF102A20), secondary: Color(0xFF143328),
    mutedFg: Color(0xFF9DBFA9), border: Color(0xFF2A5C44),
    accent: Color(0xFFCBA45E), accentSoft: Color(0xFFE9CE93), accentDeep: Color(0xFF96723F), accent2: Color(0xFFC8991A),
    bgA: Color(0xFF0E2C20), bgB: Color(0xFF081A13), panel: Color(0xFF123226), panel2: Color(0xFF16412F), bgC: Color(0xFF05110C), hue: -1, sat: 1,
    onAccent: Color(0xFF07170F), images: 'green', tasbih: 'green',
    paper: Color(0xFF0F2A1F), paperInk: Color(0xFFF1E6C8), linen: Color(0xFF2A5C44));
  static const brown = ThemeSpec(
    id: 'brown', nameAr: 'بني', dark: true,
    bg: Color(0xFF181311), fg: Color(0xFFFDFBF2), card: Color(0xFF241D19), secondary: Color(0xFF2C2421),
    mutedFg: Color(0xFFA39C8F), border: Color(0xFF3B302B),
    accent: Color(0xFFC19A6B), accentSoft: Color(0xFFE8C98A), accentDeep: Color(0xFF8B6B3D), accent2: Color(0xFFC8991A),
    bgA: Color(0xFF1A1208), bgB: Color(0xFF0F0C07), bgC: Color(0xFF0B0806), panel: Color(0xFF2C1E16), panel2: Color(0xFF2A1D0C), hue: 32, sat: 0.55,
    onAccent: Color(0xFF1A1208), images: 'brown', tasbih: 'brown',
    paper: Color(0xFF1A1208), paperInk: Color(0xFFF1E6C8), linen: Color(0xFF503214));
  // Rebuilt from the ground up: one flat opaque page surface, solid white
  // cards, a single bronze accent. bgA/bgB/bgC all equal bg on purpose, so the
  // per-page wash gradients collapse into that flat surface instead of layering
  // three creams over each other.
  static const beige = ThemeSpec(
    id: 'beige', nameAr: 'فاتح', dark: false,
    bg: Color(0xFFF8F5EE), fg: Color(0xFF241B13), card: Color(0xFFFFFFFF), secondary: Color(0xFFF0EAE0),
    mutedFg: Color(0xFF6E5F4E), border: Color(0xFFE3D9C7),
    accent: Color(0xFF94661F), accentSoft: Color(0xFFDFC28C), accentDeep: Color(0xFF6B4514), accent2: Color(0xFFB0842F),
    bgA: Color(0xFFF8F5EE), bgB: Color(0xFFF8F5EE), bgC: Color(0xFFF8F5EE), panel: Color(0xFFFFFFFF), panel2: Color(0xFFF1EBDF), hue: 32, sat: 0.55,
    onAccent: Color(0xFFFFFFFF), images: 'beige', tasbih: 'beige',
    paper: Color(0xFFFFFDF7), paperInk: Color(0xFF241B13), linen: Color(0xFF8C6E46));
  static const white = ThemeSpec(
    id: 'white', nameAr: 'أبيض', dark: false,
    bg: Color(0xFFFFFFFF), fg: Color(0xFF14231C), card: Color(0xFFF6F8F7), secondary: Color(0xFFEAF0EC),
    mutedFg: Color(0xFF4F6157), border: Color(0xFFB4C6BB),
    accent: Color(0xFF1F7A56), accentSoft: Color(0xFF2E9A6E), accentDeep: Color(0xFF145C40), accent2: Color(0xFFB8893A),
    bgA: Color(0xFFF7FAF8), bgB: Color(0xFFF1F7F3), bgC: Color(0xFFEBF3EE), hue: -1, sat: 1, panel: Color(0xFFF3F8F5), panel2: Color(0xFFEAF2ED),
    onAccent: Color(0xFFFFFFFF), images: 'white', tasbih: 'white',
    paper: Color(0xFFFFFFFF), paperInk: Color(0xFF111111), linen: Color(0xFF8C6E46));
  static const gray = ThemeSpec(
    id: 'gray', nameAr: 'رمادي', dark: true,
    bg: Color(0xFF16181B), fg: Color(0xFFF2F3F4), card: Color(0xFF1F2226), secondary: Color(0xFF272B30),
    mutedFg: Color(0xFF9AA1A8), border: Color(0xFF353A40),
    accent: Color(0xFFB9C2CB), accentSoft: Color(0xFFDDE3E8), accentDeep: Color(0xFF7D8892), accent2: Color(0xFFC9A55C),
    bgA: Color(0xFF1F2328), bgB: Color(0xFF121417), bgC: Color(0xFF0C0E10), hue: 210, sat: 0.06, panel: Color(0xFF2E343B), panel2: Color(0xFF262B31),
    onAccent: Color(0xFF121417), images: 'gray', tasbih: 'gray',
    paper: Color(0xFF1F2328), paperInk: Color(0xFFE9ECEF), linen: Color(0xFF3A4148));
  static const all = [green, brown, beige, white, gray];
  static ThemeSpec current = brown;
  static ThemeSpec byId(String? id) => id == 'light' ? beige : id == 'dark' ? brown : all.firstWhere((t) => t.id == id, orElse: () => brown);
}

class NoorColors {
  static ThemeSpec get _t => NoorTheme.current;
  static Color get bgLight => _t.bg;
  static Color get fgLight => _t.fg;
  static Color get cardLight => _t.card;
  static Color get primary => _t.accent;
  static Color get secondaryLight => _t.secondary;
  static Color get mutedLight => _t.secondary;
  static Color get mutedFgLight => _t.mutedFg;
  static Color get borderLight => _t.border;
  // Short aliases: the theme tokens the pages read directly.
  static Color get bg => _t.bg;
  static Color get fg => _t.fg;
  static Color get card => _t.card;
  static Color get secondary => _t.secondary;
  static Color get mutedFg => _t.mutedFg;
  static Color get border => _t.border;
  static const destructiveLight = Color(0xFFEF4343);
  static Color get bgDark => _t.bg;
  static Color get fgDark => _t.fg;
  static Color get cardDark => _t.card;
  static Color get secondaryDark => _t.secondary;
  static Color get mutedFgDark => _t.mutedFg;
  static Color get borderDark => _t.border;
  static const destructiveDark = Color(0xFF7C1D1D);

  // Palette tokens (replace hard-coded hexes across pages)
  static Color get accent => _t.accent;
  static Color get accentSoft => _t.accentSoft;
  static Color get accentDeep => _t.accentDeep;
  static Color get accent2 => _t.accent2;
  static Color get bgA => _t.bgA;
  static Color get bgB => _t.bgB;
  static Color get bgC => _t.bgC;
  static Color get panel => _t.panel;
  static Color get panel2 => _t.panel2;
  static Color get onAccent => _t.onAccent;
  /// Gold-role ink: pale gold on dark themes, deep gold on light ones, so gold
  /// text and icons stay readable on cream pages.
  static Color get linen => _t.linen;
  static Color get goldInk => _t.dark ? _t.accentSoft : _t.accentDeep;
  /// Fill gradient for accent surfaces. On light themes it runs deep so white
  /// ink on it clears the contrast floor; on dark themes it keeps the pale start.
  static List<Color> get accentGradient =>
      _t.dark ? [_t.accentSoft, _t.accent] : [_t.accentDeep, _t.accent];
  /// Card surface fill. On dark themes depth comes from two close dark tones;
  /// on light themes it is one flat white so cards stop reading as tan mud.
  static List<Color> get surfaceGradient =>
      _t.dark ? [_t.panel, _t.bgA] : [_t.card, _t.card];
  /// The same idea for cards built from the secondary tone.
  static List<Color> get cardGradient =>
      _t.dark ? [_t.secondary, _t.bgA] : [_t.card, _t.card];
  /// Surface opacity, driven by the slider in Settings. It lives here because
  /// every card reads it while it paints, so AppState writes it on load and on
  /// every change and the whole app follows.
  static double _cardOpacity = 0.92;

  /// Surfaces that carry text must not let a chosen background photo through,
  /// so the transparency slider only applies while the page is a flat colour.
  static double get cardOpacity => noorPhotoActive ? 1.0 : _cardOpacity;
  static set cardOpacity(double v) => _cardOpacity = v;
  static const double radius = 16.0;
}

class NoorFonts {
  static const sans = 'Tajawal';
  static const serif = 'Amiri';
  static const quran = 'Scheherazade New';
}

ThemeData noorThemeData({bool transparentScaffold = false}) {
  final t = NoorTheme.current;
  final scheme = ColorScheme(
    brightness: t.dark ? Brightness.dark : Brightness.light,
    primary: t.accent, onPrimary: t.onAccent,
    secondary: t.secondary, onSecondary: t.fg,
    error: NoorColors.destructiveLight, onError: Colors.white,
    surface: t.card, onSurface: t.fg,
  );
  return ThemeData(
    useMaterial3: true, colorScheme: scheme,
    scaffoldBackgroundColor: transparentScaffold ? Colors.transparent : t.bg, fontFamily: NoorFonts.sans,
    splashFactory: InkRipple.splashFactory,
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
      color: NoorColors.bgDark,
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

/// Green-family art colors re-tinted to the active theme (hue shift, same lightness).
Color tg(int hex) {
  final t = NoorTheme.current;
  final c = Color(hex);
  if (t.hue < 0) return c;
  final h = HSLColor.fromColor(c);
  return h.withHue(t.hue).withSaturation((h.saturation * t.sat).clamp(0.0, 1.0)).toColor();
}

PreferredSizeWidget noorBar(String t) => AppBar(
      backgroundColor: Colors.transparent,
      foregroundColor: const Color(0xFFE8D9B8),
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      centerTitle: false,
      toolbarHeight: 72,
      titleSpacing: 20,
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF2B2113), Color(0xFF14100A)]),
          border: Border(bottom: BorderSide(color: Color(0x55E8C98F))),
        ),
      ),
      title: Text(t,
          style: const TextStyle(
              fontFamily: 'Amiri', fontWeight: FontWeight.bold, fontSize: 26, color: Color(0xFFE8C98F))),
      actions: [
        Builder(
          builder: (c) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => Navigator.of(c).maybePop(),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0x1FC19A6B),
                  border: Border.all(color: const Color(0x66E8C98F)),
                ),
                child: const Icon(Icons.arrow_forward_rounded, size: 21, color: Color(0xFFE8C98F)),
              ),
            ),
          ),
        ),
      ],
    );


/// True while a photo background is active; page Scaffolds go transparent so
/// the photo (drawn under the Navigator in main.dart) shows on every screen.
bool noorPhotoActive = false;
Color noorPhotoBg(Color c) => noorPhotoActive ? Colors.transparent : c;

/// Pages whose title sits straight on the page (no hero card) keep a band of
/// the page colour behind it, so the title still reads over a photo.
List<Color> noorTitleBand() => [
      NoorColors.bg.withValues(alpha: 0.94),
      NoorColors.bg.withValues(alpha: 0.5),
      Colors.transparent,
    ];

/// Scrim laid over the chosen background photo. On the dark themes it dims the
/// photo; on the light ones it frosts it in the page colour, so dark ink stays
/// readable instead of sitting on a dimmed photo.
List<Color> noorBgScrimColors() {
  final t = NoorTheme.current;
  return t.dark
      ? const [Color(0x8C000000), Color(0xB3000000)]
      : [
          // Light used to frost the photo at 86 to 95 percent of the page
          // colour, which all but erased it. The cards over it are opaque now,
          // so the photo can carry at 60 to 78.
          t.bg.withValues(alpha: 0.60),
          t.bg.withValues(alpha: 0.78),
        ];
}
