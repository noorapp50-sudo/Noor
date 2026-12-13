# نور — Noor | رفيق المسلم

تطبيق أندرويد إسلامي شامل، مكتوب بـ Flutter. الواجهة عربية RTL بالكامل.

---

## ١. المشروع ده إيه

تطبيق نور بيجمع في مكان واحد:

- **مواقيت الصلاة والأذان**: حساب المواقيت، أذان بخلفيات مختلفة لكل صلاة، تنبيهات، Prayer guard.
- **القرآن الكريم**: المصحف كامل (604 صفحة) بخطوط QCF، تلاوات لأكثر من 30 قارئ، بحث في القرآن، تفسير ميسر وجلالين، خطة ختمة، قارئ تدبر، اختبار حفظ (6236 آية).
- **الأذكار والسبحة**: أذكار الصباح والمساء والأدعية، سبحة إلكترونية بأنواع متعددة، ويدجت سبحة.
- **القبلة**: بوصلة باتجاه الكعبة.
- **الحديث والسنّة**: 6 كتب حديث (البخاري، مسلم، أبو داود، الترمذي، النسائي، ابن ماجه)، سنن النبي ﷺ، حديث اليوم.
- **التاريخ والقصص**: التاريخ الإسلامي (من السيرة للدولة العثمانية)، قصص الأنبياء لابن كثير.
- **التعلّم**: تعلم الصلاة (14 خطوة)، الوضوء (10 خطوات)، الاختبارات الإسلامية (5820 سؤال).
- **أدوات**: التقويم الهجري، حاسبة الزكاة، قضاء الفوائت، أسماء الله الحسنى (99)، الراديو والتلفزيون الإسلامي، التصنيفات (rankings).
- **ويدجت الشاشة الرئيسية**: 4 أنواع (الصلاة القادمة، مواقيت الصلاة، آية اليوم، السبحة).

**لمين:** مستخدم عربي مسلم على أندرويد، والتطبيق شغّال أوفلاين. الحاجات الكبيرة اللي مش جوّه الـAPK (خطوط المصحف 604 خط وملفات الصوت) بتتنزّل مرة واحدة من GitHub Releases لما المستخدم يطلبها (`flutter_app/lib/asset_packs.dart`).

**المعرّفات:**

| الباكدج | بيستخدم إمتى | البيانات |
| --- | --- | --- |
| `com.noor.noor` | نسخة الشيب النهائية (`-PshipId=true`) — بتحدّث التطبيق الأصلي في مكانه | بيانات التطبيق الأصلي |
| `com.noor.noor.flutter` | كل نسخ الاختبار — بتتثبت جنب التطبيق الأصلي | بيانات منفصلة تماماً |

اسم التطبيق على الجهاز: **نور** (`flutter_app/android/app/src/main/AndroidManifest.xml`).

الإصدار الحالي في `flutter_app/pubspec.yaml`: `3.5.0-test21+26`.

---

## ٢. الفروع

| الفرع | إيه اللي فيه | الحالة |
| --- | --- | --- |
| `main` | التطبيق القديم: React + TypeScript + Vite + Capacitor. السورس في `artifacts/noor/`، مشروع أندرويد في `android/`، مشروع iOS في `ios/`، shared packages في `lib/`، وAPI صغير في `api/` و`artifacts/api-server/`. 480 ملف. | **مرجع فقط**. ممنوع الدفع عليه ومش بيتبني منه أي نسخة جديدة. |
| `fixsrc` | فرع الشغل الحالي: تطبيق فلاتر في `flutter_app/`. 2751 ملف. | **الفرع اللي كل الشغل عليه**. البيلدات النهائية بتطلع منه. |
| `flutter-rebuild` | كان نسخة متطابقة من `fixsrc` (نفس الشجرة بالحرف). | **اتمسح** من الريموت بتاريخ 2026-12-13. |

الفرع الافتراضي على GitHub: `main`.

---

## ٣. التقنيات والهيكل

| الحاجة | الإصدار / التفاصيل |
| --- | --- |
| Flutter | 3.50.2 (channel stable) في الـCI |
| Dart SDK | `^3.9.0` |
| Android `compileSdk` | 37 |
| Java | 17 في المشروع، 21 في الـCI |
| Gradle | `org.gradle.jvmargs=-Xmx512m` (متظبط لصندوق صغير، الـCI بيرفعها لـ4g) |
| applicationId | `com.noor.noor` أو `com.noor.noor.flutter` (شوف فوق) |

**أهم الـ dependencies** (`flutter_app/pubspec.yaml`): `flutter_localizations`، `adhan` (path package جوّه `flutter_app/packages/adhan`)، `audioplayers`، `video_player`، `flutter_local_notifications` + `timezone`، `geolocator`، `flutter_compass`، `shared_preferences`، `http`، `crypto`، `archive`، `path_provider`، `image_picker`، `file_picker`، `share_plus`، `url_launcher`، `hijri`، `intl`، `flutter_svg`.

**هيكل `flutter_app/`:**

| المسار | إيه فيه |
| --- | --- |
| `lib/` | 67 ملف Dart، حوالي 33 ألف سطر. `main.dart`، `shell.dart` (التنقل)، `theme.dart`، `state.dart`، خدمات (أذان، صوت، إشعارات، ويدجت، تنزيلات، باك أب). |
| `lib/pages/` | 29 شاشة: home، quran، mushaf، azkar، tasbih، qibla، adhan، hadith، islamic_history، prophet_stories، quizzes، radio، tv، more… |
| `assets/` | الأصول (شوف القسم ٥). |
| `test/` | اختبارات الوحدة + golden tests. |
| `android/` | مشروع أندرويد: `app/build.gradle.kts`، manifest، الويدجت. |
| `ci/` | سكربتات smoke/preview/install-over. |
| `tool/` | أدوات مساعدة (فحص الحزم، قياس أول تشغيل، mockups للويدجت). |
| `packages/adhan/` | نسخة `adhan` المعدّلة كـ path dependency. |
| `docs/` | `adhan-backgrounds.md`. |
| `web/` | ملفات الويب البسيطة. |

---

## ٤. إزاي تبني

**محلياً:**

```bash
cd flutter_app
flutter pub get
flutter analyze lib
flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64,android-x64
```

- الأوامر دي بتطلع APK للاختبار (`com.noor.noor.flutter`).
- نسخة الشيب اللي بتحدّث التطبيق الأصلي: نفس الأمر مع `-PshipId=true`، ومحتاجة مفتاح الريليز الحقيقي (شوف القسم ٨).
- المخرجات في `flutter_app/build/app/outputs/flutter-apk/`.

**الـCI — `.github/workflows/build-flutter.yml`:**

- بيتشغّل بـ **workflow_dispatch** بس (زرار يدوي من تبويب Actions)، وله input اختياري اسمه `version` (الافتراضي `3.5`).
- بيعمل: checkout → Java 21 → Flutter 3.50.2 → `flutter pub get` → `flutter analyze lib` → يظبط ذاكرة Gradle للـrunner → يفكّ مفتاح التوقيع التجريبي من الـsecret `NOOR_DEBUG_KEYSTORE_BASE64` → `flutter build apk --release --split-per-abi` → فحص ABIs → يرفع النواتج.
- الـAPK بينزل في مكانين: **draft release** باسم تاج `apk-<version>`، و**artifact** باسم `noor-arm64-<version>` (فيه arm64-v8a وarmeabi-v7a وx86_64).
- ملاحظة: خطوة التحليل مكتوبة `flutter analyze lib || true`، يعني فشلها مش بيوقف الـrun — لازم تقرا اللوج.

---

## ٥. الأصول (`flutter_app/assets/`)

| المجلد | الحجم | إيه فيه |
| --- | --- | --- |
| `data/` | 59 MB | 59 ملف JSON: 6 كتب حديث (+ ملف meta)، تاريخ إسلامي (راشدون/أموي/عباسي/مملوكي/عثماني/سيرة/ما قبل)، قصص 24 نبي، quizzes، تفسير ميسر وجلالين، `quran-uthmani-full.json`، `quran-search.json`، `moshaf.json`، `mushaf_qcf.json`، `sunnah.json`، `tasbih_types.json`، `daily-hadith.json`. |
| `mushaf/` | 27 MB | صفحات المصحف: `frames/` (26 MB صور الصفحات + `rects.json`)، `markers/`، `medallions/`، وملفات JSON لكل صفحة. |
| `images/` | 24 MB | خلفيات، شخصيات الماسكوت (ولد/بنت بposes وexpressions)، شاشات الصلاة والوضوء والأذان، قصص، أعلام، شعارات التطبيق. |
| `fonts/` | 4.6 MB | Amiri، AmiriQuran، ArefRuqaa، ElMessiri، IBM Plex Sans Arabic (بيتسجّل باسم عائلة `Tajawal`)، Lalezar، ReemKufi، Scheherazade New، ومجلد `qcf2/` لخطوط صفحات المصحف. |
| `icons/` | 324 KB | أيقونات SVG للتنقل و`brand/`. |
| `licenses/` | 12 KB | تراخيص خطوط KFGQPC وإشعار المصحف. |

كل مجلد مذكور في `pubspec.yaml` تحت `assets:` بيتبني جوّه الـAPK. اللي مش مذكور مش بيتشحن (زي `mushaf/medallions/`).

الأصول الكبيرة اللي **مش** جوّه الـAPK (خطوط QCF الكاملة + الصوت) بتتنزّل من `https://github.com/noorapp50-sudo/noor-builds/releases/download/assets-v1/` ويتحقق منها بـSHA-256 قبل فك الضغط.

---

## ٦. الاختبارات

- `flutter_app/test/`: 13 اختبار وحدة (مواقيت الصلاة، المناطق الزمنية، السبحة، الباك أب، الترقية من النسخة القديمة، الأصول…).
- `flutter_app/test/golden/`: 44 ملف اختبار golden بيقارنوا الشاشات بصور مرجعية.

**مهم:** صور الـgolden (617 صورة، كانت 668 MB) **اتشالت** من المستودع في تنظيف 2026-12-13، لأنها بتتولد من الكود. ملفات الاختبار نفسها موجودة. لإعادة توليد الصور:

```bash
cd flutter_app
flutter test test/golden --update-goldens
```

من غير الصور، `flutter test` هيفشل في اختبارات الـgolden لحد ما تتولد من جديد. `flutter build` مش متأثر.

---

## ٧. التاجات

| التاج | التاريخ | على إيه |
| --- | --- | --- |
| `v3.2` | 2026-07-16 | التطبيق القديم: إضافة شاشة Accessibility + إصدار 3.2 |
| `v3.3` | 2026-07-23 | التطبيق القديم: إصلاح إفصاح AccessibilityService + إصدار 3.3 |
| `v3.3.0-flutter` | 2026-12-07 | أول نسخة فلاتر: applicationId جنب بعض |
| `v3.4.0-flutter` | 2026-12-08 | فلاتر 3.4: تحسين قراءة الصفحة الرئيسية، شبكة "المزيد" |
| `v3.5.0-test-2` | 2026-12-09 | workflow البناء (compile-only) |
| `v3.5.0-test-3` | 2026-12-09 | نفس الكوميت بتاع test-2 |

التاجات `v3.2` و`v3.3` بتاعة التطبيق القديم (React)، والباقي بتاع فلاتر.

---

## ٨. حالة التوقيع

- **مفتاح الريليز الأصلي مش موجود في المستودع** ولا في أي secret على حساب GitHub الحالي: مفيش أي `*.jks` أو `*.keystore` في الشجرة (و`.gitignore` بيستثنيهم أصلاً).
- نسخ الاختبار بتتوقّع بمفتاح تجريبي **ثابت** (debug keystore) موجود كـ secret اسمه `NOOR_DEBUG_KEYSTORE_BASE64`، عشان كل نسخة جديدة تتثبت فوق اللي قبلها من غير ما المستخدم يعمل uninstall. المفتاح ده مش مفتاح الريليز ومش هوية التطبيق على Google Play.
- نسخة الشيب (`-PshipId=true`) بتقرا التوقيع من `-Pandroid.injected.signing.*` (شوف `flutter_app/android/app/build.gradle.kts`). من غير مفتاح الريليز الأصلي، النسخة دي هتتوقّع بمفتاح الـdebug وGoogle Play هيرفضها كتحديث للتطبيق المنشور.

---

## ٩. الباك أب

قبل `rewrite` للتاريخ في 2026-12-13 اتعمل باك أب كامل للمستودع بحالته القديمة:

- **مكانه:** Google Drive → فولدر `Noor-full-backup-2026-12-13` (حساب seifk5893@gmail.com).
- **المحتوى:** 58 جزء باسم `noor-full-2026-12-13.bundle.part000` … `part057` (كل جزء 25 MB) + ملف `README-restore-noor-backup.txt`.
- **الحجم الكلي:** 1,508,679,155 بايت.
- **فيه إيه:** كل الفروع وكل التاجات بالتاريخ الكامل قبل التنظيف، بما فيها صور الـgolden والتطبيق القديم على فرعي فلاتر.

**خطوات الاسترجاع:**

```bash
cat noor-full-2026-12-13.bundle.part* > noor-full.bundle
git bundle verify noor-full.bundle
git clone noor-full.bundle Noor-restored
```

**لو احتجت ترجّعه على GitHub** (خطة رجوع، مش خطوة عادية — والـpush بيمسح التاريخ الحالي ويستبدله):

1. استرجع الـbundle محلياً بالأوامر اللي فوق، واتأكد إن الكلون سليم:
   `git log --all --oneline | head` و`git fsck --no-progress`.
2. راجع الفرق بين الـrefs قبل أي push: قارن `git for-each-ref --format='%(refname) %(objectname)'` في النسخة المسترجعة مع `git ls-remote https://github.com/noorapp50-sudo/Noor.git`. أي فرع أو تاج موجود على الريموت ومش في الباك أب لازم ياخد قرار قبله.
3. الاسترجاع نفسه بـ**push صريح لكل فرع/تاج** بعد موافقة، مش بـmirror:

```bash
git push --force https://github.com/noorapp50-sudo/Noor.git refs/heads/main:refs/heads/main
git push --force https://github.com/noorapp50-sudo/Noor.git refs/heads/fixsrc:refs/heads/fixsrc
git push --force https://github.com/noorapp50-sudo/Noor.git refs/tags/v3.2:refs/tags/v3.2
# … وكل تاج بالاسم، واحد واحد
```

**ممنوع `git push --mirror` في الاسترجاع:** بيبعت كل الـrefs المحلية وبيحذف من الريموت أي ref مش موجود في النسخة المحلية، فممكن يمسح فروع أو تاجات اتعملت بعد تاريخ الباك أب.

---

## ١٠. قواعد ثابتة

1. **مفيش دفع على `main`.** الفرع ده مرجع للتطبيق القديم وبيتقرأ بس.
2. **البيلدات النهائية بتطلع من `fixsrc` بس.**
3. **أي محاكاة أو تجارب أو سكرين شوتس تروح على حساب `nooremulatorci`**، مش على `noorapp50-sudo`.
4. مفيش force-push على أي فرع من غير باك أب جديد الأول.
5. أي حذف لأصول أو ملفات لازم يتأكد إنها مش مسجّلة في `pubspec.yaml` ولا مستخدمة في الكود، وبعده بيلد ناجح.

---

## ١١. آخر تنظيف (2026-12-13)

| الفرع | ZIP قبل | ZIP بعد | ملفات قبل | ملفات بعد |
| --- | --- | --- | --- | --- |
| `main` | 21,916,882 بايت | 21,802,929 بايت | 570 | 480 |
| `fixsrc` | 787,745,408 بايت | 74,393,995 بايت | 3938 | 2751 |

اللي اتشال من `fixsrc`: صور الـgolden (668 MB)، `artifacts/` (62 MB، نسخة التطبيق القديم)، `attached_assets/`، سورس التطبيق القديم كله (lib، api، android، ios، electron، scripts…)، والـworkflows بتاعته. كل ده لسه موجود على `main`.

وبعد كده اتعمل `git filter-repo` على التاريخ كله: حجم المستودع المحلي 1.5 GB → 255 MB، وإجمالي بايتات الملفات في التاريخ 0.99 GB → 0.39 GB. أكبر ملف باقي في التاريخ 8.7 MB (`hadith-sahih-bukhari.json` المستخدم فعلاً).

فرع `flutter-rebuild` (كان نسخة مكررة من `fixsrc`) اتمسح من الريموت في نفس اليوم.

**ملاحظة على رقم المساحة:** الرقم اللي GitHub بيعرضه للمستودع (API size) ممكن يفضل كبير مؤقتاً بعد الـrewrite، لأن الأوبجكتس القديمة بتفضل على السيرفر لحد ما GitHub يعملها garbage collection على جدوله هو. الكلون الجديد بياخد التاريخ النضيف بس، فالحجم اللي بيوصل للمستخدم فعلياً هو الحجم النضيف.
