import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../clip_button.dart';
import '../hadith_clips.dart';
import '../theme.dart';
import 'quran.dart' show normalizeArabic;

/// الأحاديث الشريفة — port of Hadith.tsx (6 books, search, pagination).

class HadithBook {
  final String slug, name;
  final Color iconBg;
  final int count;
  const HadithBook(this.slug, this.name, this.iconBg, this.count);
}

const kHadithBooks = <HadithBook>[
  HadithBook('sahih-bukhari', 'صحيح البخاري', Color(0xFF8B1A1A), 7580),
  HadithBook('sahih-muslim', 'صحيح مسلم', Color(0xFF1A3A7A), 7360),
  HadithBook('al-tirmidhi', 'جامع الترمذي', Color(0xFF1C2F6E), 3924),
  HadithBook('abu-dawood', 'سنن أبي داود', Color(0xFF6B3010), 5272),
  HadithBook('ibn-e-majah', 'سنن ابن ماجه', Color(0xFF7A5010), 4338),
  HadithBook('sunan-nasai', 'سنن النسائي', Color(0xFF9B1515), 5679),
];

class LocalHadith {
  final num n;
  final String t;
  const LocalHadith(this.n, this.t);
}

final _bookCache = <String, List<LocalHadith>>{};

Future<List<LocalHadith>> loadHadithBook(String slug) async {
  final cached = _bookCache[slug];
  if (cached != null) return cached;
  final raw = await rootBundle.loadString('assets/data/hadith-$slug.json');
  final list = (jsonDecode(raw) as List)
      .map((e) => LocalHadith(e['n'] as num, e['t'] as String))
      .toList();
  _bookCache[slug] = list;
  return list;
}

const _kPageSize = 10;
const _kSearchLimit = 50;

final _arFmt = NumberFormat('#,###.##', 'ar_EG');
String _arNum(num n) => _arFmt.format(n);

Future<void> _shareHadith(String text, String bookName, num hadithNum) async {
  final shareText =
      '$bookName — حديث رقم $hadithNum\n\n$text\n\n📱 من تطبيق نور';
  await Share.share(shareText);
}

/// Open-book icon drawn like the original BookSvg.
class _BookSvg extends StatelessWidget {
  const _BookSvg();
  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: const Size(24, 24), painter: _BookSvgPainter());
  }
}

class _BookSvgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 40;
    canvas.scale(s);
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(5, 8, 13, 24),
            const Radius.circular(2)),
        stroke);
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(22, 8, 13, 24),
            const Radius.circular(2)),
        stroke);
    canvas.drawLine(const Offset(18, 8), const Offset(18, 32), stroke);
    canvas.drawLine(const Offset(22, 8), const Offset(22, 32), stroke);
    final line = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (final y in [14.0, 18.0, 22.0]) {
      canvas.drawLine(Offset(8, y), Offset(15, y), line);
      canvas.drawLine(Offset(25, y), Offset(32, y), line);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Position-aware highlight of [snippet] inside [text] (port of
/// HighlightedText): maps normalized indices back to original positions.
List<InlineSpan> _highlightSpans(
    String text, String snippet, TextStyle base, TextStyle mark) {
  final normSnippet = normalizeArabic(snippet);
  if (normSnippet.isEmpty) return [TextSpan(text: text, style: base)];
  final normText = normalizeArabic(text);
  final matchIdx = normText.indexOf(normSnippet);
  if (matchIdx == -1) return [TextSpan(text: text, style: base)];

  final diacritic = RegExp('[ً-ٰٟ]');
  final pairs = <int>[]; // normalized index -> original index
  var prevWasSpace = false;
  for (var i = 0; i < text.length; i++) {
    final ch = text[i];
    if (diacritic.hasMatch(ch)) continue;
    if (ch.trim().isEmpty && ch.isNotEmpty) {
      if (!prevWasSpace) {
        pairs.add(i);
        prevWasSpace = true;
      }
      continue;
    }
    prevWasSpace = false;
    pairs.add(i);
  }
  var start = 0, end = pairs.length;
  // trim leading/trailing normalized spaces
  while (start < end && text[pairs[start]].trim().isEmpty) start++;
  while (end > start && text[pairs[end - 1]].trim().isEmpty) end--;
  final finalPairs = pairs.sublist(start, end);
  if (matchIdx >= finalPairs.length) return [TextSpan(text: text, style: base)];
  final origStart = finalPairs[matchIdx];
  final origEnd = matchIdx + normSnippet.length < finalPairs.length
      ? finalPairs[matchIdx + normSnippet.length]
      : text.length;
  if (origStart >= origEnd) return [TextSpan(text: text, style: base)];
  return [
    TextSpan(text: text.substring(0, origStart), style: base),
    TextSpan(text: text.substring(origStart, origEnd), style: mark),
    TextSpan(text: text.substring(origEnd), style: base),
  ];
}

class _HadithCard extends StatefulWidget {
  final LocalHadith hadith;
  final HadithBook book;
  final bool highlighted;
  final String? snippet;
  const _HadithCard(
      {required this.hadith,
      required this.book,
      this.highlighted = false,
      this.snippet});

  @override
  State<_HadithCard> createState() => _HadithCardState();
}

class _HadithCardState extends State<_HadithCard> {
  bool _copied = false;

  Future<void> _copy() async {
    final text =
        '${widget.book.name} — حديث رقم ${widget.hadith.n}\n\n${widget.hadith.t}';
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    setState(() => _copied = true);
    Timer(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    const gold = Color(0xFFC19A6B);
    final hl = widget.highlighted;
    return Container(
      decoration: BoxDecoration(
        color: gold.withValues(alpha: hl ? (dark ? 0.12 : 0.10) : (dark ? 0.04 : 0.03)),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: gold.withValues(
                alpha: hl ? (dark ? 0.45 : 0.40) : (dark ? 0.18 : 0.20))),
        boxShadow: hl
            ? [BoxShadow(color: gold.withValues(alpha: 0.25), blurRadius: 0, spreadRadius: 2)]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
              height: 3,
              color: widget.book.iconBg.withValues(alpha: dark ? 0.8 : 0.7)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: gold.withValues(alpha: dark ? 0.15 : 0.12),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                            color: gold.withValues(alpha: dark ? 0.35 : 0.30)),
                      ),
                      child: Text(
                        'حديث ${_arNum(widget.hadith.n)}',
                        style: TextStyle(
                          fontFamily: NoorFonts.sans,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: dark
                              ? const Color(0xFFE8C98A)
                              : const Color(0xFF7A4F1E),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        _iconBtn(
                          dark: dark,
                          bg: _copied
                              ? const Color(0xFF22C55E).withValues(alpha: 0.18)
                              : gold.withValues(alpha: 0.1),
                          onTap: _copy,
                          child: _copied
                              ? const Text('✓', style: TextStyle(fontSize: 12))
                              : Icon(Icons.copy,
                                  size: 14,
                                  color: dark
                                      ? gold
                                      : const Color(0xFF8B6340)),
                        ),
                        const SizedBox(width: 6),
                        _iconBtn(
                          dark: dark,
                          bg: gold.withValues(alpha: 0.1),
                          onTap: () => _shareHadith(widget.hadith.t,
                              widget.book.name, widget.hadith.n),
                          child: Icon(Icons.share,
                              size: 14,
                              color:
                                  dark ? gold : const Color(0xFF8B6340)),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Builder(builder: (_) {
                  final base = TextStyle(
                    fontFamily: NoorFonts.serif,
                    fontSize: 14,
                    height: 2.2 / 1.0,
                    color: dark
                        ? Colors.white.withValues(alpha: 0.88)
                        : const Color(0xFF1E140A).withValues(alpha: 0.88),
                  );
                  final mark = base.copyWith(
                    backgroundColor: gold.withValues(alpha: 0.35),
                    color: dark
                        ? const Color(0xFFE8C98A)
                        : const Color(0xFF5A3800),
                    decoration: TextDecoration.underline,
                    decorationColor:
                        dark ? const Color(0xFFE8C98A) : gold,
                  );
                  return Text.rich(
                    TextSpan(
                        children: widget.snippet != null
                            ? _highlightSpans(widget.hadith.t, widget.snippet!,
                                base, mark)
                            : [TextSpan(text: widget.hadith.t, style: base)]),
                    textAlign: TextAlign.right,
                  );
                }),
                if (kHadithClips['${widget.book.slug}:${widget.hadith.n}'] != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: ClipButton(keys: ['audio/hadith/${kHadithClips['${widget.book.slug}:${widget.hadith.n}']}.ogg'], label: 'استمع إلى نص الحديث'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconBtn(
      {required bool dark,
      required Color bg,
      required VoidCallback onTap,
      required Widget child}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: bg,
          shape: BoxShape.circle,
          border: Border.all(
              color: const Color(0xFFC19A6B)
                  .withValues(alpha: dark ? 0.25 : 0.20)),
        ),
        alignment: Alignment.center,
        child: child,
      ),
    );
  }
}

/// Debounced search across one or all books (port of SearchResults).
class _SearchResults extends StatefulWidget {
  final String query;
  final HadithBook? book;
  final void Function(HadithBook book, num hadithNum) onOpenBook;
  const _SearchResults(
      {required this.query, required this.book, required this.onOpenBook});

  @override
  State<_SearchResults> createState() => _SearchResultsState();
}

class _SearchResultsState extends State<_SearchResults> {
  List<({LocalHadith hadith, HadithBook book})> _results = [];
  bool _loading = false;
  Timer? _debounce;
  int _runId = 0;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(covariant _SearchResults oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query ||
        oldWidget.book?.slug != widget.book?.slug) {
      _schedule();
    }
  }

  void _schedule() {
    _debounce?.cancel();
    if (widget.query.trim().isEmpty) {
      setState(() {
        _results = [];
        _loading = false;
      });
      return;
    }
    setState(() => _loading = true);
    _debounce = Timer(const Duration(milliseconds: 350), _run);
  }

  Future<void> _run() async {
    final run = ++_runId;
    final norm = normalizeArabic(widget.query);
    if (norm.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() => _results = []);
    final books = widget.book != null ? [widget.book!] : kHadithBooks;
    var total = 0;
    for (final b in books) {
      if (total >= _kSearchLimit || run != _runId) break;
      try {
        final hadiths = await loadHadithBook(b.slug);
        final found = <({LocalHadith hadith, HadithBook book})>[];
        for (var i = 0; i < hadiths.length; i++) {
          if (total >= _kSearchLimit || run != _runId) break;
          final h = hadiths[i];
          if (normalizeArabic(h.t).contains(norm)) {
            found.add((hadith: h, book: b));
            total++;
          }
          if (i % 300 == 299) {
            await Future<void>.delayed(Duration.zero);
            if (run != _runId) break;
          }
        }
        if (found.isNotEmpty && run == _runId && mounted) {
          setState(() => _results = [..._results, ...found]);
        }
      } catch (_) {}
      if (run != _runId) break;
    }
    if (run == _runId && mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    if (_loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Color(0xFFC19A6B))),
            const SizedBox(width: 8),
            Text('يبحث...',
                style: TextStyle(
                    fontFamily: NoorFonts.sans,
                    color: const Color(0xFFC19A6B),
                    fontSize: 14)),
          ],
        ),
      );
    }
    if (widget.query.trim().isEmpty) return const SizedBox.shrink();
    if (_results.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: Text('لا توجد نتائج لـ «${widget.query}»',
              style: TextStyle(
                  fontFamily: NoorFonts.sans,
                  fontSize: 14,
                  color: dark
                      ? const Color(0xFFC19A6B).withValues(alpha: 0.5)
                      : const Color(0xFF643C14).withValues(alpha: 0.5))),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            '${_arNum(_results.length)}${_results.length >= _kSearchLimit ? '+' : ''} نتيجة',
            textAlign: TextAlign.right,
            style: TextStyle(
                fontFamily: NoorFonts.sans,
                fontSize: 12,
                color: dark
                    ? const Color(0xFFC19A6B).withValues(alpha: 0.5)
                    : const Color(0xFF643C14).withValues(alpha: 0.5)),
          ),
        ),
        const SizedBox(height: 12),
        for (final r in _results) ...[
          GestureDetector(
            onTap: () => widget.onOpenBook(r.book, r.hadith.n),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.book == null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4, right: 4),
                    child: Row(
                      children: [
                        Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                                color: r.book.iconBg,
                                shape: BoxShape.circle)),
                        const SizedBox(width: 6),
                        Text(r.book.name,
                            style: TextStyle(
                                fontFamily: NoorFonts.sans,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: r.book.iconBg)),
                      ],
                    ),
                  ),
                _HadithCard(
                    hadith: r.hadith, book: r.book, snippet: widget.query),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

/// Reader for one book: paged hadiths + in-book search (port of HadithReader).
class _HadithReader extends StatefulWidget {
  final HadithBook book;
  final VoidCallback onBack;
  final num? initialHadithNum;
  const _HadithReader(
      {required this.book, required this.onBack, this.initialHadithNum});

  @override
  State<_HadithReader> createState() => _HadithReaderState();
}

class _HadithReaderState extends State<_HadithReader> {
  List<LocalHadith> _hadiths = [];
  bool _loading = true;
  String _error = '';
  int _page = 1;
  num? _highlightNum;
  String _searchQuery = '';
  bool _searchMode = false;
  Timer? _searchDebounce;
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _highlightNum = widget.initialHadithNum;
    loadHadithBook(widget.book.slug).then((data) {
      if (!mounted) return;
      setState(() {
        _hadiths = data;
        _loading = false;
        final num0 = widget.initialHadithNum;
        if (num0 != null) {
          final idx = data.indexWhere((h) => h.n == num0);
          if (idx != -1) _page = idx ~/ _kPageSize + 1;
        }
      });
    }).catchError((e) {
      if (mounted) {
        setState(() {
          _error = '$e';
          _loading = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  int get _totalPages =>
      _hadiths.isEmpty ? 1 : (_hadiths.length + _kPageSize - 1) ~/ _kPageSize;

  void _goToPage(int p) {
    setState(() {
      _page = p;
      _highlightNum = null;
    });
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(0,
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final theme = Theme.of(context);
    final pageHadiths = _hadiths.isEmpty
        ? const <LocalHadith>[]
        : _hadiths.sublist((_page - 1) * _kPageSize,
            (_page * _kPageSize).clamp(0, _hadiths.length));
    final inSearch = _searchMode && _searchQuery.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Reader header
        Row(
          children: [
            _roundBtn(
                theme, () => widget.onBack(), Icons.chevron_left, 16),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.book.name,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontFamily: NoorFonts.sans,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface)),
                  Text(
                    'صفحة ${_arNum(_page)} من ${_arNum(_totalPages)} • ${_arNum(_hadiths.length)} حديث',
                    style: TextStyle(
                        fontFamily: NoorFonts.sans,
                        fontSize: 12,
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.6)),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => setState(() => _searchMode = !_searchMode),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFC19A6B)
                      .withValues(alpha: _searchMode ? 0.18 : 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: const Color(0xFFC19A6B).withValues(alpha: 0.25)),
                ),
                child: const Icon(Icons.search,
                    size: 16, color: Color(0xFFC19A6B)),
              ),
            ),
          ],
        ),
        // Search bar
        if (_searchMode) ...[
          const SizedBox(height: 16),
          _searchBar(
            dark: dark,
            controller: _searchCtrl,
            hint: 'ابحث في الكتاب...',
            autofocus: true,
            onChanged: (v) {
              _searchDebounce?.cancel();
              _searchDebounce = Timer(Duration.zero,
                  () => setState(() => _searchQuery = v));
            },
            onClear: () {
              _searchCtrl.clear();
              _searchDebounce?.cancel();
              setState(() => _searchQuery = '');
            },
            hasQuery: _searchQuery.isNotEmpty,
          ),
          const SizedBox(height: 8),
        ],
        if (inSearch)
          _SearchResults(
            query: _searchQuery,
            book: widget.book,
            onOpenBook: (b, num0) {
              setState(() {
                _searchMode = false;
                _searchQuery = '';
                _searchCtrl.clear();
              });
              _searchDebounce?.cancel();
              final idx = _hadiths.indexWhere((h) => h.n == num0);
              if (idx != -1) {
                setState(() {
                  _page = idx ~/ _kPageSize + 1;
                  _highlightNum = num0;
                });
              }
            },
          )
        else ...[
          if (_loading) ...[
            for (var i = 0; i < 5; i++) ...[
              Container(
                height: 120,
                decoration: BoxDecoration(
                  color: const Color(0xFFC19A6B).withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color:
                          const Color(0xFFC19A6B).withValues(alpha: 0.15)),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
          if (_error.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.colorScheme.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: theme.colorScheme.error.withValues(alpha: 0.3)),
              ),
              child: Text('حدث خطأ: $_error',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: NoorFonts.sans,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: theme.colorScheme.error)),
            ),
          if (!_loading && _error.isEmpty) ...[
            for (final h in pageHadiths) ...[
              _HadithCard(
                  hadith: h,
                  book: widget.book,
                  highlighted: _highlightNum != null && h.n == _highlightNum),
              const SizedBox(height: 12),
            ],
          ],
          if (!_loading && _totalPages > 1) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _pageBtn(
                    theme: theme,
                    enabled: _page < _totalPages,
                    onTap: () => _goToPage(_page + 1),
                    icon: Icons.chevron_right,
                    label: 'التالي',
                    iconFirst: true,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text('${_arNum(_page)} / ${_arNum(_totalPages)}',
                      style: TextStyle(
                          fontFamily: NoorFonts.sans,
                          fontSize: 12,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.6))),
                ),
                Expanded(
                  child: _pageBtn(
                    theme: theme,
                    enabled: _page > 1,
                    onTap: () => _goToPage(_page > 1 ? _page - 1 : 1),
                    icon: Icons.chevron_left,
                    label: 'السابق',
                    iconFirst: false,
                  ),
                ),
              ],
            ),
          ],
        ],
      ],
    );
  }

  Widget _roundBtn(
      ThemeData theme, VoidCallback onTap, IconData icon, double size) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: theme.colorScheme.secondary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: size, color: theme.colorScheme.onSurface),
      ),
    );
  }

  Widget _pageBtn(
      {required ThemeData theme,
      required bool enabled,
      required VoidCallback onTap,
      required IconData icon,
      required String label,
      required bool iconFirst}) {
    final content = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (iconFirst) Icon(icon, size: 16),
        if (iconFirst) const SizedBox(width: 6),
        Text(label,
            style: const TextStyle(
                fontFamily: NoorFonts.sans,
                fontWeight: FontWeight.bold,
                fontSize: 14)),
        if (!iconFirst) const SizedBox(width: 6),
        if (!iconFirst) Icon(icon, size: 16),
      ],
    );
    return Opacity(
      opacity: enabled ? 1 : 0.3,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.secondary,
            borderRadius: BorderRadius.circular(12),
          ),
          child: DefaultTextStyle.merge(
              style: TextStyle(color: theme.colorScheme.onSurface),
              child: IconTheme(
                  data: IconThemeData(color: theme.colorScheme.onSurface),
                  child: content)),
        ),
      ),
    );
  }
}

Widget _searchBar({
  required bool dark,
  required TextEditingController controller,
  required String hint,
  required bool autofocus,
  required ValueChanged<String> onChanged,
  required VoidCallback onClear,
  required bool hasQuery,
}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    decoration: BoxDecoration(
      color: dark
          ? const Color(0xFFC19A6B).withValues(alpha: 0.06)
          : Colors.white.withValues(alpha: 0.8),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
          color: const Color(0xFFC19A6B).withValues(alpha: 0.3), width: 1.5),
    ),
    child: Row(
      children: [
        const Icon(Icons.search, size: 16, color: Color(0xFFC19A6B)),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: controller,
            autofocus: autofocus,
            onChanged: onChanged,
            textAlign: TextAlign.right,
            style: TextStyle(
                fontFamily: NoorFonts.sans,
                color: dark
                    ? const Color(0xFFE8D9B8)
                    : NoorColors.panel),
            decoration: InputDecoration(
              hintText: hint,
              border: InputBorder.none,
              isDense: true,
              hintStyle: TextStyle(
                  fontFamily: NoorFonts.sans,
                  color: dark
                      ? const Color(0xFFE8D9B8).withValues(alpha: 0.4)
                      : NoorColors.panel.withValues(alpha: 0.4)),
            ),
          ),
        ),
        if (hasQuery)
          GestureDetector(
            onTap: onClear,
            child: const Icon(Icons.close,
                size: 16, color: Color(0xFFC19A6B)),
          ),
      ],
    ),
  );
}

/// Book list (port of BookList).
class _BookList extends StatelessWidget {
  final void Function(HadithBook) onSelect;
  const _BookList({required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final book in kHadithBooks) ...[
          GestureDetector(
            onTap: () => onSelect(book),
            child: Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                border:
                    Border.all(color: theme.colorScheme.outlineVariant),
              ),
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.chevron_left,
                      size: 20,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.6)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(book.name,
                            style: TextStyle(
                                fontFamily: NoorFonts.sans,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: theme.colorScheme.onSurface)),
                        const SizedBox(height: 2),
                        Text('${_arNum(book.count)} حديث',
                            style: TextStyle(
                                fontFamily: NoorFonts.sans,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: book.iconBg
                                    .withValues(alpha: 0.9))),
                      ],
                    ),
                  ),
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: book.iconBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: const _BookSvg(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

/// Global search across all books (port of GlobalSearch).
class _GlobalSearch extends StatefulWidget {
  final void Function(HadithBook book, num hadithNum) onOpenBook;
  const _GlobalSearch({required this.onOpenBook});

  @override
  State<_GlobalSearch> createState() => _GlobalSearchState();
}

class _GlobalSearchState extends State<_GlobalSearch> {
  String _query = '';
  HadithBook? _selectedBook;
  Timer? _debounce;
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _searchBar(
          dark: dark,
          controller: _ctrl,
          hint: 'ابحث في كل الكتب...',
          autofocus: true,
          onChanged: (v) {
            _debounce?.cancel();
            _debounce =
                Timer(Duration.zero, () => setState(() => _query = v));
          },
          onClear: () {
            _ctrl.clear();
            _debounce?.cancel();
            setState(() => _query = '');
          },
          hasQuery: _query.isNotEmpty,
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _filterChip(
              label: 'الكل',
              selected: _selectedBook == null,
              selectedBg: const Color(0xFFC19A6B),
              dark: dark,
              onTap: () => setState(() => _selectedBook = null),
            ),
            for (final b in kHadithBooks)
              _filterChip(
                label: b.name
                    .replaceAll('صحيح ', '')
                    .replaceAll('سنن ', '')
                    .replaceAll('جامع ', ''),
                selected: _selectedBook?.slug == b.slug,
                selectedBg: b.iconBg,
                dark: dark,
                onTap: () => setState(() =>
                    _selectedBook =
                        _selectedBook?.slug == b.slug ? null : b),
              ),
          ],
        ),
        const SizedBox(height: 16),
        _SearchResults(
            query: _query, book: _selectedBook, onOpenBook: widget.onOpenBook),
      ],
    );
  }

  Widget _filterChip(
      {required String label,
      required bool selected,
      required Color selectedBg,
      required bool dark,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? selectedBg
              : const Color(0xFFC19A6B).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(label,
            style: TextStyle(
                fontFamily: NoorFonts.sans,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: selected
                    ? Colors.white
                    : (dark
                        ? const Color(0xFFC19A6B)
                        : const Color(0xFF7A4F1E)))),
      ),
    );
  }
}

/// Main page (port of Hadith): header, books/search tabs, reader.
class HadithPage extends StatefulWidget {
  /// Demo/screenshot helper: open this book slug directly.
  final String? initialBookSlug;
  const HadithPage({super.key, this.initialBookSlug});

  @override
  State<HadithPage> createState() => _HadithPageState();
}

class _HadithPageState extends State<HadithPage> {
  HadithBook? _selected;
  num? _initHadithNum;
  String _tab = 'books';

  @override
  void initState() {
    super.initState();
    final slug = widget.initialBookSlug;
    if (slug != null) {
      for (final b in kHadithBooks) {
        if (b.slug == slug) _selected = b;
      }
    }
  }

  void _openBook(HadithBook b, [num? hadithNum]) {
    setState(() {
      _selected = b;
      _initHadithNum = hadithNum;
      _tab = 'books';
    });
  }

  void _handleBack() {
    setState(() {
      _selected = null;
      _initHadithNum = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: noorPhotoBg(theme.scaffoldBackgroundColor),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 512),
            child: Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    border: Border(
                        bottom: BorderSide(
                            color: theme.colorScheme.outlineVariant)),
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          if (_selected != null) {
                            _handleBack();
                          } else {
                            Navigator.of(context).maybePop();
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.secondary,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.arrow_back,
                              size: 20,
                              color: theme.colorScheme.onSurface),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _selected?.name ?? 'الأحاديث الشريفة',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontFamily: NoorFonts.sans,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                  color: theme.colorScheme.onSurface),
                            ),
                            if (_selected == null)
                              Text('كتب الحديث الكبرى',
                                  style: TextStyle(
                                      fontFamily: NoorFonts.sans,
                                      fontSize: 12,
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.6))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Tabs
                if (_selected == null)
                  Container(
                    color: dark
                        ? NoorColors.bgB.withValues(alpha: 0.95)
                        : const Color(0xFFFDFBF5).withValues(alpha: 0.95),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                    child: Row(
                      children: [
                        _tabBtn('books', Icons.menu_book, 'الكتب', dark),
                        _tabBtn('search', Icons.search, 'البحث', dark),
                      ],
                    ),
                  ),
                // Content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: _selected != null
                        ? _HadithReader(
                            book: _selected!,
                            onBack: _handleBack,
                            initialHadithNum: _initHadithNum)
                        : _tab == 'books'
                            ? Column(
                                children: [
                                  const SizedBox(height: 4),
                                  Text('الأحاديث النبوية الشريفة',
                                      style: TextStyle(
                                          fontFamily: NoorFonts.serif,
                                          fontSize: 24,
                                          fontWeight: FontWeight.w900,
                                          color: theme.colorScheme.primary)),
                                  const SizedBox(height: 4),
                                  Text('اختر كتاباً للقراءة',
                                      style: TextStyle(
                                          fontFamily: NoorFonts.sans,
                                          fontSize: 12,
                                          color: theme.colorScheme.onSurface
                                              .withValues(alpha: 0.6))),
                                  const SizedBox(height: 20),
                                  _BookList(onSelect: (b) => _openBook(b)),
                                  const SizedBox(height: 12),
                                  Container(
                                    height: 1,
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 16),
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.08),
                                  ),
                                  Text(
                                    'إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى ۝ متفق عليه',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        fontFamily: NoorFonts.serif,
                                        fontSize: 14,
                                        height: 2.2,
                                        color: theme.colorScheme.onSurface
                                            .withValues(alpha: 0.6)),
                                  ),
                                ],
                              )
                            : _GlobalSearch(onOpenBook: _openBook),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabBtn(String t, IconData icon, String label, bool dark) {
    final active = _tab == t;
    return GestureDetector(
      onTap: () => setState(() => _tab = t),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          border: Border(
              bottom: BorderSide(
                  color:
                      active ? const Color(0xFFC19A6B) : Colors.transparent,
                  width: 2)),
        ),
        child: Row(
          children: [
            Icon(icon,
                size: 16,
                color: active
                    ? const Color(0xFFC19A6B)
                    : (dark
                        ? const Color(0xFFC19A6B).withValues(alpha: 0.5)
                        : const Color(0xFF643C14).withValues(alpha: 0.5))),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    fontFamily: NoorFonts.sans,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: active
                        ? const Color(0xFFC19A6B)
                        : (dark
                            ? const Color(0xFFC19A6B)
                                .withValues(alpha: 0.5)
                            : const Color(0xFF643C14)
                                .withValues(alpha: 0.5)))),
          ],
        ),
      ),
    );
  }
}
