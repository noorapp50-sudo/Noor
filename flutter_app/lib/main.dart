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
import 'asset_packs.dart';
import 'character_coach.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Draw behind the system bars: without this the app stopped short of the
  // navigation bar and left a black band under the content.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  initializeDateFormatting('ar');
  // The Mushaf fonts and the audio download quietly in the background.
  AssetPacks.instance.init();
  runApp(const NoorApp());
}

/// How many routes are on the app's navigator. One means the shell is on top,
/// which draws the coach in its own band; more means a pushed route covers
/// that band, and the floating copy takes over.
final ValueNotifier<int> routeDepth = ValueNotifier<int>(1);

class _RouteDepthObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute == null) {
      routeDepth.value = 1;
    } else if (route is! PopupRoute) {
      routeDepth.value = routeDepth.value + 1;
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is! PopupRoute && routeDepth.value > 1) {
      routeDepth.value = routeDepth.value - 1;
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is! PopupRoute && routeDepth.value > 1) {
      routeDepth.value = routeDepth.value - 1;
    }
  }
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
      if ( bool.fromEnvironment('SMOKE')) {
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
         MethodChannel('noor/open_adhan').setMethodCallHandler((c) async {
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
          navigatorObservers: [_RouteDepthObserver()],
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
          // AppScope sits above the Navigator, not inside home. Pushed routes
          // are siblings of home, so anything they build that asks for the
          // state (ShellChild does) used to get nothing and paint a gray
          // screen: that is why every feature routed through it was dead.
          builder: (context, child) => AppScope(
            state: _state,
            child: Directionality(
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
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: noorBgScrimColors(),
                        ),
                      ),
                    ),
                  ),
                Positioned.fill(child: child ?? const SizedBox.shrink()),
                // The shell draws the coach in its own band above the bottom
                // bar. This floating copy is for the routes pushed over the
                // shell, which cover that band.
                Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: IgnorePointer(
                      ignoring: false,
                      child: ValueListenableBuilder<int>(
                        valueListenable: routeDepth,
                        builder: (_, depth, __) => depth > 1
                            ? const FloatingCoach()
                            : const SizedBox.shrink(),
                      ),
                    )),
              ]),
            ),
          ),
          ),
          home: Stack(
            children: [
              if (!_state.loaded)
                 _LoadingScreen()
              else if (_state.profile == null)
                LoginScreen(state: _state)
              else
                Shell(initialIndex: int.tryParse(Uri.base.queryParameters['tab'] ?? '') ?? 0),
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
      decoration:  BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(-0.5, -1),
          end: Alignment(0.5, 1),
          colors: [NoorColors.fg, NoorColors.mutedFg, NoorColors.fg],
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
                gradient:  LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [NoorColors.fg, NoorColors.accentSoft],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color:  NoorColors.accent.withValues(alpha: 0.5), width: 1.5),
                boxShadow:  [
                  BoxShadow(color: NoorColors.accent.withValues(alpha: 0.4), blurRadius: 32),
                ],
              ),
              child: Image.asset('assets/images/logo.webp'),
            ),
            const SizedBox(height: 16),
            ShaderMask(
              shaderCallback: (r) =>  LinearGradient(
                colors: [NoorColors.accentSoft, NoorColors.accent, NoorColors.accentDeep],
              ).createShader(r),
              child:  Padding(padding: const EdgeInsets.symmetric(vertical: 18), child: Text('نُور',
                  style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: Colors.white))),
            ),
            const SizedBox(height: 8),
             SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: NoorColors.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
