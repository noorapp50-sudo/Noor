import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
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
import 'character_coach.dart';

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
    final stack = IndexedStack(index: _index, children: pages);
    // The coach keeps a band of its own between the page and the bottom bar,
    // so it never sits on the page's rows. Pushed routes cover this band; the
    // floating copy in main.dart takes over there.
    final body = Column(children: [
      Expanded(
        child: hasBg
            ? SafeArea(bottom: false, child: stack)
            : NoorPatternBackground(
                child: SafeArea(bottom: false, child: stack),
              ),
      ),
      const FloatingCoach(inFlow: true),
    ]);
    return Scaffold(
      extendBody: true,
      backgroundColor: hasBg ? Colors.transparent : null,
      body: body,
      bottomNavigationBar: NoorBottomBar(
        index: _index,
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }
}

/// The floating bar on its own. It lives outside the shell so the pushed pages
/// the original keeps inside its shell (settings and ranking are shell routes
/// there, not full screens) can carry the same bar instead of hiding it.
class NoorBottomBar extends StatelessWidget {
  /// Which tab is lit. -1 lights none, which is what the original does on
  /// settings, where the path matches no tab.
  final int index;
  final ValueChanged<int>? onTap;
  const NoorBottomBar({super.key, this.index = -1, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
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
              border: Border.all(
                  color: NoorColors.primary.withValues(alpha: 0.28), width: 1),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 24,
                    offset: const Offset(0, 10)),
                BoxShadow(
                    color: NoorColors.primary.withValues(alpha: 0.08),
                    blurRadius: 18),
              ],
            ),
            child: Row(children: [
              for (var i = 0; i < _ShellState._items.length; i++)
                Expanded(child: _barItem(context, i)),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _barItem(BuildContext context, int i) {
    final active = index == i;
    final gold = NoorColors.primary;
    final muted = context.noorMutedFg;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap == null ? null : () => onTap!(i),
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
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        NoorColors.accentSoft,
                        gold,
                        NoorColors.accentDeep
                      ])
                  : null,
              boxShadow: active
                  ? [
                      BoxShadow(
                          color: gold.withValues(alpha: 0.45),
                          blurRadius: 14,
                          offset: const Offset(0, 3))
                    ]
                  : null,
            ),
            child: Center(
              child: NoorIcon(_ShellState._items[i].$1,
                  size: active ? 22 : 21,
                  color: active ? NoorColors.onAccent : muted),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            _ShellState._items[i].$2,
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

/// A page pushed on top of the shell that keeps the bar, the way the original
/// routes settings and ranking inside its AppShell. Tapping a tab returns to
/// the shell and switches it, instead of stacking a second copy of a tab.
class ShellChild extends StatelessWidget {
  final Widget page;
  const ShellChild({super.key, required this.page});

  @override
  Widget build(BuildContext context) {
    final hasBg = AppScope.of(context).hasBg;
    final body = SafeArea(bottom: false, child: page);
    return Scaffold(
      extendBody: true,
      backgroundColor: hasBg ? Colors.transparent : null,
      body: hasBg ? body : NoorPatternBackground(child: body),
      bottomNavigationBar: NoorBottomBar(onTap: (i) {
        AppScope.of(context).tabSwitch.value = i;
        Navigator.of(context).popUntil((r) => r.isFirst);
      }),
    );
  }
}
