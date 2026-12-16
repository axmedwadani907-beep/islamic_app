import 'dart:async';

import 'package:flutter/material.dart';

import '../data/islamic_data.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../services/prayer_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../utils/hijri_utils.dart';
import '../widgets/common_widgets.dart';

class PrayerTimesPage extends StatefulWidget {
  const PrayerTimesPage({super.key});

  @override
  State<PrayerTimesPage> createState() => _PrayerTimesPageState();
}

class _PrayerTimesPageState extends State<PrayerTimesPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Timer? _timer;
  DateTime _trackerDate = DateTime.now();
  Map<String, bool> _prayerLogs = {};
  int _weeklyCompleted = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
    _loadTracker();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadTracker() async {
    final logs = await DatabaseService.instance
        .getPrayerLogsForDate(dateKey(_trackerDate));
    final weekAgo = DateTime.now().subtract(const Duration(days: 6));
    final weekly =
        await DatabaseService.instance.getCompletedPrayerCountSince(weekAgo);
    if (!mounted) return;
    setState(() {
      _prayerLogs = logs;
      _weeklyCompleted = weekly;
    });
  }

  Future<void> _togglePrayerLog(String key, bool val) async {
    haptic();
    await DatabaseService.instance
        .setPrayerCompleted(dateKey(_trackerDate), key, val);
    _loadTracker();
  }

  String _formatCountdown(Duration diff) {
    final h = diff.inHours;
    final m = diff.inMinutes.remainder(60);
    return '${h}saac ${m}daq';
  }

  Future<void> _detectGps() async {
    final err = await PrayerService.instance.detectGpsLocation();
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    } else {
      await NotificationService.instance.rescheduleAllFromSettings();
      setState(() {});
    }
  }

  Future<void> _pickCity() async {
    final current = StorageService.instance.cityId;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return ListView(
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            const ListTile(
              title: Text(
                'Dooro Magaalada',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.my_location_rounded, color: emerald),
              title: const Text('Adeegso GPS (Goobtaada Tooska ah)'),
              onTap: () async {
                Navigator.pop(ctx);
                await _detectGps();
              },
            ),
            const Divider(),
            for (final c in cityLocations)
              ListTile(
                leading: Icon(
                  c.id == current && !StorageService.instance.useGpsLocation
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: c.id == current ? emerald : null,
                ),
                title: Text('${c.name}, ${c.country}'),
                onTap: () async {
                  await StorageService.instance.setUseGpsLocation(false);
                  await StorageService.instance.setCityId(c.id);
                  await NotificationService.instance
                      .rescheduleAllFromSettings();
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) setState(() {});
                },
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final storage = StorageService.instance;
    final city = PrayerService.instance.getCurrentCity();
    final entries = PrayerService.instance.getEntries();
    final nextPrayer = PrayerService.instance.getNextPrayer();
    final remaining = nextPrayer.time.difference(DateTime.now());
    final h = hijriDate(DateTime.now(), offsetDays: storage.hijriOffsetDays);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Waqtiyada Salaadda'),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location_rounded),
            tooltip: 'GPS Goobtaada',
            onPressed: _detectGps,
          ),
          IconButton(
            icon: const Icon(Icons.location_on_rounded),
            tooltip: 'Dooro Magaalada',
            onPressed: _pickCity,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: gold,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Maanta'),
            Tab(text: '30 Maalin'),
            Tab(text: 'Diiwaanka'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // TAB 1: TODAY
          ListView(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [darkGreen, emerald],
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              const Icon(Icons.location_on_rounded,
                                  color: gold, size: 18),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '${city.name}, ${city.country}',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: _pickCity,
                          child: const Text(
                            'Beddel',
                            style: TextStyle(color: gold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Salaadda Xigta',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Flexible(
                          child: Text(
                          nextPrayer.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        )),
                        const SizedBox(width: 12),
                        Text(
                          fmtTime(nextPrayer.time),
                          style: const TextStyle(
                            color: gold,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Waxaa hadhay: ${_formatCountdown(remaining.isNegative ? Duration.zero : remaining)} • ${hijriText(h)}',
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SectionTitle('Jadwalka Salaadaha Maanta'),
              AppCard(
                padding:
                    const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                child: Column(
                  children: [
                    for (var i = 0; i < entries.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      Builder(
                        builder: (context) {
                          final e = entries[i];
                          final isNext = e.key == nextPrayer.key;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            child: Row(
                              children: [
                                Icon(
                                  e.isAdhanPrayer
                                      ? Icons.mosque_rounded
                                      : Icons.wb_sunny_outlined,
                                  color: isNext ? gold : accentColor(context),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    e.name,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: isNext
                                          ? FontWeight.bold
                                          : FontWeight.w500,
                                      color: inkColor(context),
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isNext
                                        ? gold.withValues(alpha: 0.28)
                                        : accentColor(context)
                                            .withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    fmtTime(e.time),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: inkColor(context),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppCard(
                child: Text(
                  'Xisaabinta: ${PrayerService.methodLabel(storage.calcMethod)} • Casar: ${storage.hanafiAsr ? 'Hanafi' : 'Shaafici/Jumhuur'}. Waqtiyadu waxay wax yar ka duwanaan karaan jadwalka masaajidka deegaanka.',
                  style: TextStyle(fontSize: 12, color: subColor(context)),
                ),
              ),
            ],
          ),

          // TAB 2: 30-DAY MONTHLY TIMETABLE
          ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: 30,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final d = DateTime.now().add(Duration(days: index));
              final list = PrayerService.instance
                  .getEntries(d)
                  .where((e) => e.isAdhanPrayer)
                  .toList();
              return AppCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fmtDate(d),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: inkColor(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final p in list)
                          Column(
                            children: [
                              Text(
                                PrayerService.shortNames[p.key] ?? p.key,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: subColor(context),
                                ),
                              ),
                              Text(
                                fmtTime(p.time).replaceAll(' ', ''),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: inkColor(context),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),

          // TAB 3: PERSONAL PRAYER TRACKER
          ListView(
            padding: const EdgeInsets.all(18),
            children: [
              AppCard(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left_rounded),
                      onPressed: () {
                        setState(() {
                          _trackerDate =
                              _trackerDate.subtract(const Duration(days: 1));
                        });
                        _loadTracker();
                      },
                    ),
                    Column(
                      children: [
                        Text(
                          fmtDate(_trackerDate),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: inkColor(context),
                          ),
                        ),
                        Text(
                          '7-da maalmood ee u dambeeyay: $_weeklyCompleted / 35',
                          style:
                              TextStyle(fontSize: 12, color: subColor(context)),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right_rounded),
                      onPressed: dateKey(_trackerDate) == dateKey(DateTime.now())
                          ? null
                          : () {
                              setState(() {
                                _trackerDate =
                                    _trackerDate.add(const Duration(days: 1));
                              });
                              _loadTracker();
                            },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final p in PrayerService.instance
                        .getEntries(_trackerDate)
                        .where((e) => e.isAdhanPrayer))
                      CheckboxListTile(
                        title: Text(p.name),
                        subtitle: Text(fmtTime(p.time)),
                        activeColor: emerald,
                        value: _prayerLogs[p.key] ?? false,
                        onChanged: (v) => _togglePrayerLog(p.key, v ?? false),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
