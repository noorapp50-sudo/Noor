
## SpeedReader (قارئ التدبر الذكي) — done Dec 7 ~03:56 EET
- lib/pages/speed_reader.dart: full port. Select phase lists all 114 surahs; read phase shows word-by-word playback with diacritics stripped display, live stats (word i/total, surah minutes, total min:sec), WPM slider 20-500, play/pause/next/prev/next-ayah/prev-ayah controls, bookmark toggle, resume banner, completion celebration.
- Uses quran-uthmani-full.json words; progress persisted via speed_reader_progress key; resumes last position.
- Note: original reads local quran json with words arrays; ours matches.

## HifzTest (اختبار الحفظ) — done Dec 7 ~04:02 EET
- lib/pages/hifz_test.dart: full port. 4 screens (surah list → test list → question → results) as a state machine in one page.
- 14 everyayah reciters with picker (persisted via noor_hifz_reciter_id); ratings stored locally under hifz_results_{surah}_{test} (original used Firebase RTDB; Flutter keeps them on-device).
- Question generation ported exactly: stop-word filtering, middle-of-verse blank selection, distractor pool scored by length/letter/prefix/suffix similarity with >70 mutual-similarity exclusion, verse-word fallback.
- Linen verse card: warp/weft line patterns via CustomPainter (feTurbulence noise layer approximated by base+patterns); dashed-underline blank; green/red answer highlight; per-ayah audio plays after answering with reciter name / انتهت التلاوة indicator.
- Results: score cards, trophy, rating pill (ممتاز/متوسط/ضعيف with original colors), answer bubbles, retry/back actions.
- ALL 14 SECTIONS NOW PORTED.

## Global mini player + notifications — done Dec 7 ~04:08 EET
- lib/audio_service.dart: NoorAudio singleton ChangeNotifier — port of AudioContext.tsx (play/togglePlay/pause/seekFraction/seekNext/seekPrev/stop/toggleAutoPlay; auto-advance on complete; noor_autoplay persisted). Reciters page refactored to use it: recitation now keeps playing across the whole app; page jumps straight to player phase when a recitation is already running (e.g. opened from the mini player).
- lib/mini_player.dart: 1:1 MiniPlayer.tsx port in the shell above the bottom nav — RTL progress bar, 8-pointed-star disc (CustomPainter), سورة + reciter, current time, gradient play/pause; tap opens the Reciters player.
- lib/notifications_service.dart: port of notifications.ts via flutter_local_notifications — same ID scheme (day*10000+idx*100+type, daily 500000+slot), channels prayers/daily, 14 days of prayer reminders (20 min / 10 min / at time, Egyptian method, Egypt TZ), 30 days of daily messages at the user-chosen hour (13-21, default 17) with the 252 original messages ported to lib/daily_messages.dart. Settings toggles now actually reschedule; startup schedules all; tap routes map to shell tabs.
- Android: manifest permissions (POST_NOTIFICATIONS, exact alarms, boot receiver, INTERNET, location), ScheduledNotificationReceiver + boot receiver, white 8-point-star ic_stat_noor drawable, app label نور.

## First APK built — Dec 7 ~05:03 EET
- build/app/outputs/flutter-apk/app-release.apk (~82MB, debug-signed, no minify). Build fixes: gradle heap/no-daemon (box has 2GB RAM), compileSdk 37, core desugaring, AAR-metadata check + lintVital disabled, CMake 3.22.1 installed (ninja). Build via android/gradlew assembleRelease --no-daemon with ANDROID_HOME=~/android-sdk JAVA_HOME=~/jdk17 and cmake bin on PATH.
- Widget port still pending.

## Android widget port
- Ported PrayerWidget, PrayerWidgetService (adhan, Egyptian), BootReceiver, layouts/drawables, manifest entries; MethodChannel noor/widget fed by lib/widget_bridge.dart on startup, theme and governorate change. Added missing ic_location_pin drawable (absent in original). Release APK builds (82.6MB, arm64, debug-signed).
- Background playback: native foreground media notification (noor/media channel, play/pause + close) driven by NoorAudio.
- applicationId changed to com.noor.noor.flutter so the Flutter build installs side by side with the original Capacitor app (com.noor.noor).
- Fixes from on-device report: Prayer Guard ported natively (accessibility service + overlay, MethodChannel noor/guard, disclosure dialog, setPrayedStatus from tracker); Android detection no longer shows "Android only". Stats page rewritten to match Rankings.tsx (day scoring incl. azkar, "سجل الأيام" heatmap with months/weekdays/legend/all-days toggle, tasbih breakdown, quran completions/last surah/tadabbur tracking).
- 13:05 design system v2: fonts (Plex Arabic, Reem Kufi, Aref Ruqaa), new splash (original logo), new Home hero with time-of-day AI bg
- 14:00 new daily tracker (16 tasks, 4 groups, ring header)
- 14:13 Quran: real 604-page mushaf reader (Madinah 15-line layout from quran.com data, AmiriQuran font), ayah sheet, page audio, paper themes
- 14:17 Tasbih redesigned (big counter, ring ticks, chips, stat tiles)
- Mushaf QCF: real KFGQPC per-page glyph fonts, printed header ornament; page 2 and 604 verified vs android.quran.com refs (structure matches). Pending: page flip, more page checks.
- Mushaf: page flip (3D), p282 verified line-for-line vs print.
- Azkar v2 + mushaf p1-2 centered layout.
- Tasbih v3: 30 dhikr phrases, glossy misbaha beads + tassel.
- Tasbih v4: AI-generated photoreal wood/amber beads + tassel textures.

## Mushaf provenance (release notes)
Edition: KFGQPC Madani mushaf 1405H, QCF v1 per-page fonts (unmodified) from quran.com + api.quran.com v4 code_v1 data.
Structural check (scripted, all 604 pages): every glyph of every page exists in that page's font; every surah has ayah-end markers 1..N (114/114); surah first/last pages match chapters API; 83,665 words = 77,429 + 6,236 markers; 21 bottom-header pages handled.
sha256 of fonts p1..p604 concatenated: 417f5bec609c71cf3abc679e42da6d10c57c8a94ab60b56c10988ca223862a51
sha256 mushaf_qcf.json: c50777476f4caf5b911c8988d5dc7ec9460356f9b764ed15b77708ad6fc8266f
Note: fonts.quran.ws QPC-v1 fonts differ byte-wise from quran.com's; data and fonts must stay a matched pair (we use quran.com's pair).
- Tasbih: finger-ring tally counter device; palette recolored to dark green + gold (remap of dark browns).
- Photoreal tally counter: AI-generated asset (assets/images/v2/tally_brown.png) from user's reference photo, live LCD digits overlay. Theme engine added (brown default, green/beige entries, not exposed in Settings per user).
- Tasbih restored to the approved gold tick-ring design (user: 'ارجع لده حلو اوي'). More page re-architected: search, 4 sections, 2-col tiles, unified gold icons.
- Home: hero 470->400px, prayer name/countdown scaled to proportion, hijri adjust +/- restored.
- More v3: 21 new custom SVG icons (More + nav), ornamented tiles, floating pill bottom nav with gold active capsule.
- More v5: prayer-rug icon, stronger star ornament, azkar category icons redrawn in same set.
- Smoke job: added mushaf UI taps/swipes with screenshots (10-14) for visual review; still needs eyes on artifacts.
- Full-screen player (lib/now_playing.dart): medallion, animated wave, RTL controls; mini player opens it. Web screenshot only, not emulator-tested.
- Adhan: scheduled prayer-time notification now uses channel adhan_v1 with raw sound adhan.ogg (setting adhan_sound, default on), tap opens cinematic AdhanPage; AdhanDiagnosticPage (permissions, exact alarms, channel, pending count) and Settings entries. PLACEHOLDER audio: Wikimedia Commons "Azan.ogg" by Andrewler, CC BY-SA 3.0/4.0 (share-alike, attribution needed). NOT approved for the final build; needs the user's choice of adhan recording. Untested on emulator.
- Oath overlay (native) redesigned dark brown/gold with Amiri/Tajawal, preview via Settings + CI smoke (out/20_oath_overlay.png). Needs CI screenshot review.
- Hijri calendar page (lib/pages/hijri_calendar.dart): month grid with Gregorian small numbers, fasting days, white days, 12 fixed occasions with countdown, in More > Worship. Offline, uses hijri package + the home adjust key. Occasion dates are the commonly cited ones (sighting can shift by a day).
- Zakat calculator + qada tracker pages (offline), registered in More.
- Dua clips (30, Algieba) bundled as assets/audio/duas, listen button on azkar cards (5.7MB).
- Adhan: Kiwifu set (8 regular + 4 Fajr voices, own Fajr picker), archive.org set dropped; reading plan page.
- Prophet story clips (Opus 24k) bundled with ClipButton; seerah wiring ready.
- All 144 prophet clips bundled (Opus 24k).
