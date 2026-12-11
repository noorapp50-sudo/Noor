# Mushaf printed-page layout (approved by Seif: "نضيفه طبعا")

Goal: lay each of the 604 pages out on the printed line breaks and stretch every
line flush to both edges, except the lines the printed page does not stretch.

## Data
Generate `assets/data/mushaf_layout.json` from `assets/data/mushaf_qcf.json`
(which already carries per-line word order, line numbers and isEnd flags):
  { "<page>": [ [lineNo, [[wordId, isEnd], ...], stretch01], ... ] }
- wordId = surah*1000 + ayah
- stretch = 1 for an ordinary line, 0 for a surah header line, a basmala line,
  and the last line of a surah block (the printed page leaves those short and
  centred).
- Measured size of this shape: 870,654 B raw / 69,100 B gzipped. Bundled in the
  APK, next to mushaf_qcf.json (1,388,786 B).

## Finding before starting (read this first)
`_line` already ends in `Row(mainAxisAlignment: MainAxisAlignment.spaceBetween)`
and the Column gives each line a tight `SizedBox(width: w)`, so the ordinary
15-line pages ARE already stretched flush: pages 3, 4, 300 and 604 render edge to
edge. The centred lines are the `short` branch of `_line`, which covers pages 1-2
and any line whose natural width is under 80% of the frame.
So the real work is narrower than "stretch everything":
- Page 1 (Al-Fatiha) is centred on the printed page too. Check the printed page
  before changing it; do not stretch it just to make it uniform.
- Page 2 and any short line on a normal page: compare against the printed page
  and stretch only where the printed page stretches.
- The line-break data the parent approved bundling is the same information that
  is already inside `assets/data/mushaf_qcf.json` (that is where the 870,654
  bytes were measured from). Do not add a redundant second file without telling
  the parent that the first one already carries it.

## Rendering (`lib/pages/mushaf.dart`, `_MushafPage`)
- Base font size: the largest size at which the widest line of the page fits the
  frame width (that is `_fit` today). Keep it.
- Stretch lines: a Row with `mainAxisSize: MainAxisSize.max` and
  `MainAxisAlignment.spaceBetween` inside `SizedBox(width: w)`, so the words are
  pushed to both edges and the gaps absorb the difference. This is what the
  printed page does with spaces.
- Non-stretch lines: unchanged, centred.
- Keep the 15-line grid for pages > 2 and the 8-line grid for pages 1-2.
- Keep the existing safety: a page whose font fails to load paints its paper.

## Verification (harness limit: one page font family per test process)
    flutter test --update-goldens --dart-define=PAGE=1   test/golden/mushaf_pages_test.dart
    ... PAGE=2, 3, 300, 604
Read the pixels of all five. Lines must reach both edges, no overlap, no clipped
line, ayah markers still correct. Page 604's final line of each surah must stay
short and centred.

## Then
Commit, push `fixsrc:flutter-rebuild`, dispatch build-flutter.yml, verify the APK
(sha256, versionCode, ABIs, no qcf/ or audio/ entries), publish as a prerelease
`v3.5.0-test20` on noorapp50-sudo/noor-builds, and report the link plus the five
renders to the parent.

test19 is already published and must not be touched:
https://github.com/noorapp50-sudo/noor-builds/releases/tag/v3.5.0-test19
