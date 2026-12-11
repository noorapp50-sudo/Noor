import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import '../pack_audio.dart';
import '../asset_packs.dart';
import '../character.dart';
import '../character_coach.dart';
import '../theme.dart';
import '../ui_kit.dart';
import '../hisn_data.dart';

String _todayKey() {
  final n = DateTime.now();
  return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
}

Color get _gold => kGold;
const _green = Color(0xFF4ADE80);

class _Section {
  final String title, sub;
  final IconData icon;
  final List<int> ids;
  const _Section(this.title, this.sub, this.icon, this.ids);
}

List<int> _range(int a, int b) => [for (var i = a; i <= b; i++) i];

final _sections = <_Section>[
  _Section('الأذكار اليومية', 'صباحك ومساؤك ونومك وبعد صلاتك', Icons.wb_twilight_rounded, [27, 9001, 28, 1, 25]),
  _Section('الصلاة والمسجد', 'من الأذان حتى السلام', Icons.mosque_outlined, [15, 12, 13, 14, ..._range(16, 24), 26, 32, 33]),
  _Section('الطهارة والبيت واللباس', 'الخلاء والوضوء والمنزل والثياب', Icons.home_outlined, [6, 7, 8, 9, 10, 11, 2, 3, 4, 5]),
  _Section('الاستغفار والتسبيح', 'أبواب الذكر والتوبة', Icons.spa_outlined, [129, 130, 131, 107, 132]),
  _Section('الهم والكرب والشدائد', 'للقلب إذا ضاق', Icons.favorite_border_rounded, [34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 82, 122, 123, 126, 128]),
  _Section('الطعام والصيام', 'قبل الأكل وبعده وللصائم', Icons.restaurant_outlined, [..._range(68, 76), 127]),
  _Section('السفر والحج', 'دعاء الراكب والمسافر والمناسك', Icons.flight_takeoff_rounded, [..._range(95, 105), ..._range(115, 121)]),
  _Section('المرض والموت', 'عيادة وتعزية ودعاء للميت', Icons.healing_outlined, [..._range(49, 60), 124]),
  _Section('الأسرة والمجتمع', 'المولود والزواج والسلام والمعروف', Icons.groups_outlined, [47, 48, 79, 80, 81, ..._range(83, 94), 106, ..._range(108, 114), 125, 29, 30, 31]),
  _Section('الطبيعة والأحوال', 'الريح والمطر والهلال والعطاس', Icons.cloud_outlined, [..._range(61, 67), 77, 78]),
];

class AzkarPage extends StatefulWidget {
  const AzkarPage({super.key});
  @override
  State<AzkarPage> createState() => _AzkarPageState();
}

class _AzkarPageState extends State<AzkarPage> {
  HisnCategory? _selected;
  final String _today = _todayKey();
  Map<String, int> _progress = {};
  String _q = '';
  int _open = 0;
  final Map<int, HisnCategory> _byId = {for (final c in kHisnCategories) c.id: c};

  @override
  void initState() {
    super.initState();
    final demoCat = kIsWeb ? int.tryParse(Uri.base.queryParameters['azkarcat'] ?? '') : null; // screenshot helper
    if (demoCat != null && _byId[demoCat] != null) _selected = _byId[demoCat];
    SharedPreferences.getInstance().then((p) {
      final raw = p.getString('noor_azkar_$_today');
      if (raw != null && mounted) {
        setState(() => _progress = (jsonDecode(raw) as Map<String, dynamic>).map((k, v) => MapEntry(k, (v as num).toInt())));
      }
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('noor_azkar_$_today', jsonEncode(_progress));
  }

  int _doneFor(HisnCategory c) {
    final items = kHisnItems[c.id] ?? [];
    var n = 0;
    for (var i = 0; i < items.length; i++) {
      if ((_progress['${c.id}/$i'] ?? 0) >= items[i].count) n++;
    }
    return n;
  }

  double _pct(HisnCategory c) {
    final n = (kHisnItems[c.id] ?? []).length;
    return n == 0 ? 0 : _doneFor(c) / n;
  }

  @override
  Widget build(BuildContext context) {
    if (_selected != null) {
      return _ItemsView(
        key: ValueKey(_selected!.id),
        category: _selected!,
        progress: _progress,
        onTap: (idx, count) {
          final key = '${_selected!.id}/$idx';
          final cur = _progress[key] ?? 0;
          if (cur < count) {
            HapticFeedback.lightImpact();
            if (cur + 1 == count) HapticFeedback.mediumImpact();
            setState(() => _progress[key] = cur + 1);
            _save();
            // The last dhikr of a chapter closes it: the character says so.
            final items = kHisnItems[_selected!.id] ?? const [];
            final finished = items.isNotEmpty &&
                [
                  for (var i = 0; i < items.length; i++)
                    (_progress['${_selected!.id}/$i'] ?? 0) >= items[i].count
                ].every((x) => x);
            if (finished) {
              CharacterController.instance.show(CharacterState.azkarDone);
            }
          }
        },
        onReset: () {
          setState(() => _progress.removeWhere((k, v) => k.startsWith('${_selected!.id}/')));
          _save();
        },
        onBack: () => setState(() => _selected = null),
      );
    }
    final used = <int>{for (final s in _sections) ...s.ids};
    final rest = [for (final c in kHisnCategories) if (!used.contains(c.id)) c.id];
    final secs = [..._sections, if (rest.isNotEmpty) _Section('أدعية متنوعة', 'باقي أبواب حصن المسلم', Icons.auto_awesome_outlined, rest)];
    final q = _q.trim();
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 40, 18, 110),
      children: [
        CharacterLine(title: 'الأذكار'),
         Text('الأذكار', style: TextStyle(fontFamily: 'NoorTitle', fontSize: 34, height: 1.5, fontWeight: FontWeight.bold, color: _gold)),
        Text('من حصن المسلم، وتتجدد كل يوم تلقائيًا', style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, color: context.noorMutedFg)),
        const SizedBox(height: 14),
        TextField(
          onChanged: (v) {
            setState(() => _q = v);
            final q = v.trim();
            final hit = kHisnCategories.any((c) => c.title.contains(q));
            if (q.isNotEmpty && !hit) {
              CharacterController.instance.show(CharacterState.emptyScreen);
            } else {
              CharacterController.instance.rest();
            }
          },
          style: const TextStyle(fontFamily: 'Tajawal'),
          decoration: InputDecoration(
            hintText: 'ابحث في الأذكار والأدعية',
            hintStyle: TextStyle(fontFamily: 'Tajawal', color: context.noorMutedFg),
            prefixIcon:  Icon(Icons.search_rounded, color: _gold),
            filled: true,
            fillColor: context.noorCard,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: _gold.withValues(alpha: 0.2))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: _gold.withValues(alpha: 0.2))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide:  BorderSide(color: _gold)),
          ),
        ),
        const SizedBox(height: 16),
        if (q.isNotEmpty) ..._searchResults(q) else ...[
          _dailyRow(),
          const SizedBox(height: 18),
          for (var i = 0; i < secs.length; i++) ...[
            _sectionCard(i, secs[i]),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }

  List<Widget> _searchResults(String q) {
    final res = kHisnCategories.where((c) => c.title.contains(q)).toList();
    if (res.isEmpty) {
      return [Padding(padding: const EdgeInsets.only(top: 40), child: Center(child: Text('لا توجد نتائج', style: TextStyle(fontFamily: 'Tajawal', color: context.noorMutedFg))))];
    }
    return [for (final c in res) _catTile(c)];
  }

  Widget _dailyRow() {
    final cards = [(27, Icons.light_mode_outlined, 'الصباح'), (9001, Icons.dark_mode_outlined, 'المساء'), (28, Icons.bedtime_outlined, 'النوم'), (25, Icons.mosque_outlined, 'بعد الصلاة')];
    return SizedBox(
      height: 142,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: cards.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final c = _byId[cards[i].$1]!;
          final pct = _pct(c);
          return GestureDetector(
            onTap: () => setState(() => _selected = c),
            child: Container(
              width: 118,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                color: context.isDark ? null : context.noorCard,
                gradient: context.isDark
                    ? LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [_gold.withValues(alpha: 0.22), context.noorCard])
                    : null,
                border: Border.all(color: pct >= 1 ? _green.withValues(alpha: 0.6) : _gold.withValues(alpha: 0.28)),
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                SizedBox(
                  width: 62,
                  height: 62,
                  child: CustomPaint(
                    painter: _Ring(pct, pct >= 1 ? _green : _gold, 5),
                    child: Center(child: Icon(pct >= 1 ? Icons.check_rounded : cards[i].$2, color: pct >= 1 ? _green : _gold, size: 26)),
                  ),
                ),
                Text(cards[i].$3, style: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 15)),
                Text('${arNum(_doneFor(c))} من ${arNum((kHisnItems[c.id] ?? []).length)}', style: TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: context.noorMutedFg)),
              ]),
            ),
          );
        },
      ),
    );
  }

  Widget _sectionCard(int i, _Section s) {
    final cats = [for (final id in s.ids) if (_byId[id] != null) _byId[id]!];
    final open = _open == i;
    final done = cats.where((c) => _pct(c) >= 1).length;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: context.noorCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _gold.withValues(alpha: open ? 0.4 : 0.14)),
      ),
      child: Column(children: [
        InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => setState(() => _open = open ? -1 : i),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: _gold.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(16)),
                child: Icon(s.icon, color: _gold, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.title, style: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 16)),
                  Text('${s.sub}  •  ${arNum(done)} من ${arNum(cats.length)} باب', style: TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: context.noorMutedFg)),
                ]),
              ),
              if (done > 0)
                Container(
                  margin: const EdgeInsetsDirectional.only(end: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: _green.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(99)),
                  child: Text('${arNum(done)} ✓', style:  TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: _green)),
                ),
              AnimatedRotation(turns: open ? 0.5 : 0, duration: const Duration(milliseconds: 250), child: Icon(Icons.keyboard_arrow_down_rounded, color: context.noorMutedFg)),
            ]),
          ),
        ),
        if (open)
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: Column(children: [for (final c in cats) _catTile(c)]),
          ),
      ]),
    );
  }

  Widget _catTile(HisnCategory c) {
    final n = (kHisnItems[c.id] ?? []).length;
    final pct = _pct(c);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => setState(() => _selected = c),
      child: Container(
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: _gold.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          SizedBox(
            width: 30,
            height: 30,
            child: CustomPaint(
              painter: _Ring(pct, pct >= 1 ? _green : _gold, 3),
              child: Center(child: Text(arNum(n), style: TextStyle(fontFamily: 'NoorDisplay', fontSize: 11, color: context.noorMutedFg))),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(c.title, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 14, fontWeight: FontWeight.w500))),
          Icon(Icons.chevron_right_rounded, color: context.noorMutedFg),
        ]),
      ),
    );
  }
}

class _Ring extends CustomPainter {
  final double v;
  final Color c;
  final double w;
  _Ring(this.v, this.c, this.w);
  @override
  void paint(Canvas canvas, Size s) {
    final r = Rect.fromLTWH(w / 2, w / 2, s.width - w, s.height - w);
    canvas.drawArc(r, 0, 2 * math.pi, false, Paint()..style = PaintingStyle.stroke..strokeWidth = w..color = c.withValues(alpha: 0.16));
    if (v > 0) canvas.drawArc(r, -math.pi / 2, 2 * math.pi * v.clamp(0, 1), false, Paint()..style = PaintingStyle.stroke..strokeWidth = w..strokeCap = StrokeCap.round..color = c);
  }

  @override
  bool shouldRepaint(_Ring o) => o.v != v || o.c != c;
}

class _ItemsView extends StatelessWidget {
  final HisnCategory category;
  final Map<String, int> progress;
  final void Function(int idx, int count) onTap;
  final VoidCallback onReset;
  final VoidCallback onBack;
  const _ItemsView({super.key, required this.category, required this.progress, required this.onTap, required this.onReset, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final items = kHisnItems[category.id] ?? [];
    var totalDone = 0;
    for (var i = 0; i < items.length; i++) {
      if ((progress['${category.id}/$i'] ?? 0) >= items[i].count) totalDone++;
    }
    final allDone = items.isNotEmpty && totalDone == items.length;
    final pct = items.isEmpty ? 0.0 : totalDone / items.length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 110),
      children: [
        CharacterLine(title: 'الأذكار'),
        Row(children: [
          GestureDetector(
            onTap: onBack,
            child: Container(
              width: 42,
              height: 42,
              decoration:  BoxDecoration(color: NoorColors.card.withValues(alpha: 0.9), shape: BoxShape.circle),
              child:  Icon(Icons.arrow_forward_rounded, color: _gold, size: 22),
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: onReset,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(color:  NoorColors.card.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(99)),
              child:  Row(children: [
                Icon(Icons.refresh_rounded, color: _gold, size: 18),
                SizedBox(width: 6),
                Text('إعادة', style: TextStyle(fontFamily: 'Tajawal', color: _gold, fontSize: 13)),
              ]),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient:  LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: NoorColors.surfaceGradient),
            border: Border.all(color: _gold.withValues(alpha: 0.4)),
          ),
          child: Row(children: [
            SizedBox(
              width: 68,
              height: 68,
              child: CustomPaint(
                painter: _Ring(pct, allDone ? _green : _gold, 6),
                child: Center(child: allDone ?  Icon(Icons.check_rounded, color: _green, size: 30) : Text('${arNum(totalDone)}/${arNum(items.length)}', style:  TextStyle(fontFamily: 'NoorDisplay', fontSize: 15, color: NoorColors.fg))),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(category.title, style:  TextStyle(fontFamily: 'NoorTitle', fontSize: 22, fontWeight: FontWeight.bold, color: _gold, height: 1.4)),
                Text(allDone ? 'أتممتها، تقبّل الله منك' : 'اضغط على الدائرة مع كل مرة', style:  TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, color: NoorColors.accentSoft)),
                Text('المصدر: حصن المسلم، سعيد بن علي القحطاني', style:  TextStyle(fontFamily: 'Tajawal', fontSize: 11, color: NoorColors.accent)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        for (var idx = 0; idx < items.length; idx++) _card(context, items[idx], idx),
      ],
    );
  }

  Widget _card(BuildContext context, HisnItem item, int idx) {
    final cur = progress['${category.id}/$idx'] ?? 0;
    final done = cur >= item.count;
    final single = item.count == 1;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(
        color: context.noorCard,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: done ? _green.withValues(alpha: 0.5) : _gold.withValues(alpha: 0.18), width: 1.4),
      ),
      child: Column(children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(color: _gold.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(99)),
            child: Text(arNum(idx + 1), style:  TextStyle(fontFamily: 'NoorDisplay', fontSize: 13, color: _gold)),
          ),
          const Spacer(),
          if (!single) Text('${arNum(item.count)} مرات', style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: context.noorMutedFg)),
        ]),
        const SizedBox(height: 12),
        Text(item.text, textAlign: TextAlign.center, style: TextStyle(fontFamily: 'AmiriQuran', fontSize: 20, height: 2.0, color: context.noorFg.withValues(alpha: done ? 0.55 : 1))),
        _DuaAudio(clip: '${category.id}_${(idx + 1).toString().padLeft(2, '0')}'),
        const SizedBox(height: 14),
        GestureDetector(
          onTap: done ? null : () => onTap(idx, item.count),
          child: SizedBox(
            width: 84,
            height: 84,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: (cur / item.count).clamp(0.0, 1.0)),
              duration: const Duration(milliseconds: 250),
              builder: (_, v, __) => CustomPaint(
                painter: _Ring(v, done ? _green : _gold, 6),
                child: Center(
                  child: Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: done ? null :  LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [NoorColors.accentSoft, NoorColors.accent]),
                      color: done ? _green : null,
                    ),
                    child: Center(
                      child: done
                          ?  Icon(Icons.check_rounded, color: NoorColors.bg, size: 30)
                          : Text(arNum(item.count - cur), style: TextStyle(fontFamily: 'NoorDisplay', fontSize: 24, color: NoorColors.onAccent)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(done ? 'مكتمل' : (single ? 'اضغط عند القراءة' : 'المتبقي ${arNum(item.count - cur)} من ${arNum(item.count)}'),
            style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: done ? _green : context.noorMutedFg)),
      ]),
    );
  }
}


/// Plays a recorded reading of one dua when a clip exists (assets/audio/duas/CAT_NN.m4a).
class _DuaAudio extends StatefulWidget {
  final String clip;
  const _DuaAudio({required this.clip});
  @override
  State<_DuaAudio> createState() => _DuaAudioState();
}

class _DuaAudioState extends State<_DuaAudio> {
  AudioPlayer? _player;
  bool _has = false;
  bool _playing = false;

  String get _key => 'audio/duas/${widget.clip}.m4a';

  @override
  void initState() {
    super.initState();
    // The clip lives in the downloaded audio pack, not in the APK.
    final f = AssetPacks.instance.fileFor(_key);
    if (f != null) setState(() => _has = true);
  }

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    final p = _player ??= AudioPlayer()
      ..onPlayerComplete.listen((_) {
        if (mounted) setState(() => _playing = false);
      });
    if (_playing) {
      await p.stop();
      setState(() => _playing = false);
    } else {
      setState(() => _playing = true);
      final f = AssetPacks.instance.fileFor(_key);
      if (f == null) return;
      await p.play(DeviceFileSource(f.path));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilds when the pack lands, and offers it when it is not here yet: a
    // button that silently disappears reads as a screen with no audio.
    return AnimatedBuilder(
      animation: AssetPacks.instance,
      builder: (ctx, _) {
        final ready = AssetPacks.instance.stateOf('audio') == PackState.ready;
        if (!ready) {
          return const Padding(
              padding: EdgeInsets.only(top: 10),
              child: AudioPackButton(compact: true));
        }
        if (!_has && AssetPacks.instance.fileFor(_key) != null) _has = true;
        if (!_has) return const SizedBox.shrink();
        return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: TextButton.icon(
        onPressed: _toggle,
        icon: Icon(_playing ? Icons.stop_rounded : Icons.volume_up_rounded, color: _gold, size: 20),
        label: Text(_playing ? 'إيقاف' : 'استمع', style:  TextStyle(fontFamily: 'Tajawal', color: _gold, fontWeight: FontWeight.bold)),
      ),
        );
      },
    );
  }
}
