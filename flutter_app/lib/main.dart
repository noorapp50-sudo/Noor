import 'dart:convert';
import 'pages/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'audio_service.dart';
import 'notifications_service.dart';
import 'widget_bridge.dart';
import 'theme.dart';
import 'state.dart';
import 'splash.dart';
import 'legacy_migration.dart';
import 'login.dart';
import 'shell.dart';
import 'app_scope.dart';

void main() {
  initializeDateFormatting('ar');
  runApp(const NoorApp());
}

class NoorApp extends StatefulWidget {
  const NoorApp({super.key});

  @override
  State<NoorApp> createState() => _NoorAppState();
}

class _NoorAppState extends State<NoorApp> {
  final AppState _state = AppState();
  bool _splashDone = false;

  @override
  void initState() {
    super.initState();
    // Recover the original Capacitor app's data once before loading state, so
    // an in-place update keeps the user's tracker, azkar, tasbih and settings.
    LegacyMigration.registerControl();
    LegacyMigration.run().then((_) => _state.load()).then((_) async {
      if (mounted) setState(() {});
      if (const bool.fromEnvironment('SMOKE')) {
        // CI smoke test only: seed a profile and start recitation so the
        // media session can be checked on the emulator.
        if (_state.profile == null) {
          await _state.saveProfile(UserProfile(
              name: 'سيف', gender: 'male', governorate: kGovernorates.first));
        }
        NoorAudio.instance.play(
            reciterId: 'smoke',
            reciterName: 'مشاري العفاسي',
            serverUrl: 'https://server8.mp3quran.net/afs/',
            surahNum: 2,
            surahName: '');
      }
      // Prayer + daily notifications (Android): schedule on startup.
      final g = _state.profile?.governorate;
      if (g != null) {
        await NoorNotifications.instance.init(_onNotificationRoute);
        // the prayer-time alarm opens this screen from the background
        const MethodChannel('noor/open_adhan').setMethodCallHandler((c) async {
          final p = c.arguments as String?;
          if (p != null && p.isNotEmpty) _onNotificationRoute('/adhan/$p');
        });
        WidgetBridge.push(_state.profile, dark: _state.isDark);
        // Fire and forget — must not block startup.
        NoorNotifications.instance.scheduleAll(g.lat, g.lng);
        final lr = NoorNotifications.instance.pendingLaunchRoute;
        if (lr != null) {
          NoorNotifications.instance.pendingLaunchRoute = null;
          Future.delayed(const Duration(seconds: 2), () => _onNotificationRoute(lr));
        }
      }
    });
  }

  void _onNotificationRoute(String route) {
    if (route.startsWith('/adhan/')) {
      appNavKey.currentState?.push(MaterialPageRoute(
          builder: (_) => AdhanPage(prayer: route.substring(7))));
      return;
    }
    // Map original web routes to shell tabs.
    const tabs = {
      '/': 0,
      '/quran': 1,
      '/azkar': 2,
      '/tasbih': 3,
      '/rankings': 4,
      '/more': 5,
    };
    final tab = tabs[route];
    if (tab != null) _state.tabSwitch.value = tab;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _state,
      builder: (context, _) {
        noorPhotoActive = _state.hasBg;
        return MaterialApp(
          navigatorKey: appNavKey,
          title: 'نور — رفيقك الإسلامي الشامل',
          debugShowCheckedModeBanner: false,
          theme: noorThemeData(transparentScaffold: _state.hasBg),
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(_state.fontScale),
              ),
              // The chosen photo sits under the whole Navigator, so every
              // screen (tabs and pushed pages) shows it. A dark scrim keeps
              // text readable.
              child: Stack(children: [
                if (_state.hasBg)
                  Positioned.fill(
                    child: _state.bgType == 'preset'
                        ? Image.asset(_state.bgPresetAsset!, fit: BoxFit.cover)
                        : Image.memory(
                            base64Decode(_state.bgCustom.split(',').last),
                            fit: BoxFit.cover),
                  ),
                if (_state.hasBg)
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x8C000000), Color(0xB3000000)],
                        ),
                      ),
                    ),
                  ),
                Positioned.fill(child: child ?? const SizedBox.shrink()),
              ]),
            ),
          ),
          home: Stack(
            children: [
              if (!_state.loaded)
                const _LoadingScreen()
              else if (_state.profile == null)
                AppScope(state: _state, child: LoginScreen(state: _state))
              else
                AppScope(state: _state, child: Shell(initialIndex: int.tryParse(Uri.base.queryParameters['tab'] ?? '') ?? 0)),
              if (!_splashDone)
                SplashScreen(onDone: () => setState(() => _splashDone = true)),
            ],
          ),
        );
      },
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(-0.5, -1),
          end: Alignment(0.5, 1),
          colors: [Color(0xFFF8EDD8), Color(0xFFEAD9B5), Color(0xFFF5ECD0)],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [Color(0xFFF5E6CC), Color(0xFFE8D4A8)],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0x80C19A6B), width: 1.5),
                boxShadow: const [
                  BoxShadow(color: Color(0x66C19A6B), blurRadius: 32),
                ],
              ),
              child: Image.asset('assets/images/logo.png'),
            ),
            const SizedBox(height: 16),
            ShaderMask(
              shaderCallback: (r) => const LinearGradient(
                colors: [Color(0xFFE8C98A), Color(0xFFC19A6B), Color(0xFFA07840)],
              ).createShader(r),
              child: const Padding(padding: const EdgeInsets.symmetric(vertical: 18), child: Text('نُور',
                  style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: Colors.white))),
            ),
            const SizedBox(height: 8),
            const SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: Color(0xFFC19A6B),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
