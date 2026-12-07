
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
