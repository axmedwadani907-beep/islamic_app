import 'dart:async';

import 'package:flutter/material.dart';

import '../data/adhkar_data.dart';
import '../data/duas_data.dart';
import '../data/islamic_data.dart';
import '../l10n/app_strings.dart';
import '../services/database_service.dart';
import '../services/prayer_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../utils/hijri_utils.dart';
import '../widgets/common_widgets.dart';
import 'adhkar_page.dart';
import 'calendar_page.dart';
import 'challenge_page.dart';
import 'dua_page.dart';
import 'knowledge_page.dart';
import 'prayer_times_page.dart';
import 'qibla_page.dart';
import 'settings_page.dart';
import 'mushaf_page_screen.dart';
import 'tasbih_page.dart';

class HomePage extends StatefulWidget {
  final ValueChanged<int> onNavigate;

  const HomePage({super.key, required this.onNavigate});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int todayDhikr = 0;
  int daysDone = 0;
  int streak = 0;
  Map<String, bool> todayPrayers = {};
  Timer? _countdownTimer;
  String _dayKey = '';
  List<PrayerEntry> _entries = [];
  PrayerEntry? _next;

  @override
  void initState() {
    super.initState();
    _load();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final storage = StorageService.instance;
    final done = storage.getCompletedChallengeDays();
    final start = storage.getChallengeStartDate();
    final logs = await DatabaseService.instance
        .getPrayerLogsForDate(dateKey(DateTime.now()));
    if (!mounted) return;
    setState(() {
      _dayKey =
          ''; // force prayer times to be recomputed (city/method may have changed)
      todayDhikr = storage.getTodayDhikrCount();
      daysDone = done.length;
      streak = computeStreak(done, start);
      todayPrayers = logs;
    });
  }

  String _formatCountdown(Duration d) {
    if (d.isNegative) return '00:00:00';
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final storage = StorageService.instance;
    final h = hijriDate(now, offsetDays: storage.hijriOffsetDays);
    final doy = dayOfYear(now);
    final verse = verses[doy % verses.length];
    // Morning adhkar before noon, evening adhkar after; never a
    // post-prayer or bedtime dhikr at the wrong time of day.
    final dhikrPool = allAdhkar
        .where((e) =>
            e.category == (now.hour < 12 ? 'Subax (Sabax)' : 'Fiid (Masaa)'))
        .toList();
    final dailyDhikr = dhikrPool[doy % dhikrPool.length];
    // Daily dua only from general (not time/place-bound) categories.
    const generalDuaCats = {
      'Guud',
      'Dambi Dhaaf',
      'Aqoon',
      'Dhibaato',
      'Caafimaad',
      'Waalid',
      'Magangalyo'
    };
    final duaPool =
        allDuas.where((d) => generalDuaCats.contains(d.category)).toList();
    final dailyDua = duaPool[doy % duaPool.length];
    if (_dayKey != dateKey(now) || _next == null || !_next!.time.isAfter(now)) {
      _dayKey = dateKey(now);
      _entries = PrayerService.instance.getEntries(now);
      _next = PrayerService.instance.getNextPrayer();
    }
    final nextPrayer = _next!;
    final countdown = nextPrayer.time.difference(now);
    final city = PrayerService.instance.getCurrentCity();
    final lastSurahNum = storage.lastReadSurah;
    final lastAyahNum = storage.lastReadAyah;
    final lastPageNum = storage.lastReadPage;
    final lastSurah = surahList.firstWhere(
      (s) => s.number == lastSurahNum,
      orElse: () => surahList.first,
    );
    final prayersToday = _entries.where((e) => e.isAdhanPrayer).toList();

    final currentPrayerName = _resolveCurrentPrayer(now, _entries);

    return Scaffold(
      appBar: AppBar(
        title: const JabraLogo(size: 28),
        actions: [
          IconButton(
            tooltip: AppStrings.tr(
                'Taariikhda Hijriga', 'Hijri Calendar', 'التقويم الهجري'),
            icon: const Icon(Icons.calendar_month_rounded),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CalendarPage()),
            ),
          ),
          IconButton(
            tooltip: AppStrings.tr('Dejinta', 'Settings', 'الإعدادات'),
            icon: const Icon(Icons.settings_rounded),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsPage()),
              );
              _load();
            },
          ),
        ],
      ),
      body: ListView(
        padding: JabraResponsive.pagePadding(context),
        children: [
          // ---------- HERO GREETING & NEXT PRAYER COUNTDOWN ----------
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [darkGreen, emerald],
              ),
              borderRadius: BorderRadius.circular(AppRadius.xl),
              boxShadow: [
                BoxShadow(
                  color: darkGreen.withValues(alpha: 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          greeting(),
                          style: const TextStyle(
                            color: gold,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.location_on_rounded,
                                color: gold, size: 13),
                            const SizedBox(width: 4),
                            Text(
                              city.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Assalaamu Calaykum',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _heroChip(Icons.nights_stay_rounded, hijriText(h)),
                      _heroChip(Icons.today_rounded, fmtDate(now)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${AppStrings.tr('Hadda', 'Now', 'الآن')}: $currentPrayerName',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${AppStrings.tr('Salaadda Xigta', 'Next Prayer', 'الصلاة القادمة')}: ${nextPrayer.name}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              Text(
                                fmtTime(nextPrayer.time),
                                style: const TextStyle(
                                  color: gold,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              AppStrings.tr('Ka hartay', 'In', 'متبقي'),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                            Text(
                              _formatCountdown(countdown),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // ---------- 5 DAILY PRAYER INDICATORS ----------
          AppCard(
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PrayerTimesPage()),
              );
              _load();
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final p in prayersToday)
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          (todayPrayers[p.key] ?? false)
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: (todayPrayers[p.key] ?? false)
                              ? emerald
                              : subColor(context),
                          size: 20,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          PrayerService.shortNames[p.key] ?? p.key,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: inkColor(context),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          fmtTime(p.time).replaceAll(' ', ''),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 11.5, color: subColor(context)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // ---------- CONTINUE READING CARD ----------
          SectionTitle(
            AppStrings.tr(
                'Sii Wad Quraanka', 'Continue Reading', 'متابعة القراءة'),
            trailing: TextButton(
              onPressed: () => widget.onNavigate(1),
              child: Text(
                AppStrings.tr('114 Suuradood', 'All Surahs', 'كل السور'),
              ),
            ),
          ),
          AppCard(
            onTap: () async {
              await openSavedMushaf(context);
              _load();
            },
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: emerald.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: const Icon(Icons.menu_book_rounded,
                      color: emerald, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${lastSurah.number}. ${lastSurah.name} • ${lastSurah.arabicName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.title(context)
                            .copyWith(fontSize: 15.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        lastPageNum > 0
                            ? 'Aayadda $lastAyahNum • Bogga $lastPageNum'
                            : 'Aayadda $lastAyahNum • ${lastSurah.revelationType}',
                        style: AppTextStyles.caption(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                JabraStatusBadge(
                  label: AppStrings.tr('Sii Wad', 'Resume', 'متابعة'),
                  icon: Icons.play_arrow_rounded,
                ),
              ],
            ),
          ),

          // ---------- 90-DAY CHALLENGE & STATS ----------
          SectionTitle(
            AppStrings.tr(
                '90 Maalin Challenge', '90-Day Challenge', 'تحدي 90 يوم'),
            trailing: TextButton(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ChallengePage()),
                );
                _load();
              },
              child: Text(AppStrings.tr('Eeg', 'Open', 'عرض')),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  icon: Icons.touch_app_rounded,
                  value: '$todayDhikr',
                  label:
                      AppStrings.tr('Dhikr maanta', 'Today Dhikr', 'ذكر اليوم'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatCard(
                  icon: Icons.local_fire_department_rounded,
                  value: '$streak',
                  label: AppStrings.tr('Isku xigxig', 'Streak', 'التتابع'),
                  color: const Color(0xFFE67E22),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatCard(
                  icon: Icons.emoji_events_rounded,
                  value: '$daysDone/90',
                  label: '90 Maalin',
                  color: gold,
                ),
              ),
            ],
          ),

          // ---------- QUICK ACCESS GRID ----------
          SectionTitle(
            AppStrings.tr('Adeegyada Degdegga ah', 'Quick Access', 'وصول سريع'),
          ),
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            // Fixed height (not aspect ratio) so tiles never overflow on
            // narrow screens or with larger system fonts.
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: JabraResponsive.gridColumns(context),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: 128,
            ),
            children: [
              ActionTile(
                icon: Icons.menu_book_rounded,
                title: AppStrings.tr('Quraanka', 'Quran', 'القرآن'),
                subtitle: '114 Suuradood',
                onTap: () => widget.onNavigate(1),
              ),
              ActionTile(
                icon: Icons.explore_rounded,
                title: AppStrings.tr('Qiblada', 'Qibla', 'القبلة'),
                subtitle: 'Compass & Bearing',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const QiblaPage()),
                ),
              ),
              ActionTile(
                icon: Icons.school_rounded,
                title: AppStrings.tr('Barashada', 'Learning', 'التعلم'),
                subtitle: '99 Names • Seerah',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const KnowledgePage()),
                ),
              ),
              ActionTile(
                icon: Icons.fingerprint_rounded,
                title: AppStrings.tr('Tasbiix', 'Tasbih', 'التسبيح'),
                subtitle: '$todayDhikr maanta',
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const TasbihPage()),
                  );
                  _load();
                },
              ),
            ],
          ),

          // ---------- DAILY ADHKAR & DAILY DUA ----------
          SectionTitle(
            AppStrings.tr('Adkaarta & Ducada Maanta', 'Daily Adhkar & Dua',
                'أذكار وأدعية اليوم'),
          ),
          AppCard(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdhkarPage()),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    JabraStatusBadge(
                      label: dailyDhikr.category,
                      icon: Icons.wb_twilight_rounded,
                    ),
                    const Spacer(),
                    Text(
                      '${dailyDhikr.count}x',
                      style: AppTextStyles.caption(context)
                          .copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text(
                    dailyDhikr.arabic,
                    style: AppTextStyles.arabicTitle(context, fontSize: 19),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  dailyDhikr.somali,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body(context),
                ),
                const SizedBox(height: 4),
                Text(
                  dailyDhikr.reference,
                  style: AppTextStyles.caption(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DuaPage()),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    JabraStatusBadge(
                      label: 'Duco • ${dailyDua.category}',
                      icon: Icons.volunteer_activism_rounded,
                      color: gold,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text(
                    dailyDua.arabic,
                    style: AppTextStyles.arabicTitle(context, fontSize: 19),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  dailyDua.somali,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body(context),
                ),
                const SizedBox(height: 4),
                Text(
                  dailyDua.reference,
                  style: AppTextStyles.caption(context),
                ),
              ],
            ),
          ),

          // ---------- DAILY AYAH ----------
          SectionTitle(
            AppStrings.tr('Aayadda Maanta', 'Daily Ayah', 'آية اليوم'),
          ),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text(
                    verse.arabic,
                    textAlign: TextAlign.right,
                    style: AppTextStyles.arabicTitle(context, fontSize: 21),
                  ),
                ),
                const SizedBox(height: 8),
                Text(verse.meaning, style: AppTextStyles.body(context)),
                const SizedBox(height: 4),
                Text(
                  verse.ref,
                  style: AppTextStyles.caption(context).copyWith(
                      color: accentColor(context), fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _resolveCurrentPrayer(DateTime now, List<PrayerEntry> entries) {
    // Include sunrise so the window between sunrise and Dhuhr is not
    // mislabelled as Fajr time.
    PrayerEntry current = entries.last;
    for (final e in entries) {
      if (!e.time.isAfter(now)) {
        current = e;
      }
    }
    return current.name;
  }

  Widget _heroChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: gold, size: 13),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
