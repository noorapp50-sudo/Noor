import 'package:flutter_svg/flutter_svg.dart';

import '../shell.dart';
import '../ui_kit.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app_scope.dart';
import '../icons.dart';
import '../state.dart';
import '../theme.dart';
import '../character_coach.dart';
import 'settings.dart';
import 'asma.dart';
import 'hijri_calendar.dart';
import 'worship_tools.dart';
import 'adhan.dart';
import 'notif_settings.dart';
import 'sunnah.dart';
import 'prophet_stories.dart';
import 'rankings.dart';
import 'story_viewer.dart';
import 'dart:convert';
import 'islamic_history.dart';
import 'wudu.dart';
import 'learn_prayer.dart';
import 'qibla.dart';
import 'hadith.dart';
import 'quizzes.dart';
import 'radio.dart';
import 'tv.dart';
import 'reciters.dart';
import 'speed_reader.dart';
import 'hifz_test.dart';

/// المزيد — 1:1 port of MoreMenu.tsx
class MorePage extends StatefulWidget {
  const MorePage({super.key});
  @override
  State<MorePage> createState() => _MorePageState();
}

class _MorePageState extends State<MorePage> {
  String _q = '';
  static final _menu = <(String, String, String, List<Color>)>[
    // icon, label, desc, gradient
    (NoorIcons.prayerSteps, 'تعلم الصلاة', 'خطوات الصلاة كاملة بالنص والتشكيل والشرح • ${arNum(14)} خطوة', [NoorColors.border, NoorColors.border]),
    (NoorIcons.wudu, 'الوضوء', 'دليل مفصل لأركان وسنن الوضوء • ${arNum(10)} خطوات', [Color(0xFF1E4D7B), NoorColors.secondary]),
    (NoorIcons.hifz, 'اختبار الحفظ', 'اختبر حفظك لكل آيات القرآن الكريم • ${arNum(6236)} آية', [NoorColors.border, NoorColors.bg]),
    (NoorIcons.hadith, 'الأحاديث الشريفة', 'أحاديث النبي ﷺ من كبار المصادر', [NoorColors.border, NoorColors.border]),
    (NoorIcons.scroll, 'التاريخ الإسلامي', 'من السيرة النبوية حتى الدولة العثمانية', [NoorColors.border, NoorColors.panel2]),
    (NoorIcons.islamicStar, 'قصص الأنبياء', 'قصص الأنبياء لابن كثير • تحقيق د. مصطفى عبد الواحد', [NoorColors.border, NoorColors.card]),
    (NoorIcons.shieldHeart, 'سنن النبي ﷺ', 'اقتداءً بهدي المصطفى في يومك', [NoorColors.border, NoorColors.card]),
    (NoorIcons.quranBook, 'الاختبارات الإسلامية', '${arNum(5820)} سؤال في ${arNum(6)} تخصصات شرعية', [Color(0xFF3A1A5C), NoorColors.card]),
    (NoorIcons.qiblaCompass, 'تحديد القبلة', 'بوصلة ذكية لاتجاه الكعبة المشرفة', [Color(0xFF1E4D7B), NoorColors.secondary]),
    (NoorIcons.radio, 'الإذاعات الإسلامية', 'إذاعة القرآن الكريم وكبار القراء', [NoorColors.border, NoorColors.border]),
    (NoorIcons.tv, 'القنوات الإسلامية', 'بث مباشر لقناة القرآن والسنة وغيرها', [NoorColors.secondary, NoorColors.bg]),
    (NoorIcons.moon, 'التقويم الهجري', 'الشهور والمناسبات والأيام البيض', [NoorColors.border, NoorColors.card]),
    (NoorIcons.scroll, 'حاسبة الزكاة', 'احسب زكاة مالك بالنصاب • بلا إنترنت', [NoorColors.border, NoorColors.panel2]),
    (NoorIcons.prayerSteps, 'قضاء الفوائت', 'تتبّع صلواتك وصيامك الفائت وسدّده', [Color(0xFF1E4D7B), NoorColors.secondary]),
    (NoorIcons.quranBook, 'خطة القراءة والختمة', 'ورد يومي يوصلك لختمة القرآن في المدة التي تختارها', [NoorColors.border, NoorColors.border]),
    (NoorIcons.islamicStar, 'أسماء الله الحسنى', '${arNum(99)} اسماً مع معانيها وشرحها', [NoorColors.accentDeep, NoorColors.border]),
    (NoorIcons.headphones, 'القراء والاستماع', 'استمع للقرآن كاملاً بأصوات كبار القراء', [NoorColors.border, NoorColors.secondary]),
    (NoorIcons.smartReader, 'قارئ التدبر الذكي', 'تدبر القرآن كلمةً بكلمة', [NoorColors.border, NoorColors.panel]),
  ];

  static final _features = <(String, String, List<Color>)>[
    (NoorIcons.quranBook, 'القرآن الكريم كاملاً', [NoorColors.border, NoorColors.border]),
    (NoorIcons.headphones, '+٣٠ قارئاً عالمياً', [NoorColors.border, NoorColors.secondary]),
    (NoorIcons.duaHands, 'الأذكار والأدعية', [NoorColors.border, NoorColors.border]),
    (NoorIcons.navTasbih, 'السبحة الإلكترونية', [NoorColors.accentDeep, NoorColors.border]),
    (NoorIcons.hadith, 'الأحاديث — ٦ كتب', [NoorColors.border, NoorColors.secondary]),
    (NoorIcons.scroll, 'تفسير ميسر', [NoorColors.border, NoorColors.border]),
    (NoorIcons.islamicStar, 'أسماء الله الحسنى', [NoorColors.accentDeep, NoorColors.border]),
    (NoorIcons.qiblaCompass, 'بوصلة القبلة', [Color(0xFF1E4D7B), NoorColors.secondary]),
    (NoorIcons.radio, 'الراديو والتلفزيون', [NoorColors.border, NoorColors.border]),
    (NoorIcons.scroll, 'التاريخ الإسلامي', [NoorColors.border, NoorColors.panel2]),
    (NoorIcons.islamicStar, 'قصص الأنبياء — ٢٤ نبياً', [NoorColors.border, NoorColors.panel2]),
    (NoorIcons.smartReader, '+٥٨٢٠ سؤال إسلامي', [NoorColors.border, NoorColors.panel]),
    (NoorIcons.hifz, 'اختبار الحفظ', [NoorColors.border, NoorColors.card]),
    (NoorIcons.prayerSteps, 'تعلم الصلاة والوضوء', [NoorColors.border, NoorColors.card]),
    (NoorIcons.smartReader, 'القراءة السريعة', [NoorColors.border, NoorColors.secondary]),
    (NoorIcons.moon, 'وضع ليلي + خلفيات', [NoorColors.border, NoorColors.card]),
  ];

  @override
  void initState() {
    super.initState();
    // Screenshot/demo helper: ?page=settings opens the settings screen.
    final demo = Uri.base.queryParameters['page'];
    if (demo == 'settings') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => SettingsPage(state: AppScope.of(context))));
        }
      });
    } else if (demo == 'qibla') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context)
              .push(MaterialPageRoute(
                  builder: (_) => QiblaPage(state: AppScope.of(context))));
        }
      });
    } else if (demo == 'learnprayer') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const LearnPrayerPage()));
        }
      });
    } else if (demo == 'wudu') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const WuduPage()));
        }
      });
    } else if (demo == 'rankings') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).push(
              MaterialPageRoute(
                  builder: (_) => const ShellChild(page: RankingsPage())));
        }
      });
    } else if (demo == 'history') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const IslamicHistoryPage()));
        }
      });
    } else if (demo == 'stories') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ProphetStoriesPage()));
        }
      });
    } else if (demo == 'storyview') {
      // Screenshot helper: open the story viewer on one event, e.g.
      // ?page=storyview&sid=adam&sidx=2
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final qq = Uri.base.queryParameters;
        final sid = qq['sid'] ?? 'adam';
        final idx = int.tryParse(qq['sidx'] ?? '') ?? 2;
        try {
          final raw = await rootBundle.loadString('assets/data/prophet-$sid.json');
          final ev = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
          var name = sid;
          try {
            final meta = (jsonDecode(await rootBundle.loadString('assets/data/prophets-meta.json')) as List)
                .cast<Map<String, dynamic>>();
            name = meta.firstWhere((m) => m['id'] == sid, orElse: () => {'name': sid})['name'] as String;
          } catch (_) {}
          if (!mounted) return;
          Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => StoryViewerPage(
                    prophetId: sid,
                    prophetName: name,
                    events: ev,
                    start: idx,
                    audioDir: 'audio/prophets',
                    audioKey: (e) =>
                        'audio/prophets/${e['prophet']}_${(e['id'] as num).toInt().toString().padLeft(2, '0')}.ogg',
                    imageKey: (e) {
                      final n = (e['id'] as num).toInt();
                      return '${e['prophet']}_${(n == 1 ? 2 : n).toString().padLeft(2, '0')}';
                    },
                    readPrefix: 'noor_story_read_$sid',
                  )));
        } catch (_) {}
      });
    } else if (demo == 'zakat' || demo == 'qada' || demo == 'plan') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => ShellChild(
                  page: demo == 'zakat'
                      ? const ZakatPage()
                      : demo == 'qada'
                          ? const QadaPage()
                          : const ReadingPlanPage())));
        }
      });
    } else if (demo == 'notifsettings') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => NotifSettingsPage(state: AppScope.of(context))));
        }
      });
    } else if (demo == 'adhanvoices' || demo == 'fajrvoices') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => AdhanVoicePage(fajr: demo == 'fajrvoices')));
        }
      });
    } else if (demo == 'hijri') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => const ShellChild(page: HijriCalendarPage())));
        }
      });
    } else if (demo == 'sunnah') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const SunnahPage()));
        }
      });
    } else if (demo == 'asma') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const AsmaPage()));
        }
      });
    } else if (demo == 'hadith') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          final book = Uri.base.queryParameters['book'];
          Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => HadithPage(initialBookSlug: book)));
        }
      });
    } else if (demo == 'quizzes') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          final cat = int.tryParse(Uri.base.queryParameters['quizcat'] ?? '');
          Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => QuizzesPage(initialCategoryId: cat)));
        }
      });
    } else if (demo == 'radio') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const RadioPage()));
        }
      });
    } else if (demo == 'tv') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TvPage()));
        }
      });
    } else if (demo == 'reciters') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const RecitersPage()));
        }
      });
    } else if (demo == 'hifz') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          final q = Uri.base.queryParameters;
          Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => HifzTestPage(
                    demoScreen: q['hscreen'],
                    demoSurah: int.tryParse(q['hsurah'] ?? '') ?? 1,
                    demoTest: int.tryParse(q['htest'] ?? '') ?? 0,
                  )));
        }
      });
    } else if (demo == 'speedreader') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          final s = int.tryParse(Uri.base.queryParameters['srsurah'] ?? '');
          Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => SpeedReaderPage(initialSurah: s)));
        }
      });
    } else if (demo == 'share') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showShareSheet(context);
      });
    }
  }

  void _openSection(String title) {
    final Widget page = switch (title) {
      'أسماء الله الحسنى' => const AsmaPage(),
      // These four are additions the original does not have, so they follow the
      // shell's own rule: a screen reached from المزيد keeps the bar.
      'التقويم الهجري' => const ShellChild(page: HijriCalendarPage()),
      'حاسبة الزكاة' => const ShellChild(page: ZakatPage()),
      'قضاء الفوائت' => const ShellChild(page: QadaPage()),
      'خطة القراءة والختمة' => const ShellChild(page: ReadingPlanPage()),
      'سنن النبي ﷺ' => const SunnahPage(),
      'قصص الأنبياء' => const ProphetStoriesPage(),
      'التاريخ الإسلامي' => const IslamicHistoryPage(),
      'الوضوء' => const WuduPage(),
      'تعلم الصلاة' => const LearnPrayerPage(),
      'تحديد القبلة' => QiblaPage(state: AppScope.of(context)),
      'الأحاديث الشريفة' => const HadithPage(),
      'الأحاديث — ٦ كتب' => const HadithPage(),
      'الاختبارات الإسلامية' => const QuizzesPage(),
      'الإذاعات الإسلامية' => const RadioPage(),
      'القنوات الإسلامية' => const TvPage(),
      'القراء والاستماع' => const RecitersPage(),
      'قارئ التدبر الذكي' => const SpeedReaderPage(),
      'اختبار الحفظ' => const HifzTestPage(),
      _ => _MissingSectionPage(title: title),
    };
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  void _showShareSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ShareChooserSheet(),
    );
  }

  Future<void> _editName(AppState state) async {
    final current = state.profile?.name ?? '';
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditNameSheet(currentName: current),
    );
    if (result != null && result.trim().isNotEmpty && result != current) {
      final p = state.profile!;
      await state.saveProfile(UserProfile(
          name: result.trim(), gender: p.gender, governorate: p.governorate));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final profile = state.profile;
    final dark = context.isDark;
    const taj = TextStyle(fontFamily: 'Tajawal');

    final q = _q.trim();
    bool hit(int i) => q.isEmpty || _menu[i].$2.contains(q) || _menu[i].$3.contains(q);
    Widget section(String title, List<String> labels) {
      final idx = [for (var i = 0; i < _menu.length; i++) if (labels.contains(_menu[i].$2) && hit(i)) i];
      if (idx.isEmpty) return const SizedBox.shrink();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
          child: Row(children: [
            Container(width: 4, height: 16, decoration: BoxDecoration(color: NoorColors.primary, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 8),
            Text(title, style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 16, color: NoorColors.goldInk)),
          ]),
        ),
        LayoutBuilder(builder: (ctx, c) {
          final w = (c.maxWidth - 10) / 2;
          final h = w / 1.22;
          Widget tile(int i, double width) => SizedBox(
              width: width,
              height: h,
              child: _Tile(icon: _menu[i].$1, label: _menu[i].$2, desc: _menu[i].$3, onTap: () => _openSection(_menu[i].$2)));
          return Wrap(spacing: 10, runSpacing: 10, children: [
            for (var k = 0; k < idx.length; k++)
              tile(idx[k], (idx.length.isOdd && k == idx.length - 1) ? c.maxWidth : w),
          ]);
        }),
      ]);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 40, 16, 110),
      children: [
        Text('المزيد',
            style: TextStyle(
                fontFamily: 'NoorDisplay', fontSize: 30, height: 1.5, color: NoorColors.goldInk)),
        const SizedBox(height: 12),
        if (profile != null)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.noorCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.noorBorder),
              boxShadow:  [
                BoxShadow(color: Color(0x14000000), blurRadius: 4)
              ],
            ),
            child: Row(children: [
              CircleAvatar(
                radius: 20,
                backgroundColor:
                    NoorColors.primary.withValues(alpha: 0.2),
                child: Text(
                  profile.name.isEmpty ? '؟' : profile.name[0],
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontWeight: FontWeight.bold,
                      color: NoorColors.primary),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Flexible(
                          child: Text(profile.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16)),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () => _editName(state),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color:  NoorColors.accent.withValues(alpha: 0.12),
                            ),
                            child:  Icon(Icons.edit,
                                size: 12, color: NoorColors.accent.withValues(alpha: 0.7)),
                          ),
                        ),
                      ]),
                      Text(profile.governorate.name,
                          overflow: TextOverflow.ellipsis,
                          style: taj.copyWith(
                              fontSize: 12, color: context.noorMutedFg)),
                    ]),
              ),
            ]),
          ),
        Container(
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(color: context.noorCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: context.noorBorder)),
          child: Row(children: [
            Icon(Icons.search, size: 20, color: context.noorMutedFg),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                onChanged: (v) => setState(() => _q = v),
                style: const TextStyle(fontFamily: 'Tajawal', fontSize: 14),
                decoration: InputDecoration(border: InputBorder.none, hintText: 'ابحث في كل الأقسام', hintStyle: TextStyle(fontFamily: 'Tajawal', fontSize: 14, color: context.noorMutedFg)),
              ),
            ),
          ]),
        ),
        section('العبادة', ['تعلم الصلاة', 'الوضوء', 'تحديد القبلة', 'التقويم الهجري', 'حاسبة الزكاة', 'قضاء الفوائت', 'أسماء الله الحسنى']),
        section('القرآن', ['خطة القراءة والختمة', 'القراء والاستماع', 'قارئ التدبر الذكي', 'اختبار الحفظ']),
        section('العلم والمعرفة', ['الأحاديث الشريفة', 'سنن النبي ﷺ', 'قصص الأنبياء', 'التاريخ الإسلامي', 'الاختبارات الإسلامية']),
        section('الإذاعة والبث', ['الإذاعات الإسلامية', 'القنوات الإسلامية']),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
          child: Row(children: [
            Container(width: 4, height: 16, decoration: BoxDecoration(color: NoorColors.primary, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 8),
            Text('التطبيق', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 16, color: NoorColors.goldInk)),
          ]),
        ),
        _MenuCard(
          materialIcon: Icons.share,
          label: 'الدال على الخير كفاعله',
          desc: 'أرسل التطبيق لأحبابك لكي نتشارك الأجر',
          gradient:  [NoorColors.border, NoorColors.border],
          onTap: () => _showShareSheet(context),
        ),
        _MenuCard(
          materialIcon: Icons.star,
          label: 'قيّمنا وادعمنا',
          desc: 'رأيك يساعدنا على تطوير "Noor App"',
          gradient:  [Color(0xFFF59E0B), NoorColors.border],
          onTap: () => launchUrl(
              Uri.parse('https://noor-web-api-server.vercel.app/#reviews'),
              mode: LaunchMode.externalApplication),
        ),
        _MenuCard(
          materialIcon: Icons.settings_suggest_outlined,
          label: 'الخصائص',
          desc: 'الخلفية وحجم الخط وإعدادات التطبيق',
          gradient:  [NoorColors.border, NoorColors.border],
          // The original routes settings inside its shell, so the bar stays.
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => ShellChild(
                  page: SettingsPage(state: AppScope.of(context))))),
        ),
        _DarkModeCard(dark: dark, onToggle: () => state.setDark(!dark)),
        const SizedBox(height: 24),
        _AboutCard(features: _features),
      ],
    );
  }
}

/// A menu label with no screen behind it. It used to fall through to a page
/// that painted only the title in faded text, which reads as a placeholder.
class _MissingSectionPage extends StatelessWidget {
  final String title;
  const _MissingSectionPage({required this.title});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: noorPhotoBg(context.isDark ? NoorColors.bgDark : NoorColors.bgLight),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(title,
            style: const TextStyle(
                fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.info_outline_rounded,
                size: 40, color: NoorColors.primary),
            const SizedBox(height: 14),
            Text('القسم ده مش متاح في النسخة الحالية',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: context.noorFg)),
            const SizedBox(height: 8),
            Text('لو محتاجه، قولّنا وهنضيفه.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 12.5,
                    color: context.noorMutedFg)),
            const SizedBox(height: 18),
            TextButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: Text('رجوع',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: NoorColors.primary)),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final String icon, label, desc;
  final VoidCallback onTap;
  const _Tile({required this.icon, required this.label, required this.desc, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final c = NoorColors.primary;
    final dark = context.isDark;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: dark ? 0.35 : 0.06),
              blurRadius: 14,
              offset: const Offset(0, 6)),
          BoxShadow(color: c.withValues(alpha: 0.05), blurRadius: 12),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: c.withValues(alpha: dark ? 0.28 : 0.16)),
              // Light themes get one flat white surface; the gold wash only
              // reads as depth on the dark ones.
              color: dark ? null : context.noorCard,
              gradient: dark
                  ? LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [Color.lerp(context.noorCard, c, 0.16)!, context.noorCard, NoorColors.bgB],
                      stops: const [0, 0.55, 1],
                    )
                  : null,
            ),
            child: Stack(children: [
              Positioned.fill(
                  child: Opacity(
                      opacity: dark ? 1 : 0.5,
                      child: CustomPaint(painter: _TileOrnament(c)))),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: dark
                          ? [c.withValues(alpha: 0.35), c.withValues(alpha: 0.08)]
                          : [c.withValues(alpha: 0.14), c.withValues(alpha: 0.04)]),
                      border: Border.all(
                          color: NoorColors.accentSoft.withValues(alpha: dark ? 0.55 : 0.7),
                          width: 1.2),
                      boxShadow: [
                        BoxShadow(
                            color: c.withValues(alpha: dark ? 0.35 : 0.10),
                            blurRadius: 14)
                      ],
                    ),
                    child: Center(child: NoorIcon(icon, size: 30, color: NoorColors.goldInk)),
                  ),
                  const Spacer(),
                  Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 15.5)),
                  const SizedBox(height: 2),
                  Text(desc.split(' • ').first, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Tajawal', fontSize: 11, height: 1.3, color: context.noorMutedFg)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _TileOrnament extends CustomPainter {
  final Color c;
  _TileOrnament(this.c);
  @override
  void paint(Canvas canvas, Size s) {
    // big faint 8-point star at the top-left corner (RTL: far side from the icon)
    final ctr = Offset(s.width * 0.14, s.height * 0.16);
    final p = Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = c.withValues(alpha: 0.24);
    for (var k = 0; k < 2; k++) {
      final path = Path();
      for (var i = 0; i < 4; i++) {
        final a = math.pi / 2 * i + k * math.pi / 4 + math.pi / 4;
        final pt = ctr + Offset(math.cos(a), math.sin(a)) * 46;
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      path.close();
      canvas.drawPath(path, p);
    }
    canvas.drawCircle(ctr, 38, p);
    canvas.drawCircle(ctr, 24, p..color = c.withValues(alpha: 0.16));
    // inner hairline frame
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(5, 5, s.width - 10, s.height - 10), const Radius.circular(18)), Paint()..style = PaintingStyle.stroke..strokeWidth = 0.8..color = c.withValues(alpha: 0.12));
    // top sheen
    canvas.drawRect(Rect.fromLTWH(0, 0, s.width, s.height * 0.5), Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white.withValues(alpha: 0.05), Colors.transparent]).createShader(Rect.fromLTWH(0, 0, s.width, s.height * 0.5)));
    // gold hairline along the bottom
    final line = Paint()..shader = LinearGradient(colors: [Colors.transparent, c.withValues(alpha: 0.55), Colors.transparent]).createShader(Rect.fromLTWH(0, s.height - 2, s.width, 2));
    canvas.drawRect(Rect.fromLTWH(14, s.height - 1.5, s.width - 28, 1.5), line);
  }

  @override
  bool shouldRepaint(_TileOrnament o) => o.c != c;
}

class _MenuCard extends StatelessWidget {
  final String? icon;
  final IconData? materialIcon;
  final String label, desc;
  final List<Color> gradient;
  final VoidCallback onTap;
  const _MenuCard({
    this.icon,
    this.materialIcon,
    required this.label,
    required this.desc,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: context.noorCard,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: context.noorBorder.withValues(alpha: 0.4)),
            ),
            child: Row(children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [NoorColors.primary.withValues(alpha: 0.28), NoorColors.primary.withValues(alpha: 0.10)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow:  [
                    BoxShadow(color: Color(0x14000000), blurRadius: 4)
                  ],
                ),
                child: Center(
                  child: icon != null
                      ? NoorIcon(icon!, size: 24, color: NoorColors.goldInk)
                      : Icon(materialIcon, size: 22, color: NoorColors.goldInk),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label,
                          style: const TextStyle(
                              fontFamily: 'Tajawal',
                              fontWeight: FontWeight.bold,
                              fontSize: 16)),
                      Text(desc,
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 12,
                              color: context.noorMutedFg)),
                    ]),
              ),
              Icon(Icons.chevron_right_rounded,
                  size: 16,
                  color: context.noorMutedFg.withValues(alpha: 0.5)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _DarkModeCard extends StatelessWidget {
  final bool dark;
  final VoidCallback onToggle;
   _DarkModeCard({required this.dark, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: context.noorCard,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: context.noorBorder.withValues(alpha: 0.4)),
            ),
            child: Row(children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [NoorColors.primary.withValues(alpha: 0.28), NoorColors.primary.withValues(alpha: 0.10)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                    dark ? Icons.nightlight_round : Icons.wb_sunny,
                    color: kGold,
                    size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(dark ? 'الوضع الليلي' : 'الوضع النهاري',
                          style: const TextStyle(
                              fontFamily: 'Tajawal',
                              fontWeight: FontWeight.bold,
                              fontSize: 16)),
                      Text(
                          dark
                              ? 'اضغط للتبديل إلى النهاري'
                              : 'اضغط للتبديل إلى الليلي',
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 12,
                              color: context.noorMutedFg)),
                    ]),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 52,
                height: 28,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: dark
                      ?  LinearGradient(
                          colors: [NoorColors.border, NoorColors.border])
                      : null,
                  color: dark ? null : const Color(0x1F000000),
                  border: dark
                      ? null
                      : Border.all(
                          color: const Color(0x1A000000), width: 1.5),
                ),
                child: AnimatedAlign(
                  duration: const Duration(milliseconds: 300),
                  alignment:
                      dark ? Alignment.centerLeft : Alignment.centerRight,
                  child: Container(
                    width: 22,
                    height: 22,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration:  BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                            color: Color(0x40000000), blurRadius: 4)
                      ],
                    ),
                    child: Icon(
                      dark ? Icons.nightlight_round : Icons.wb_sunny,
                      size: 12,
                      color: dark
                          ?  NoorColors.border
                          : const Color(0xFFF59E0B),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Share chooser bottom sheet — 1:1 port of ShareChooserSheet.
class ShareChooserSheet extends StatefulWidget {
  const ShareChooserSheet({super.key});
  @override
  State<ShareChooserSheet> createState() => _ShareChooserSheetState();
}

class _ShareChooserSheetState extends State<ShareChooserSheet> {
  static const appUrl = 'https://noor-web-api-server.vercel.app';
  static const appTitle = 'تطبيق نُور - رفيقك الإسلامي الشامل';
  static const message = 'تطبيق نـــور - رفيقك الإسلامي الشامل 🌙\n\n'
      'النبي ﷺ قال: "الدال على الخير كفاعله". 🌸\n'
      'حمله من اللينك ده، وشاركه مع حبايبك عشان الأجر يعم ويزيد:\n'
      '🔗 $appUrl\n\n'
      'نسألكم الدعاء بظهر الغيب 🤲';

  bool _copied = false;
  bool _instaCopied = false;

  void _open(String url) {
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final encMsg = Uri.encodeComponent(message);
    final encUrl = Uri.encodeComponent(appUrl);
    final encTitle = Uri.encodeComponent(appTitle);

    final options = <_ShareOption>[
      _ShareOption('واتساب',  NoorColors.mutedFg, 'social_whatsapp',
          () => _open('https://wa.me/?text=$encMsg'),
          brand: 'assets/icons/brand/whatsapp.svg'),
      _ShareOption('فيسبوك',  NoorColors.border, 'social_facebook',
          () => _open('https://www.facebook.com/sharer/sharer.php?u=$encUrl&quote=$encMsg'),
          brand: 'assets/icons/brand/facebook.svg'),
      _ShareOption('تيليجرام',  NoorColors.border, 'social_telegram',
          () => _open('https://t.me/share/url?url=$encUrl&text=$encMsg'),
          brand: 'assets/icons/brand/telegram.svg'),
      _ShareOption('X (تويتر)', Colors.black, 'social_x',
          () => _open('https://twitter.com/intent/tweet?text=$encMsg&url=$encUrl'),
          brand: 'assets/icons/brand/x.svg'),
      _ShareOption('ماسنجر',  NoorColors.border, 'social_messenger',
          () => _open('https://www.facebook.com/dialog/send?link=$encUrl&app_id=291494417864&redirect_uri=$encUrl'),
          gradient:  [NoorColors.mutedFg, NoorColors.border, NoorColors.border, NoorColors.border],
          brand: 'assets/icons/brand/messenger.svg'),
      _ShareOption(_instaCopied ? 'تم النسخ!' : 'إنستجرام', null, 'social_instagram', brand: 'assets/icons/brand/instagram.svg',
          () async {
        await Clipboard.setData(const ClipboardData(text: appUrl));
        setState(() => _instaCopied = true);
        await Future.delayed(const Duration(milliseconds: 800));
        if (!mounted) return;
        setState(() => _instaCopied = false);
        _open('https://www.instagram.com/');
      }, gradient:  [
        NoorColors.border,
        NoorColors.border,
        NoorColors.border,
        NoorColors.border,
        NoorColors.border
      ]),
      _ShareOption('سناب شات',  NoorColors.fg, 'social_snapchat',
          () => _open('https://www.snapchat.com/scan?attachmentUrl=$encUrl'),
          darkIcon: true,
          brand: 'assets/icons/brand/snapchat.svg'),
      _ShareOption('لينكد إن',  NoorColors.border, 'social_linkedin',
          () => _open('https://www.linkedin.com/sharing/share-offsite/?url=$encUrl'),
          brand: 'assets/icons/brand/linkedin.png'),
      _ShareOption('البريد',  NoorColors.border, null,
          () => _open('mailto:?subject=$encTitle&body=$encMsg'),
          materialIcon: Icons.mail_outline),
      _ShareOption('رسالة SMS',  NoorColors.border, null,
          () => _open('sms:?body=$encMsg'),
          materialIcon: Icons.message_outlined),
      _ShareOption('مشاركة', NoorColors.primary, null, () async {
        await Share.share(message, subject: appTitle);
        if (mounted) Navigator.of(context).pop();
      }, materialIcon: Icons.share, onPrimary: true),
      _ShareOption(_copied ? 'تم النسخ!' : 'نسخ الرابط',
          _copied ? const Color(0xFF4ADE80) : null, null, () async {
        await Clipboard.setData(const ClipboardData(text: appUrl));
        setState(() => _copied = true);
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) setState(() => _copied = false);
      }, materialIcon: _copied ? Icons.check : Icons.copy, secondary: !_copied),
    ];

    return Container(
      decoration: BoxDecoration(
        color: context.noorCard,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: context.noorBorder)),
      ),
      padding: EdgeInsets.only(
          top: 20, bottom: MediaQuery.of(context).padding.bottom + 20),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: context.noorBorder,
                borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            const Expanded(
              child: Text('الدال على الخير كفاعله',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontWeight: FontWeight.bold,
                      fontSize: 16)),
            ),
            InkWell(
              onTap: () => Navigator.of(context).pop(),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.secondary,
                    shape: BoxShape.circle),
                child: Icon(Icons.close,
                    size: 16, color: context.noorMutedFg),
              ),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          child: Align(
            alignment: Alignment.centerRight,
            child: Text('اختر التطبيق وشاركنا الأجر والثواب',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 12,
                    color: context.noorMutedFg)),
          ),
        ),
        ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.55),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.78,
              children: options.map((o) => _shareButton(o)).toList(),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _shareButton(_ShareOption o) {
    final iconColor =
        o.darkIcon ? Colors.black : (o.secondary ? context.noorFg : Colors.white);
    return InkWell(
      onTap: o.action,
      borderRadius: BorderRadius.circular(16),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: o.brand != null
                ? Colors.white
                : (o.gradient == null
                    ? (o.color ??
                        (o.secondary
                            ? Theme.of(context).colorScheme.secondary
                            : NoorColors.primary))
                    : null),
            gradient: o.gradient != null
                ? LinearGradient(
                    begin: Alignment.bottomRight,
                    end: Alignment.topLeft,
                    colors: o.gradient!)
                : null,
            borderRadius: BorderRadius.circular(16),
            boxShadow:  [
              BoxShadow(color: Color(0x14000000), blurRadius: 3)
            ],
          ),
          child: Center(
            child: o.brand != null
                ? (o.brand!.endsWith('.png')
                    ? Image.asset(o.brand!, width: 34, height: 34)
                    : SvgPicture.asset(o.brand!, width: 34, height: 34))
                : o.asset != null
                    ? NoorIcon(o.asset!, size: 22, color: iconColor)
                    : Icon(o.materialIcon, size: 22, color: iconColor),
          ),
        ),
        const SizedBox(height: 6),
        Text(o.label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 10,
                fontWeight: FontWeight.w500,
                height: 1.2,
                color: context.noorFg.withValues(alpha: 0.8))),
      ]),
    );
  }
}

class _ShareOption {
  final String label;
  final Color? color;
  final String? asset;

  /// The real mark of a brand, in its own colours, drawn as it is meant to
  /// look. Never tinted: a monochrome icon is what Seif objected to.
  final String? brand;
  final VoidCallback action;
  final IconData? materialIcon;
  final List<Color>? gradient;
  final bool darkIcon, secondary, onPrimary;
   _ShareOption(this.label, this.color, this.asset, this.action,
      {this.brand,
      this.materialIcon,
      this.gradient,
      this.darkIcon = false,
      this.secondary = false,
      this.onPrimary = false});
}

class _EditNameSheet extends StatefulWidget {
  final String currentName;
  const _EditNameSheet({required this.currentName});
  @override
  State<_EditNameSheet> createState() => _EditNameSheetState();
}

class _EditNameSheetState extends State<_EditNameSheet> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.currentName);

  @override
  Widget build(BuildContext context) {
    final unchanged = _ctrl.text.trim().isEmpty ||
        _ctrl.text.trim() == widget.currentName;
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.noorCard,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: context.noorBorder),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Row(children: [
              InkWell(
                onTap: () => Navigator.of(context).pop(),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Theme.of(context)
                          .colorScheme
                          .secondary
                          .withValues(alpha: 0.6)),
                  child: Icon(Icons.close,
                      size: 16, color: context.noorMutedFg),
                ),
              ),
              const Expanded(
                child: Text('تعديل الاسم',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontWeight: FontWeight.bold,
                        fontSize: 16)),
              ),
              const SizedBox(width: 32),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(children: [
              TextField(
                controller: _ctrl,
                autofocus: true,
                maxLength: 30,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 16,
                    fontWeight: FontWeight.bold),
                decoration: InputDecoration(
                  hintText: 'أدخل اسمك',
                  counterText: '',
                  filled: true,
                  fillColor: Theme.of(context)
                      .colorScheme
                      .secondary
                      .withValues(alpha: 0.3),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: context.noorBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        BorderSide(color: NoorColors.primary, width: 2),
                  ),
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) {
                  if (!unchanged) Navigator.of(context).pop(_ctrl.text);
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: unchanged
                      ? null
                      : () => Navigator.of(context).pop(_ctrl.text),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    backgroundColor: NoorColors.primary,
                    disabledBackgroundColor:
                         NoorColors.accent.withValues(alpha: 0.2),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text('حفظ الاسم',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: unchanged
                              ?  Color(0x808B5E3C)
                              : Colors.white)),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  final List<(String, String, List<Color>)> features;
  const _AboutCard({required this.features});

  Widget _goldText(String t, TextStyle st) => goldText(t, st);

  @override
  Widget build(BuildContext context) {
    // On the light themes the pale accent disappears into the cream card, so
    // the plain labels and icons take the deep ink there.
    final dark = context.isDark;
    final gold = dark ? NoorColors.accentSoft : NoorColors.accentDeep;
    final goldMid = dark ? NoorColors.accent : NoorColors.accentDeep;
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: Container(
        decoration: BoxDecoration(
          gradient:  LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [NoorColors.panel, NoorColors.bgA, NoorColors.bgB],
          ),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color:  NoorColors.accent.withValues(alpha: 0.33)),
        ),
        child: Column(children: [
          // ── hero ──
          Stack(alignment: Alignment.topCenter, children: [
            Positioned.fill(child: CustomPaint(painter: _AboutPattern())),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 34, 24, 26),
              child: Column(children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient:  LinearGradient(colors: [NoorColors.accentSoft, NoorColors.accentDeep]),
                    boxShadow:  [BoxShadow(color: NoorColors.accent.withValues(alpha: 0.4), blurRadius: 44, spreadRadius: 2)],
                  ),
                  child: ClipOval(
                    child: Image.asset('assets/images/logo-full.webp', width: 112, height: 112, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox(width: 112, height: 112)),
                  ),
                ),
                const SizedBox(height: 30),
                _goldText('نور',
                    const TextStyle(fontFamily: 'Amiri', fontSize: 56, fontWeight: FontWeight.w900, height: 1.05)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  decoration: BoxDecoration(
                    color:  NoorColors.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color:  NoorColors.accent.withValues(alpha: 0.27)),
                  ),
                  child:  Text('Noor App  ·  الإصدار 3.5',
                      style: TextStyle(fontFamily: 'Tajawal', fontSize: 13.5, letterSpacing: 1.0, color: gold)),
                ),
                const SizedBox(height: 18),
                 Text(
                  'رفيقك الإسلامي الشامل، صُمِّم لمساعدة المسلمين على تعزيز صلتهم بالله وإحياء سنة النبي ﷺ في حياتهم اليومية.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: 'Tajawal', fontSize: 15, height: 1.95, color: NoorColors.fg),
                ),
              ]),
            ),
          ]),
          // ── features ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(children: [
              Row(children: [
                Expanded(child: Container(height: 1, color:  NoorColors.accent.withValues(alpha: 0.2))),
                 Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text('مميزات التطبيق',
                      style: TextStyle(fontFamily: 'Tajawal', fontSize: 15, fontWeight: FontWeight.w800, color: gold)),
                ),
                Expanded(child: Container(height: 1, color:  NoorColors.accent.withValues(alpha: 0.2))),
              ]),
              const SizedBox(height: 14),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.35,
                children: [
                  for (final f in features)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        gradient:  LinearGradient(colors: NoorColors.surfaceGradient),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color:  NoorColors.accentSoft.withValues(alpha: 0.33)),
                      ),
                      child: Row(children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color:  NoorColors.accent.withValues(alpha: 0.15),
                            border: Border.all(color:  NoorColors.accent.withValues(alpha: 0.33)),
                          ),
                          child: Center(child: NoorIcon(f.$1, size: 16, color: gold)),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(f.$2,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style:  TextStyle(fontFamily: 'Tajawal', fontSize: 13, height: 1.3, fontWeight: FontWeight.w700, color: NoorColors.fg)),
                        ),
                      ]),
                    ),
                ],
              ),
            ]),
          ),
          // ── signature ──
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 14, 16, 18),
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            decoration: BoxDecoration(
              color: const Color(0x14000000),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color:  NoorColors.accent.withValues(alpha: 0.18)),
            ),
            child: Column(children: [
               Text('تصميم وتطوير',
                  style: TextStyle(fontFamily: 'Tajawal', fontSize: 13, color: gold)),
              const SizedBox(height: 2),
              _goldText('سيف كامل',
                  const TextStyle(fontFamily: 'Amiri', fontSize: 30, fontWeight: FontWeight.w900, height: 1.25)),
               Text('مطوّر تطبيق نُور',
                  style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, color: gold)),
              const SizedBox(height: 14),
              InkWell(
                borderRadius: BorderRadius.circular(20),
                // The live policy page for this app, not the old orbiul site.
                onTap: () => launchUrl(
                    Uri.parse('https://noorapp50-sudo.github.io/noor-privacy/'),
                    mode: LaunchMode.externalApplication),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color:  NoorColors.accent.withValues(alpha: 0.4)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children:  [
                    Icon(Icons.shield_outlined, size: 15, color: goldMid),
                    SizedBox(width: 6),
                    Text('سياسة الخصوصية',
                        style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, fontWeight: FontWeight.w700, color: gold)),
                  ]),
                ),
              ),
              const SizedBox(height: 12),
               Text('جميع الحقوق محفوظة © 2026',
                  style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: goldMid)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _AboutPattern extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final glow = Paint()
      ..shader =  RadialGradient(colors: [NoorColors.accent.withValues(alpha: 0.2), Color(0x00C19A6B)])
          .createShader(Rect.fromCircle(center: Offset(size.width / 2, 110), radius: 190));
    canvas.drawRect(Offset.zero & size, glow);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color =  NoorColors.accentSoft.withValues(alpha: 0.08);
    const step = 46.0;
    for (double y = 0; y < size.height; y += step) {
      for (double x = ((y / step).round().isEven ? 0 : step / 2); x < size.width + step; x += step) {
        final c = Offset(x, y);
        final path = Path();
        for (var i = 0; i < 8; i++) {
          final r = i.isEven ? 11.0 : 5.0;
          final a = i * 3.14159265 / 4 - 3.14159265 / 2;
          final pt = c + Offset(r * (i.isEven ? 1 : 1) * _c(a), r * _s(a));
          i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
        }
        path.close();
        canvas.drawPath(path, p);
      }
    }
  }

  static double _c(double a) => math.cos(a);
  static double _s(double a) => math.sin(a);
  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
