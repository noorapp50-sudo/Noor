import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'guard_bridge.dart';
import 'theme.dart';
import 'icons.dart';
import 'app_scope.dart';
import 'pages/home.dart';
import 'pages/quran.dart';
import 'pages/azkar.dart';
import 'pages/tasbih.dart';
import 'pages/rankings.dart';
import 'audio_service.dart';
import 'now_playing.dart';
import 'pages/adhan.dart';
import 'mini_player.dart';
import 'pages/more.dart';

/// App shell with the 6-tab bottom nav — 1:1 port of BottomNav.tsx.
class Shell extends StatefulWidget {
  final int initialIndex;
  const Shell({super.key, this.initialIndex = 0});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  late int _index = widget.initialIndex;

  @override
  void initState() {
    super.initState();
    // Screenshot/demo helper: ?miniplayer=1 seeds a fake playing state.
    if (kIsWeb && Uri.base.queryParameters['miniplayer'] == '1') {
      NoorAudio.instance.seedDemo();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppScope.of(context).tabSwitch.addListener(_onTabSwitch);
      maybeShowGlobalDisclosure(context);
      if (kIsWeb && Uri.base.queryParameters['adhan'] == '1') {
        Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => const AdhanPage(prayer: 'Maghrib')));
      }
      if (kIsWeb && Uri.base.queryParameters['fullplayer'] == '1') {
        NoorAudio.instance.seedDemo();
        Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => const NowPlayingPage()));
      }
    });
  }

  void _onTabSwitch() {
    final v = AppScope.of(context).tabSwitch.value;
    if (v >= 0 && v != _index && mounted) {
      setState(() => _index = v);
      AppScope.of(context).tabSwitch.value = -1;
    }
  }

  static const _items = [
    (NoorIcons.navHome, 'الرئيسية'),
    (NoorIcons.navQuran, 'القرآن'),
    (NoorIcons.navAzkar, 'الأذكار'),
    (NoorIcons.navTasbih, 'التسبيح'),
    (NoorIcons.navRanking, 'إحصائياتي'),
    (NoorIcons.navMore, 'المزيد'),
  ];

  static const _titles = [
    'الرئيسية',
    'القرآن الكريم',
    'الأذكار',
    'التسبيح',
    'إحصائياتي',
    'المزيد',
  ];

  @override
  Widget build(BuildContext context) {
    final pages = [
      const HomePage(),
      const QuranPage(),
      const AzkarPage(),
      const TasbihPage(),
      const RankingsPage(),
      const MorePage(),
    ];
    final hasBg = AppScope.of(context).hasBg;
    return Scaffold(
      extendBody: true,
      backgroundColor: hasBg ? Colors.transparent : null,
      body: hasBg
          ? SafeArea(
              bottom: false,
              child: IndexedStack(index: _index, children: pages))
          : NoorPatternBackground(
              child: SafeArea(
                bottom: false,
                child: IndexedStack(index: _index, children: pages),
              ),
            ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MiniPlayerBar(),
          SafeArea(
            top: false,
            child: Container(
              margin: const EdgeInsets.fromLTRB(12, 6, 12, 10),
              height: 68,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [context.noorCard, NoorColors.bgB],
                ),
                border: Border.all(color: NoorColors.primary.withValues(alpha: 0.28), width: 1),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 24, offset: const Offset(0, 10)),
                  BoxShadow(color: NoorColors.primary.withValues(alpha: 0.08), blurRadius: 18),
                ],
              ),
              child: Row(children: [
                for (var i = 0; i < _items.length; i++) Expanded(child: _navItem(i)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navItem(int i) {
    final active = _index == i;
    final gold = NoorColors.primary;
    final muted = context.noorMutedFg;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _index = i),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            width: active ? 46 : 36,
            height: active ? 36 : 30,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: active
                  ? LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [NoorColors.accentSoft, gold, NoorColors.accentDeep])
                  : null,
              boxShadow: active ? [BoxShadow(color: gold.withValues(alpha: 0.45), blurRadius: 14, offset: const Offset(0, 3))] : null,
            ),
            child: Center(
              child: NoorIcon(_items[i].$1, size: active ? 22 : 21, color: active ? NoorColors.onAccent : muted),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            _items[i].$2,
            maxLines: 1,
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 10,
              fontWeight: active ? FontWeight.bold : FontWeight.w500,
              color: active ? NoorColors.accentSoft : muted.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}
