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

## Next (in priority order)
- [ ] HomeTracker widget on Home (prayer tracker checkboxes) — currently missing placeholder
- [ ] Daily ayah copy/share actions
- [ ] Quran screen (mushaf, 1482-line original, moshaf.json data)
- [ ] Azkar, Tasbih, Rankings screens
- [ ] MoreMenu + Settings (810-line original)
- [ ] Fullscreen screens: Asma, Reciters, SpeedReader, EgyptianRadio, Qibla, Hadith, IslamicHistory, ProphetStories, IslamicQuizzes, Sunnah, IslamicTV, HifzTest, WuduGuide, LearnPrayer
- [ ] Data assets: public/data/*.json (55MB hadith/history/prophets/moshaf) — copy when the owning screen is built
- [ ] Android build + APK

## Screenshot loop
flutter build web --release --no-wasm-dry-run → serve build/web →
google-chrome --headless=new --window-size=390,844 --virtual-time-budget=15000 --screenshot=... "http://localhost:PORT/?demo=1"
