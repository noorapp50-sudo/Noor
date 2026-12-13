import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'widget_bridge.dart';
import 'theme.dart';

class Governorate {
  final String id, name;
  final double lat, lng;
  final String flag;
  const Governorate(this.id, this.name, this.lat, this.lng)
      : flag = 'assets/images/flags/$id.webp';
}

const kGovernorates = <Governorate>[
  Governorate('cairo', 'القاهرة', 30.0444, 31.2357),
  Governorate('giza', 'الجيزة', 30.0131, 31.2089),
  Governorate('alex', 'الإسكندرية', 31.2001, 29.9187),
  Governorate('dakahlia', 'الدقهلية', 31.0364, 31.3807),
  Governorate('redsea', 'البحر الأحمر', 27.2579, 33.8116),
  Governorate('beheira', 'البحيرة', 30.8473, 30.3445),
  Governorate('fayoum', 'الفيوم', 29.3084, 30.8428),
  Governorate('gharbia', 'الغربية', 30.8667, 31.0333),
  Governorate('ismailia', 'الإسماعيلية', 30.5965, 32.2715),
  Governorate('menoufia', 'المنوفية', 30.4865, 30.9876),
  Governorate('minya', 'المنيا', 28.0871, 30.7618),
  Governorate('qalyubia', 'القليوبية', 30.3292, 31.2168),
  Governorate('newvalley', 'الوادي الجديد', 25.4395, 30.5501),
  Governorate('sharqia', 'الشرقية', 30.7396, 31.7196),
  Governorate('southsinai', 'جنوب سيناء', 29.5553, 34.3428),
  Governorate('kafrelsheikh', 'كفر الشيخ', 31.1107, 30.9388),
  Governorate('matruh', 'مطروح', 31.3543, 27.2373),
  Governorate('luxor', 'الأقصر', 25.6872, 32.6396),
  Governorate('aswan', 'أسوان', 24.0889, 32.8998),
  Governorate('asyut', 'أسيوط', 27.1809, 31.1837),
  Governorate('benisuef', 'بني سويف', 29.0661, 31.0994),
  Governorate('portsaid', 'بورسعيد', 31.2653, 32.3019),
  Governorate('damietta', 'دمياط', 31.4165, 31.8133),
  Governorate('sohag', 'سوهاج', 26.5591, 31.6957),
  Governorate('northsinai', 'شمال سيناء', 30.2849, 33.6245),
  Governorate('suez', 'السويس', 29.9668, 32.5498),
  Governorate('qena', 'قنا', 26.1551, 32.7160),
];

class UserProfile {
  String name;
  String gender; // male | female
  Governorate governorate;
  UserProfile({required this.name, required this.gender, required this.governorate});
}

class AppState extends ChangeNotifier {
  static const _kTheme = 'noor_theme';
  static const _kName = 'noor_name';
  static const _kGender = 'noor_gender';
  static const _kGov = 'noor_gov';

  bool loaded = false;
  String themeId = 'brown';
  bool get isDark => NoorTheme.current.dark;
  ThemeSpec get spec => NoorTheme.current;
  Future<void> setTheme(String id) async {
    themeId = id;
    NoorTheme.current = NoorTheme.byId(id);
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_kTheme, id);
  }

  UserProfile? profile;

  /// Cross-page tab switching: set to a tab index to make the shell jump there.
  final ValueNotifier<int> tabSwitch = ValueNotifier(-1);

  // App-appearance settings (keys match the web app).
  double fontScale = 1; // app_font_scale
  String bgType = 'none'; // app_bg_type: none | preset | custom
  String bgPreset = 'bg1'; // app_bg_preset
  String bgCustom = ''; // app_bg_custom (base64 data-url)

  Uint8List? _customBytes;
  /// The custom photo, decoded once. Empty or corrupt data reads as null, so a
  /// cleared or half-written photo can never be handed to the painter: that is
  /// what left the app on a blank grey screen after custom -> clear -> preset.
  Uint8List? get bgCustomBytes {
    if (bgCustom.isEmpty) return null;
    if (_customBytes != null) return _customBytes;
    try {
      final b64 = bgCustom.contains(',') ? bgCustom.split(',').last : bgCustom;
      if (b64.isEmpty) return null;
      final bytes = base64Decode(b64);
      if (bytes.isEmpty) return null;
      return _customBytes = bytes;
    } catch (_) {
      return null;
    }
  }

  /// A custom choice with no usable photo is not a background: it falls back to
  /// the preset, so choosing a preset never depends on a custom file existing.
  bool get hasBg => bgType != 'none';
  /// A custom choice whose photo is gone paints the preset, never nothing.
  String? get bgPresetAsset => bgType == 'custom' && bgCustomBytes != null
      ? null
      : 'assets/images/bg/$bgPreset.webp';

  Future<void> load() async {
    // Screenshot/demo helper: ?demo=1 seeds a profile (web only).
    if (kIsWeb && Uri.base.queryParameters['demo'] == '1') {
      themeId = Uri.base.queryParameters['theme'] ?? 'brown';
      NoorTheme.current = NoorTheme.byId(themeId);
      profile = UserProfile(
          name: 'سيف', gender: 'male', governorate: kGovernorates[21]);
      final dbg = Uri.base.queryParameters['bg'];
      if (dbg != null) { bgType = 'preset'; bgPreset = dbg; }
      loaded = true;
      notifyListeners();
      return;
    }
    final p = await SharedPreferences.getInstance();
    themeId = p.getString(_kTheme) ?? 'brown';
    if (themeId == 'dark') themeId = 'brown';
    if (themeId == 'light') themeId = 'beige';
    NoorTheme.current = NoorTheme.byId(themeId);
    fontScale = p.getDouble('app_font_scale') ?? 1;
    bgType = p.getString('app_bg_type') ?? 'none';
    bgPreset = p.getString('app_bg_preset') ?? 'bg1';
    bgCustom = p.getString('app_bg_custom') ?? '';
    final name = p.getString(_kName);
    final govId = p.getString(_kGov);
    if (name != null && govId != null) {
      final gov = kGovernorates.firstWhere((g) => g.id == govId,
          orElse: () => kGovernorates.first);
      profile = UserProfile(
          name: name, gender: p.getString(_kGender) ?? 'male', governorate: gov);
    }
    loaded = true;
    notifyListeners();
  }

  Future<void> setFontScale(double v) async {
    fontScale = v;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setDouble('app_font_scale', v);
  }

  Future<void> setBgType(String v) async {
    bgType = v;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('app_bg_type', v);
  }

  Future<void> setBgPreset(String v) async {
    bgPreset = v;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('app_bg_preset', v);
  }

  Future<void> setBgCustom(String v) async {
    _customBytes = null;
    bgCustom = v;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('app_bg_custom', v);
  }

  Future<void> setDark(bool v) async {
    await setTheme(v ? 'brown' : 'beige');
    WidgetBridge.push(profile, dark: v);
  }

  Future<void> saveProfile(UserProfile pr) async {
    profile = pr;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_kName, pr.name);
    await p.setString(_kGender, pr.gender);
    await p.setString(_kGov, pr.governorate.id);
    WidgetBridge.push(pr, dark: isDark);
  }
}
