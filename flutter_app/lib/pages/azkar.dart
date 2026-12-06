import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme.dart';
import '../hisn_data.dart';

String _todayKey() {
  final n = DateTime.now();
  return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
}

/// Azkar — port of Azkar.tsx: categories grid + tap-to-count items.
class AzkarPage extends StatefulWidget {
  const AzkarPage({super.key});

  @override
  State<AzkarPage> createState() => _AzkarPageState();
}

class _AzkarPageState extends State<AzkarPage> {
  HisnCategory? _selected;
  final String _today = _todayKey();
  Map<String, int> _progress = {}; // 'catId/itemId' -> done count

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final raw = p.getString('noor_azkar_$_today');
      if (raw != null && mounted) {
        setState(() => _progress =
            (jsonDecode(raw) as Map<String, dynamic>).map((k, v) => MapEntry(k, v as int)));
      }
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('noor_azkar_$_today', jsonEncode(_progress));
  }

  int _doneFor(HisnCategory c) {
    final items = kHisnItems[c.id] ?? [];
    return items.where((z) {
      final idx = items.indexOf(z);
      return (_progress['${c.id}/$idx'] ?? 0) >= z.count;
    }).length;
  }

  @override
  Widget build(BuildContext context) {
    if (_selected != null) {
      return _ItemsView(
        category: _selected!,
        progress: _progress,
        onTap: (idx, count) {
          final key = '${_selected!.id}/$idx';
          final cur = _progress[key] ?? 0;
          if (cur < count) {
            setState(() => _progress[key] = cur + 1);
            _save();
          }
        },
        onReset: () {
          setState(() {
            _progress.removeWhere((k, v) => k.startsWith('${_selected!.id}/'));
          });
          _save();
        },
        onBack: () => setState(() => _selected = null),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _star(14),
            const SizedBox(width: 8),
            const Text('الأذكار والأدعية',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 24,
                    fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            _star(14),
          ],
        ),
        const SizedBox(height: 2),
        Text('من حصن المسلم — تتجدد الأذكار تلقائياً كل يوم',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 11,
                color: context.noorMutedFg)),
        const SizedBox(height: 20),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.15),
          itemCount: kHisnCategories.length,
          itemBuilder: (_, i) {
            final cat = kHisnCategories[i];
            final items = kHisnItems[cat.id] ?? [];
            final done = _doneFor(cat);
            final allDone = items.isNotEmpty && done == items.length;
            final hasDone = done > 0 && !allDone;
            final pct = items.isEmpty ? 0.0 : done / items.length;
            return GestureDetector(
              onTap: () => setState(() => _selected = cat),
              child: Container(
                decoration: BoxDecoration(
                  color: context.noorCard.withValues(alpha: NoorColors.cardOpacity),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    width: 1.5,
                    color: allDone
                        ? const Color(0x6622C55E)
                        : hasDone
                            ? const Color(0x8CC19A6B)
                            : const Color(0x2EC19A6B),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    Container(
                      height: 2,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: allDone
                              ? const [Color(0xFF22C55E), Color(0xFF16A34A)]
                              : const [
                                  Color(0xFFC19A6B),
                                  Color(0xFFE8C99A),
                                  Color(0xFFC19A6B)
                                ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: Stack(
                        children: [
                          // Watermark star
                          Positioned(
                            bottom: -18,
                            left: -18,
                            child: Opacity(
                                opacity: 0.055,
                                child: _star(90, filled: true)),
                          ),
                          if (allDone)
                            Positioned(
                              top: 12,
                              left: 12,
                              child: Container(
                                width: 20,
                                height: 20,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF22C55E),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                        color: Color(0x8022C55E), blurRadius: 6)
                                  ],
                                ),
                                child: const Icon(Icons.check,
                                    size: 12, color: Colors.white),
                              ),
                            ),
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _ornaDivider(),
                                  const SizedBox(height: 4),
                                  Text(cat.title,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontFamily: 'Tajawal',
                                        fontWeight: FontWeight.bold,
                                        fontSize: cat.title.length > 16
                                            ? 11
                                            : cat.title.length > 11
                                                ? 12
                                                : 13.6,
                                        height: 1.5,
                                        color: context.noorFg,
                                      )),
                                  const SizedBox(height: 6),
                                  if (items.isNotEmpty)
                                    Text(
                                      allDone ? 'مكتمل' : '${items.length} ذكر',
                                      style: TextStyle(
                                        fontFamily: 'Tajawal',
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: allDone
                                            ? const Color(0xFF22C55E)
                                            : const Color(0xBFC19A6B),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      height: 4,
                      color: const Color(0x14C19A6B),
                      alignment: Alignment.centerRight,
                      child: FractionallySizedBox(
                        widthFactor: pct,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: allDone
                                  ? const [Color(0xFF22C55E), Color(0xFF16A34A)]
                                  : const [Color(0xFFC19A6B), Color(0xFFE8C99A)],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  static Widget _star(double size, {bool filled = false}) => CustomPaint(
        size: Size(size, size),
        painter: _StarPainter(color: NoorColors.primary, filled: filled),
      );

  static Widget _ornaDivider() => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(width: 20, height: 1, color: const Color(0x59C19A6B)),
          const SizedBox(width: 4),
          _star(8),
          const SizedBox(width: 4),
          Container(width: 20, height: 1, color: const Color(0x59C19A6B)),
        ],
      );
}

class _StarPainter extends CustomPainter {
  final Color color;
  final bool filled;
  _StarPainter({required this.color, this.filled = false});

  @override
  void paint(Canvas canvas, Size size) {
    // 8-point star: two overlapping star polygons (original used a 5-point
    // star polygon; for the watermark it used two rotated copies)
    final paint = Paint()..color = color;
    final path = Path();
    final cx = size.width / 2, cy = size.height / 2;
    final pts = <Offset>[];
    // 5-point star polygon from the original SVG (viewBox 0 0 20 20)
    const src = [
      [10, 1], [12, 7], [19, 7], [13.5, 11], [15.5, 18],
      [10, 14], [4.5, 18], [6.5, 11], [1, 7], [8, 7]
    ];
    for (var i = 0; i < src.length; i++) {
      final x = src[i][0] / 20 * size.width;
      final y = src[i][1] / 20 * size.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    if (filled) {
      canvas.drawPath(path, paint);
      // second copy rotated 22.5 degrees
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(0.3927);
      canvas.translate(-cx, -cy);
      canvas.drawPath(path, paint);
      canvas.restore();
      // rings
      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.015
        ..color = color;
      canvas.drawCircle(Offset(cx, cy), size.width * 0.15, ring);
      canvas.drawCircle(
          Offset(cx, cy),
          size.width * 0.22,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = size.width * 0.006
            ..color = color);
    } else {
      paint.color = color.withValues(alpha: 0.6);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ItemsView extends StatelessWidget {
  final HisnCategory category;
  final Map<String, int> progress;
  final void Function(int idx, int count) onTap;
  final VoidCallback onReset;
  final VoidCallback onBack;
  const _ItemsView({
    required this.category,
    required this.progress,
    required this.onTap,
    required this.onReset,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final items = kHisnItems[category.id] ?? [];
    final totalDone = items.where((z) {
      final idx = items.indexOf(z);
      return (progress['${category.id}/$idx'] ?? 0) >= z.count;
    }).length;
    final allDone = items.isNotEmpty && totalDone == items.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            GestureDetector(
              onTap: onBack,
              child: Row(
                children: [
                  Icon(Icons.chevron_right, color: context.noorMutedFg),
                  Text('الأقسام',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 14,
                          color: context.noorMutedFg)),
                ],
              ),
            ),
            GestureDetector(
              onTap: onReset,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.secondary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.rotate_left,
                    size: 16, color: NoorColors.primary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(category.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 20,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        if (items.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: context.noorCard.withValues(alpha: NoorColors.cardOpacity),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0x33C19A6B)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 128,
                      height: 8,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: items.isEmpty ? 0 : totalDone / items.length,
                          backgroundColor:
                              Theme.of(context).colorScheme.secondary,
                          valueColor: const AlwaysStoppedAnimation(
                              NoorColors.primary),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('$totalDone/${items.length}',
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 14,
                            color: context.noorMutedFg)),
                  ],
                ),
                if (allDone)
                  const Row(
                    children: [
                      Icon(Icons.check, size: 16, color: Color(0xFF16A34A)),
                      Text('أحسنت!',
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF16A34A))),
                    ],
                  ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        for (var idx = 0; idx < items.length; idx++)
          _itemCard(context, items[idx], idx),
      ],
    );
  }

  Widget _itemCard(BuildContext context, HisnItem item, int idx) {
    final cur = progress['${category.id}/$idx'] ?? 0;
    final isDone = cur >= item.count;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.noorCard.withValues(alpha: NoorColors.cardOpacity),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDone
                ? const Color(0x6622C55E)
                : const Color(0x40C19A6B),
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            _AzkarPageState._ornaDivider(),
            Text(item.text,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 18,
                    height: 2,
                    color: context.noorFg)),
            _AzkarPageState._ornaDivider(),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                isDone
                    ? const Text('✓ مكتمل',
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF16A34A)))
                    : Text.rich(TextSpan(children: [
                        const TextSpan(text: 'متبقي: '),
                        TextSpan(
                            text: '${item.count - cur}',
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        TextSpan(text: ' / ${item.count}'),
                      ]),
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 14,
                            color: context.noorMutedFg)),
                GestureDetector(
                  onTap: isDone ? null : () => onTap(idx, item.count),
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDone ? const Color(0xFF22C55E) : null,
                      gradient: isDone
                          ? null
                          : const LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: [Color(0xFFC19A6B), Color(0xFFA07A4A)],
                            ),
                      boxShadow: [
                        BoxShadow(
                          color: isDone
                              ? const Color(0x4D22C55E)
                              : const Color(0x66C19A6B),
                          blurRadius: 15,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: isDone
                          ? const Icon(Icons.check,
                              size: 28, color: Colors.white)
                          : Text('${item.count - cur}',
                              style: const TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: (cur / item.count).clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: Theme.of(context).colorScheme.secondary,
                valueColor: AlwaysStoppedAnimation(
                    isDone ? const Color(0xFF22C55E) : NoorColors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
