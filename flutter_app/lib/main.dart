import 'dart:async';
import 'dart:convert';
import 'pages/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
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

/// Decode the background the app will open with, before anything is drawn.
@visibleForTesting
Future<void> warmBackground() async {
  try {
    final p = await SharedPreferences.getInstance();
    if ((p.getString('app_bg_type') ?? 'none') != 'preset') return;
    final asset =
        'assets/images/bg/${p.getString('app_bg_preset') ?? 'bg1'}.webp';
    final done = Completer<void>();
    const AssetImage('assets/images/bg/bg1.webp')
        .resolve(ImageConfiguration.empty);
    AssetImage(asset).resolve(ImageConfiguration.empty).addListener(
      ImageStreamListener(
        (_, __) {
          if (!done.isCompleted) done.complete();
        },
        onError: (_, __) {
          if (!done.isCompleted) done.complete();
        },
      ),
    );
    final t0 = DateTime.now();
    await done.future.timeout(const Duration(seconds: 2), onTimeout: () {});
    // ignore: avoid_print
    print('BGWARM asset=$asset ready in '
        '${DateTime.now().difference(t0).inMilliseconds}ms');
  } catch (_) {
    // A background that will not decode must never hold the app up.
  }
}

void main() async {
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
  // The chosen photo is decoded before the first frame, so the first screen is
  // whole: it used to paint flat and let the photo fade in over it.
  await warmBackground();
  // The Mushaf fonts download quietly in the background; the audio is
  // optional and waits until it is asked for.
  AssetPacks.instance.init();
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
                Positioned.fill(
                  child: _state.hasBg
                      ? BgGate(
                          asset: _state.bgType == 'preset'
                              ? _state.bgPresetAsset
                              : null,
                          bytes: _state.bgType == 'preset'
                              ? null
                              : base64Decode(_state.bgCustom.split(',').last),
                          scrim: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: noorBgScrimColors(),
                              ),
                            ),
                          ),
                          child: child ?? const SizedBox.shrink(),
                        )
                      : (child ?? const SizedBox.shrink()),
                ),
                // The coach floats over whatever is on screen, tabs and pushed
                // routes alike, and carries its own تخطي.
                const Positioned(
                    left: 0, right: 0, bottom: 0, child: FloatingCoach()),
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


/// The chosen photo under the whole app, decoded before any content is shown.
///
/// Painting the screens first and letting the photo arrive over them made every
/// page jump: a phone recording of settings caught the page on flat green and
/// then the photo fading in. The gate holds the whole screen on the app's own
/// paper colour until the photo is ready, so the first frame a person sees is
/// the finished screen. The photo is also warmed in main() before the first
/// frame, so in normal use that hold is not visible at all.
class BgGate extends StatefulWidget {
  const BgGate({
    super.key,
    this.asset,
    this.bytes,
    required this.scrim,
    required this.child,
  });

  final String? asset;
  final Uint8List? bytes;
  final Widget scrim;
  final Widget child;

  @override
  State<BgGate> createState() => _BgGateState();
}

class _BgGateState extends State<BgGate> {
  bool _ready = false;
  ImageStream? _stream;
  ImageStreamListener? _listener;

  ImageProvider get _provider =>
      widget.asset != null ? AssetImage(widget.asset!) : MemoryImage(widget.bytes!);

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant BgGate old) {
    super.didUpdateWidget(old);
    if (old.asset != widget.asset || old.bytes != widget.bytes) {
      _ready = false;
      _resolve();
    }
  }

  @override
  void dispose() {
    if (_stream != null && _listener != null) {
      _stream!.removeListener(_listener!);
    }
    super.dispose();
  }

  void _resolve() {
    final done = () {
      if (!mounted) return;
      setState(() => _ready = true);
      // ignore: avoid_print
      print('BGREADY the photo is in before the first painted frame');
    };
    final stream = _provider.resolve(ImageConfiguration.empty);
    final listener = ImageStreamListener((_, __) => done(), onError: (_, __) => done());
    stream.addListener(listener);
    _stream = stream;
    _listener = listener;
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      // Nothing of the page is drawn until its photo is there.
      return ColoredBox(color: NoorColors.bgC);
    }
    return Stack(fit: StackFit.expand, children: [
      Image(image: _provider, fit: BoxFit.cover, gaplessPlayback: true),
      widget.scrim,
      widget.child,
    ]);
  }
}
