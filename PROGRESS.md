
## SpeedReader (قارئ التدبر الذكي) — done Dec 7 ~03:56 EET
- lib/pages/speed_reader.dart: full port. Select phase lists all 114 surahs; read phase shows word-by-word playback with diacritics stripped display, live stats (word i/total, surah minutes, total min:sec), WPM slider 20-500, play/pause/next/prev/next-ayah/prev-ayah controls, bookmark toggle, resume banner, completion celebration.
- Uses quran-uthmani-full.json words; progress persisted via speed_reader_progress key; resumes last position.
- Note: original reads local quran json with words arrays; ours matches.
