import 'package:flutter/material.dart';

import '../asset_packs.dart';
import '../pack_audio.dart';
import '../theme.dart';

/// The explicit setup step: the Mushaf fonts are required and download here
/// with a button and a progress bar, the audio is optional and can be taken
/// now or later from inside any screen that has it. Nothing downloads behind
/// the person's back before they have seen what it is.
class SetupDownloadScreen extends StatelessWidget {
  final VoidCallback onDone;
  const SetupDownloadScreen({super.key, required this.onDone});

  static const _cream = Color(0xFFF7EFE1);
  static const _ink = Color(0xFF3D2007);
  static const _brown = Color(0xFF6B482B);
  static const _muted = Color(0xFF9B7043);

  @override
  Widget build(BuildContext context) {
    final packs = AssetPacks.instance;
    // Its own Material: this screen is pushed as a whole body, and without a
    // Material ancestor every Text here falls back to the framework's error
    // style, which is yellow and double-underlined.
    return Material(
      color: _cream,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: AnimatedBuilder(
              animation: packs,
              builder: (ctx, _) {
                final fontsState = packs.stateOf('qcf');
                final fontsReady = fontsState == PackState.ready;
                final fontsBusy = fontsState == PackState.downloading ||
                    fontsState == PackState.verifying ||
                    fontsState == PackState.unpacking;
                final canContinue = fontsReady || fontsBusy;
                return Column(children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(24, 18, 24, 4),
                    child: Text('تجهيز نور',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            color: _ink)),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(28, 0, 28, 12),
                    child: Text(
                        'خطوط المصحف لازم تتزّل مرة واحدة. الصوتيات اختيارية، وتقدر تنزّلها في أي وقت من جوّه التطبيق.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 13.5,
                            height: 1.6,
                            color: _muted)),
                  ),
                  Expanded(
                    child: LayoutBuilder(builder: (ctx, c) {
                      return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: c.maxHeight - 16),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                        _PackTile(
                          id: 'qcf',
                          title: 'خطوط المصحف',
                          note: 'لازم',
                          required: true,
                          icon: Icons.menu_book_rounded,
                        ),
                        const SizedBox(height: 12),
                        _PackTile(
                          id: 'audio',
                          title: 'الصوتيات',
                          note: 'اختياري',
                          required: false,
                          icon: Icons.volume_up_rounded,
                        ),
                      ]),
                      ),
                      );
                    }),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                    child: Column(children: [
                      if (!canContinue)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: Text('نزّل خطوط المصحف الأول عشان نكمّل.',
                              style: TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 12.5,
                                  color: _muted)),
                        ),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          onPressed: canContinue ? onDone : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: _brown,
                            disabledBackgroundColor:
                                _brown.withValues(alpha: 0.25),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18)),
                          ),
                          child: Text(
                            fontsBusy && !fontsReady
                                ? 'كمّل، بينزل في الخلفية'
                                : 'يلا نبدأ',
                            style: const TextStyle(
                                fontFamily: 'Tajawal',
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ]);
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// One pack, its size, its state, and the control that moves it.
class _PackTile extends StatelessWidget {
  final String id;
  final String title;
  final String note;
  final bool required;
  final IconData icon;
  const _PackTile({
    required this.id,
    required this.title,
    required this.note,
    required this.required,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final packs = AssetPacks.instance;
    return AnimatedBuilder(
      animation: packs,
      builder: (ctx, _) {
        final pack = packs.packOf(id);
        final total = pack?.bytes ?? 0;
        final state = packs.stateOf(id);
        final have = packs.haveOf(id);
        final pct = total == 0 ? 0.0 : (have / total).clamp(0.0, 1.0);
        final ready = state == PackState.ready;
        final busy = state == PackState.downloading ||
            state == PackState.verifying ||
            state == PackState.unpacking;
        final failed = state == PackState.failed;
        final canRetry = failed && !packs.retryPending;
        final mins = packMinutesText(packs.minutesLeftOf(id));
        const gold = Color(0xFFB08A4F);
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0x336B482B)),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4)),
            ],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                    color: gold.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, size: 21, color: gold),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Text(title,
                          style: const TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: SetupDownloadScreen._ink)),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: required
                              ? gold.withValues(alpha: 0.16)
                              : const Color(0x116B482B),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(note,
                            style: TextStyle(
                                fontFamily: 'Tajawal',
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: required
                                    ? gold
                                    : SetupDownloadScreen._muted)),
                      ),
                    ]),
                    const SizedBox(height: 3),
                    Text(
                      ready
                          ? 'جاهز على الجهاز'
                          : failed
                              ? (canRetry
                                  ? 'النزيل وقف'
                                  : 'بنحاول تاني…')
                              : busy
                                  ? (mins ?? 'بننزّل…')
                                  : '${packMb(total)}',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 12.5,
                          color: SetupDownloadScreen._muted),
                    ),
                  ],
                ),
              ),
              if (ready)
                const Icon(Icons.check_circle_rounded,
                    color: Color(0xFF4C9A62), size: 24)
              else if (busy)
                SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.4, color: gold, value: pct == 0 ? null : pct),
                )
              else if (canRetry || !failed)
                FilledButton(
                  onPressed: () => packs.ensurePack(id),
                  style: FilledButton.styleFrom(
                      backgroundColor: gold,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 10),
                      shape: const StadiumBorder()),
                  child: Text(canRetry ? 'جرّب تاني' : 'نزّل',
                      style: const TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                ),
            ]),
            if (busy) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 6,
                  backgroundColor: gold.withValues(alpha: 0.15),
                  color: gold,
                ),
              ),
            ],
          ]),
        );
      },
    );
  }
}
