import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Port of guard-bridge.ts (NoorGuard plugin) over a MethodChannel.
class NoorGuard {
  static const _ch = MethodChannel('noor/guard');
  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<bool> isEnabled() async {
    if (!isAndroid) return false;
    try {
      return (await _ch.invokeMethod<bool>('isEnabled')) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> setEnabled(bool v) async {
    if (!isAndroid) return;
    try {
      await _ch.invokeMethod('setEnabled', {'enabled': v});
    } catch (_) {}
  }

  static Future<void> setPrayedStatus(String date, String prayer, bool prayed) async {
    if (!isAndroid) return;
    try {
      await _ch.invokeMethod('setPrayedStatus',
          {'date': date, 'prayer': prayer, 'prayed': prayed});
    } catch (_) {}
  }

  static Future<({bool overlay, bool accessibility})> checkPermissions() async {
    if (!isAndroid) return (overlay: false, accessibility: false);
    try {
      final m = await _ch.invokeMethod<Map>('checkPermissions');
      return (
        overlay: m?['overlay'] == true,
        accessibility: m?['accessibility'] == true
      );
    } catch (_) {
      return (overlay: false, accessibility: false);
    }
  }

  static Future<void> previewOverlay() async {
    try {
      await _ch.invokeMethod('previewOverlay');
    } catch (_) {}
  }

  static Future<void> requestOverlayPermission() async {
    if (!isAndroid) return;
    try {
      await _ch.invokeMethod('requestOverlayPermission');
    } catch (_) {}
  }

  static Future<void> requestAccessibilityPermission() async {
    if (!isAndroid) return;
    try {
      await _ch.invokeMethod('requestAccessibilityPermission');
    } catch (_) {}
  }
}

const kDisclosureKey = 'noor_accessibility_disclosure_v2_response';

/// Port of AccessibilityDisclosure.tsx. Returns true when accepted; stores
/// the response like the original.
Future<bool> showAccessibilityDisclosure(BuildContext context) async {
  const brown = Color(0xFFC19A6B);
  final r = await showDialog<bool>(
    context: context,
    barrierColor: const Color(0xB8000000),
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: DefaultTextStyle(
            style: const TextStyle(
                fontFamily: 'Tajawal', color: Color(0xFF333333), fontSize: 14, height: 1.9),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [brown, Color(0xFF8B5E3C)]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.verified_user_outlined,
                    color: Colors.white, size: 28),
              ),
              const SizedBox(height: 16),
              const Text('إفصاح استخدام خدمة إمكانية الوصول',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A1A))),
              const SizedBox(height: 8),
              const Text('خدمة اختيارية لتشغيل ميزة «حارس أوقات الصلاة»',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF8B5E3C))),
              const SizedBox(height: 16),
              const Text(
                  'يصل تطبيق نور عبر خدمة إمكانية الوصول (AccessibilityService) إلى اسم وهوية التطبيق الظاهر على الشاشة.'),
              const SizedBox(height: 12),
              const Text(
                  'تُستخدم هذه المعلومة لحظيًا ومحليًا فقط لمعرفة أنك فتحت تطبيقًا آخر أثناء وقت الصلاة، ثم عرض شاشة تذكير الصلاة.'),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: const Color(0xFFF7F0E7),
                    borderRadius: BorderRadius.circular(16)),
                child: const Text(
                    '• لا يقرأ نور محتوى التطبيقات أو النصوص أو كلمات المرور.\n'
                    '• لا يحفظ أسماء التطبيقات التي تفتحها.\n'
                    '• لا يرسل أو يشارك هذه المعلومة مع نور أو أي جهة أخرى.\n'
                    '• يمكنك إيقاف الخدمة في أي وقت من إعدادات الجهاز.',
                    style: TextStyle(
                        fontSize: 13, height: 1.9, color: Color(0xFF6F492F))),
              ),
              const SizedBox(height: 12),
              const Text(
                  'لن تُفتح إعدادات إمكانية الوصول ولن تعمل هذه الميزة إلا إذا اخترت «أوافق على الوصول والمتابعة».',
                  style: TextStyle(fontSize: 12, color: Color(0xFF666666))),
              const SizedBox(height: 24),
              Row(children: [
                Expanded(
                  flex: 40,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    style: OutlinedButton.styleFrom(
                        backgroundColor: const Color(0xFFF7F7F7),
                        foregroundColor: const Color(0xFF444444),
                        side: const BorderSide(color: Color(0xFFD8D8D8)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12))),
                    child: const Text('لا أوافق',
                        style: TextStyle(
                            fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 60,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFA67B52),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12))),
                    child: const Text('أوافق على الوصول والمتابعة',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      ),
    ),
  );
  final ok = r == true;
  final p = await SharedPreferences.getInstance();
  await p.setString(kDisclosureKey, ok ? 'accepted' : 'declined');
  if (ok) await NoorGuard.requestAccessibilityPermission();
  return ok;
}

/// App.tsx GlobalAccessibilityDisclosure: once, on startup, if not answered.
Future<void> maybeShowGlobalDisclosure(BuildContext context) async {
  if (!NoorGuard.isAndroid) return;
  final p = await SharedPreferences.getInstance();
  if (p.getString(kDisclosureKey) != null) return;
  await Future.delayed(const Duration(milliseconds: 800));
  final perms = await NoorGuard.checkPermissions();
  if (perms.accessibility || !context.mounted) return;
  await showAccessibilityDisclosure(context);
}
