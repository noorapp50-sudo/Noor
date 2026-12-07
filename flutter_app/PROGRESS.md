# Noor Flutter rebuild — progress log

Branch: `flutter-rebuild` · app dir: `flutter_app/` · original: `artifacts/noor/` (React + Capacitor)

## Done
- [x] Project scaffold (com.noor.noor), fonts (Tajawal/Amiri/Scheherazade New), exact theme colors light+dark from index.css HSL values, RTL, islamic-pattern background
- [x] Icon pipeline: all 28 NoorIcons + 6 nav 3D icons rendered from React components to SVG via esbuild+react-dom, used with flutter_svg currentColor theming
- [x] Splash screen (dome photo, Ken Burns zoom, golden divider, basmala, tagline)
- [x] Onboarding/login (name + gender + governorate picker with flags)
- [x] App shell + bottom nav (6 tabs, active gold state)
- [x] Home screen: header banner (hijri + adjust buttons + gregorian + countdown), prayer times grid (adhan pkg, Egyptian method), آية اليوم card, dhikr footer, governorate picker sheet
- [x] Web build + headless-chrome screenshot pipeline (?demo=1 seeds a demo profile)

- [x] MoreMenu: profile card + edit-name sheet, 14 section cards, share chooser sheet (12 social options), rate link, dark toggle, about card
- [x] Settings: notifications (web shows APK-only card, Android full toggles+hour grid persisted), prayer-guard card, font scale (applied app-wide via textScaler), card opacity, background picker (none/6 presets/custom via image_picker, applied app-wide), backup export/import (share_plus/file_picker JSON of all prefs)

- [x] HomeTracker: المتتبع اليومي (9 tasks: 5 prayers w/ custom scene icons on/off, morning/evening azkar progress from shared storage, quran wird toggle + bookmark read from quran_bookmark, 500-tasbih goal bar), persisted noor_tracker_<date>; cross-tab navigation via AppState.tabSwitch

## Next (in priority order)
- [x] Quran screen v1 (surah index + uthmani reader, bookmarks stub)
- [x] Azkar (133 categories + counters, daily progress persisted)
- [x] Tasbih (beads circle, 12 types, stats, persisted)
- [ ] HomeTracker widget on Home (prayer tracker checkboxes) — currently missing placeholder
- [ ] Daily ayah copy/share actions
- [ ] Quran reader extras: listen mode (everyayah audio), tafsir sheet, juz/hizb views, full-text search, mushaf PDF downloads
- [ ] Rankings screen
- [ ] MoreMenu + Settings (810-line original)
- [ ] Fullscreen screens: Asma, Reciters, SpeedReader, EgyptianRadio, Qibla, Hadith, IslamicHistory, ProphetStories, IslamicQuizzes, Sunnah, IslamicTV, HifzTest, WuduGuide, LearnPrayer
- [ ] Data assets: public/data/*.json (55MB hadith/history/prophets/moshaf) — copy when the owning screen is built
- [ ] Android build + APK

## Screenshot loop
flutter build web --release --no-wasm-dry-run → serve build/web →
google-chrome --headless=new --window-size=390,844 --virtual-time-budget=15000 --screenshot=... "http://localhost:PORT/?demo=1"

## Quran extras (index tabs + full reader)
- Index: tab switcher السور/الأجزاء/الأحزاب/بحث, تحميل المصحف sheet (moshaf.json), bookmark card "متابعة القراءة".
- Juz (30) + hizb (60) tables, open surah at exact ayah; full-text search tab (quran-search.json, normalizeArabic, 450ms debounce, 60 results).
- Reader: Madinah-style gold rules + framed سُورَةُ banner + uthmani basmala (stripped from ayah 1 display for 2..114 except 9); continuous inline ayah flow (single RichText, per-ayah tap recognizers).
- Header controls: jump-to-ayah #, A−/A+ font scale (persisted quran_font_size, 1.2..2.8 step 0.15, default 1.75), bookmark jump, play/stop reading, listen mode, tafsir mode.
- Selected ayah: highlight + inline حفظ/نسخ/مشاركة; bookmark persists prefs quran_bookmark JSON; copy format "السورة — الآية N\n\n<text>"; share adds "📱 من تطبيق نور".
- Listen mode: word-level tap plays audio.qurancdn.com/wbw clips with highlight; Reading mode: 24-reciter picker (everyayah.com), sequential playback with auto-advance + highlight + auto-scroll.
- Tafsir mode: tap ayah → التفسير الميسر dialog (tafsir-muyassar.json).
- New dep: audioplayers; new assets: quran-search.json, tafsir-muyassar.json, moshaf.json.

## أسماء الله الحسنى (Asma)
- Full port: 99 names grid (2-col), normalized Arabic + transliteration search, detail bottom sheet with meaning; wired from MoreMenu; ?page=asma demo route.
- Data ported from ASMA_HUSNA (constants.ts) into lib/asma_data.dart.


## سنن النبي (Sunnah)
- Full port: 5 category tabs with per-cat gradients, subcategory lists with counts, expandable sunnah cards (hadith + source + كيف تطبّقها + reward), closing hadith line; page bg #0f0c07 dark / #FDFBF0 light per original; wired from MoreMenu; ?page=sunnah demo route; data from assets/data/sunnah.json.


## قصص الأنبياء (ProphetStories)
- Full port: prophets-meta.json sorted tabs with per-prophet gradients, per-prophet JSON events (25 prophets), title/text search, subtitle with quranCount, event bottom sheet (82vh), footer ayah; wired; ?page=stories demo route.


## التاريخ الإسلامي (IslamicHistory)
- Full port: 7 eras with per-era gradients, chunked JSON loading (abbasid 4 / mamluk 2 / ottoman 3 chunks), 50-per-page load-more with remaining counts, search, event sheet with date, footer ayah; wired; ?page=history demo route.


## الوضوء (WuduGuide)
- Full port: 10 steps with 3D character images (assets/images/wudu/), فرض/سنة/مستحب type badges, progress bar + step dots, numbered points, arabic/transliteration/meaning boxes, prev/next + التالي/تم/إنهاء controls, completion banner, blue accent theme per original; wired; ?page=wudu demo route.


## تعلم الصلاة (LearnPrayer)
- Full port: prayer selector (5 prayers with custom SVG glyph icons ported as CustomPainters + mosque icon), 14 steps with images, ركن/سنة badges, repetitions ×3, arabic/transliteration/meaning box, tashahhud hand-position guide (hands drawn as CustomPainters), notes, progress bar + dots, prev/next + التالي/انتهت الصلاة controls; wired; ?page=learnprayer&step=N demo route.


## تحديد القبلة (Qibla compass) — Dec 7 ~3:22 AM
- lib/pages/qibla.dart: gold compass face CustomPainter (Arabic cardinal labels ش/ق/ج/غ, degree ticks), spinning needle with green glow toward qibla, Kaaba image, calculateQibla from original use-geolocation.ts (Makkah 21.422487/39.826206), geolocator with governorate-coords fallback, flutter_compass on device, demo param qiblaheading on web.

## الأحاديث الشريفة (Hadith) — Dec 7 ~3:26 AM
- lib/pages/hadith.dart: 6 books with original colors/icons/counts, books tab + global search tab, per-book reader (10/page, prev/next, highlight jump), debounced search with position-aware Arabic highlight (normalizeArabic port), copy/share per hadith, hadith-*.json assets (6 books). Numbers can be decimals (402.2) — n parsed as num.

## الاختبارات الإسلامية (Quizzes) — Dec 7 ~3:29 AM
- lib/pages/quizzes.dart: 6 categories with original gradients, topics (97), 3 levels each, 20-question shuffled quizzes, answer reveal (green/red), source link to dorar.net, results screen with score bubbles + verdict + restart. quizzes.json (4.6MB, 5820 questions) bundled; one null answer tolerated like React.

## الإذاعات الإسلامية (Radio) — Dec 7 ~3:32 AM
- lib/pages/radio.dart: full vintage UI port — woodgrain + islamic-tile overlay painters, brand plate with speaker icon, VFD frequency display (phosphor green, needle on active station, ON AIR/STANDBY), 6 station cards (original names/urls/freqs) with vintage gold play button, spinning vinyl disc, animated EQ bars, footer. Audio via audioplayers with URL fallback chain. Station vintage SVG icons exist in original data but are never rendered — same here (assets kept anyway).

## القنوات الإسلامية (TV) — Dec 7 ~3:32 AM
- lib/pages/tv.dart: channel list (قرآن/سنة holol HLS), wifi notice, live-dot pulse, fullscreen player via video_player with mute/retry/status. video_player dep added.

## القراء والاستماع (Reciters) — Dec 7 ~3:52 AM
- lib/pages/reciters.dart: 3 phases — reciters list (live mp3quran API, 244 reciters, search, favorite reciters + favorite surahs sections persisted in SharedPreferences favorite_reciters/favorite_surahs), 114-surah list with playing bars, full player with spinning Islamic geometric disc (CustomPainter port incl. stars/petals/ticks), RTL progress bar with seek, prev/next surah, autoplay toggle (تلاوة متتالية), heart-favorite, MP3 download with progress (path_provider, saves to Documents/نور; web falls back to opening the URL). Audio page-scoped via audioplayers (original had app-global AudioContext — noted difference).
- Oath: pad prayer-name TextView so glow isn't clipped
- smoke: more robust hint dismissal
- 99 names: audio button in detail sheet (assets/audio/names/NN.m4a, hidden if missing); TTS list /downloads/tts_99_names.txt
- Adhan: replaced Wikimedia placeholder with selectable voices (makkah, madinah, classic CC0, fajr) + per-voice channels + AdhanVoicePage
- Adhan: added aaqib voice (CC BY-SA 4.0)
- azkar: category source line
- Adhan: archive.org set (qatami, imadi, hamathani, slimane, afasy fajr) added; fajr malmo removed
- 99 names audio bundled (m4a mono 48k)
- Seerah: 142 Opus clips bundled
