import 'package:flutter/material.dart';

import '../services/prayer_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../utils/hijri_utils.dart';
import '../widgets/common_widgets.dart';

class RamadanPage extends StatefulWidget {
  const RamadanPage({super.key});

  @override
  State<RamadanPage> createState() => _RamadanPageState();
}

class _RamadanPageState extends State<RamadanPage> {
  late Set<String> _fastedDates;

  @override
  void initState() {
    super.initState();
    _fastedDates = StorageService.instance.getRamadanFastedDates();
  }

  int _daysUntilRamadan(int offsetDays) {
    final now = DateTime.now();
    for (var i = 0; i < 400; i++) {
      final d = DateTime(now.year, now.month, now.day + i);
      final h = hijriDate(d, offsetDays: offsetDays);
      if (h[1] == 9 && h[0] == 1) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final storage = StorageService.instance;
    final todayH = hijriDate(DateTime.now(), offsetDays: storage.hijriOffsetDays);
    final inRamadan = todayH[1] == 9;
    final daysAway = _daysUntilRamadan(storage.hijriOffsetDays);
    final entries = PrayerService.instance.getEntries();
    final fajr = entries.firstWhere((e) => e.key == 'fajr');
    final maghrib = entries.firstWhere((e) => e.key == 'maghrib');
    final todayKey = dateKey(DateTime.now());
    final fastedToday = _fastedDates.contains(todayKey);

    return Scaffold(
      appBar: AppBar(title: const Text('Ramadaan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [darkGreen, emerald]),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  inRamadan
                      ? 'Ramadaan Kariim — Maalinta ${todayH[0]}'
                      : 'Ramadaanku wuxuu bilaabmayaa qiyaastii $daysAway maalmood kadib',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _timeBox('Suxuur (Fajr)', fmtTime(fajr.time)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _timeBox('Afur (Maqrib)', fmtTime(maghrib.time)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SectionTitle('Diiwaanka Soonka'),
          AppCard(
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Maanta waan soomanaa'),
              subtitle: Text('Wadarta maalmaha la diiwaangeliyey: ${_fastedDates.length}'),
              value: fastedToday,
              activeThumbColor: emerald,
              onChanged: (_) async {
                haptic();
                await storage.toggleRamadanFastedDate(todayKey);
                setState(
                  () => _fastedDates = storage.getRamadanFastedDates(),
                );
              },
            ),
          ),
          const SectionTitle('Ducada Afurka & Laylatul Qadr'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Ducada Afurka (Abu Dawud 2357):',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: accentColor(context),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'ذَهَبَ الظَّمَأُ وَابْتَلَّتِ الْعُرُوقُ، وَثَبَتَ الْأَجْرُ إِنْ شَاءَ اللَّهُ',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(fontSize: 20, color: inkColor(context)),
                ),
                const SizedBox(height: 6),
                Text(
                  'Harraadkii wuu tegay, xididdadiina way qoyeen, ajarkiina wuu sugnaaday haddii Allah idmo.',
                  style: TextStyle(fontSize: 13, color: subColor(context)),
                ),
                const Divider(height: 22),
                Text(
                  'Ducada Laylatul Qadr (At-Tirmidhi 3513):',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: accentColor(context),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(fontSize: 20, color: inkColor(context)),
                ),
                const SizedBox(height: 6),
                Text(
                  'Taraawiixda & Tobanka Dambe: Ku dadaal salaadda habeenkii, Quraan akhriska, iyo sadaqada gaar ahaan habeennada kisiga ah ee tobanka dambe.',
                  style: TextStyle(fontSize: 13, color: subColor(context)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _timeBox(String label, String time) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: gold, fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            time,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
