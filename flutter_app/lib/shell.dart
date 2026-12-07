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
          Container(
        decoration: BoxDecoration(
          color: context.noorCard.withValues(alpha: NoorColors.cardOpacity),
          border: Border(
            top: BorderSide(
                color: context.noorBorder.withValues(alpha: 0.5), width: 1),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                for (var i = 0; i < _items.length; i++)
                  Expanded(child: _navItem(i)),
              ],
            ),
          ),
        ),
          ),
        ],
      ),
    );
  }

  Widget _navItem(int i) {
    final active = _index == i;
    final color =
        active ? NoorColors.primary : context.noorMutedFg;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _index = i),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(6),
            transform:
                active ? (Matrix4.identity()..scale(1.08)) : Matrix4.identity(),
            decoration: BoxDecoration(
              color: active
                  ? NoorColors.primary.withValues(alpha: 0.12)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: NoorIcon(_items[i].$1, size: 22, color: color),
          ),
          const SizedBox(height: 2),
          Text(
            _items[i].$2,
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 10,
              fontWeight: active ? FontWeight.bold : FontWeight.w500,
              color: active ? color : color.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}
