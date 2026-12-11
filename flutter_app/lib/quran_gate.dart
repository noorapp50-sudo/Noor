/// The only surface of the background download: when someone opens the Mushaf
/// before its page fonts have arrived, this says exactly how many minutes are
/// left and disappears by itself when they land. If the download failed it
/// offers a retry instead of looking broken.
import 'package:flutter/material.dart';

import 'asset_packs.dart';
import 'theme.dart';

class QuranGate extends StatelessWidget {
  final Widget child;
  const QuranGate({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final packs = AssetPacks.instance;
    return AnimatedBuilder(
      animation: packs,
      builder: (_, __) {
        if (packs.quranReady) return child;
        final state = packs.stateOf('qcf');
        final mins = packs.minutesLeftOf('qcf');
        final failed = state == PackState.failed;
        // While the automatic retry is still waiting out its backoff the button
        // stays hidden: a tap there would start a second fetch on the same file.
        final canRetry = failed && !packs.retryPending;
        final done = packs.haveOf('qcf');
        final total = 52930433;
        final pct = (done / total).clamp(0.0, 1.0);
        // The gate can be the whole body of the Quran screen, so it has to
        // bring its own Material. Without one, every Text in here falls back
        // to the framework's error style: yellow, double-underlined.
        return Material(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: Directionality(
          textDirection: TextDirection.rtl,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(failed ? Icons.wifi_off_rounded : Icons.download_rounded,
                      size: 46, color: NoorColors.accent),
                  const SizedBox(height: 16),
                  Text(
                    failed
                        ? (canRetry
                            ? 'مش قادرين ننزّل خطوط المصحف'
                            : 'بنحاول ننزّل تاني…')
                        : mins == null
                            ? 'بنحضّر المصحف…'
                            : 'المصحف هيكون جاهز بعد حوالي ${_ar(mins)} ${mins == 1 ? 'دقيقة' : 'دقايق'}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: context.noorFg),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    failed
                        ? (canRetry
                            ? 'اتأكد من الإنترنت وجرّب تاني.'
                            : 'جرّب كمان شوية، وإحنا بنحاول لوحدنا.')
                        : 'بينزل في الخلفية، وتقدر تقرا باقي التطبيق عادي.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 13,
                        height: 1.6,
                        color: context.noorMutedFg),
                  ),
                  const SizedBox(height: 18),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: failed ? null : pct,
                      minHeight: 8,
                      backgroundColor: NoorColors.accent.withValues(alpha: 0.15),
                      color: NoorColors.accent,
                    ),
                  ),
                  if (canRetry) ...[
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: packs.retry,
                      style: FilledButton.styleFrom(
                          backgroundColor: NoorColors.accent,
                          foregroundColor: Colors.white),
                      child: const Text('جرّب تاني',
                          style: TextStyle(fontFamily: 'Tajawal')),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        );
      },
    );
  }
}

String _ar(int n) => n.toString().replaceAllMapped(
    RegExp(r'[0-9]'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)]);
