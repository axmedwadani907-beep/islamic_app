import 'package:flutter/material.dart';

import '../widgets/common_widgets.dart';
import 'adhkar_page.dart';
import 'challenge_page.dart';
import 'dua_page.dart';
import 'prayer_times_page.dart';
import 'qibla_page.dart';
import 'tasbih_page.dart';

class WorshipHubPage extends StatelessWidget {
  const WorshipHubPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cibaadada (Worship)')),
      body: GridView.count(
        padding: const EdgeInsets.all(18),
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.15,
        children: [
          ActionTile(
            icon: Icons.access_time_filled_rounded,
            title: 'Waqtiyada Salaadda',
            subtitle: 'Aadaan & Diiwaanka',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PrayerTimesPage()),
            ),
          ),
          ActionTile(
            icon: Icons.explore_rounded,
            title: 'Qibla Compass',
            subtitle: 'Jihada Kacbada',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const QiblaPage()),
            ),
          ),
          ActionTile(
            icon: Icons.wb_twilight_rounded,
            title: 'Adkaar',
            subtitle: 'Sabax, Masaa & Salaad',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdhkarPage()),
            ),
          ),
          ActionTile(
            icon: Icons.volunteer_activism,
            title: 'Ducooyin',
            subtitle: '15 Qaybood oo Duco ah',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DuaPage()),
            ),
          ),
          ActionTile(
            icon: Icons.touch_app_rounded,
            title: 'Tasbiix',
            subtitle: 'Tirso dhikr-kaaga',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TasbihPage()),
            ),
          ),
          ActionTile(
            icon: Icons.flag_rounded,
            title: '90 Maalin Caado',
            subtitle: 'La soco horumarkaaga',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChallengePage()),
            ),
          ),
        ],
      ),
    );
  }
}
