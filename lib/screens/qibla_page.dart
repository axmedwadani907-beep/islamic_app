import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';

import '../services/prayer_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class QiblaPage extends StatelessWidget {
  const QiblaPage({super.key});

  String _cardinal(double deg) {
    const dirs = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    return dirs[((deg + 22.5) % 360) ~/ 45];
  }

  @override
  Widget build(BuildContext context) {
    final city = PrayerService.instance.getCurrentCity();
    final qiblaAngle = PrayerService.instance.getQiblaDirection(city);

    return Scaffold(
      appBar: AppBar(title: const Text('Jihada Qiblada')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        children: [
          AppCard(
            child: Column(
              children: [
                Text(
                  '${city.name} (${city.latitude.toStringAsFixed(2)}°, ${city.longitude.toStringAsFixed(2)}°)',
                  style: TextStyle(fontSize: 13, color: subColor(context)),
                ),
                const SizedBox(height: 6),
                Text(
                  'Xagasha Qiblada: ${qiblaAngle.toStringAsFixed(1)}° (${_cardinal(qiblaAngle)})',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: inkColor(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (kIsWeb || FlutterCompass.events == null)
            _noSensorFallback(context, qiblaAngle)
          else
            StreamBuilder<CompassEvent>(
              stream: FlutterCompass.events,
              builder: (context, snapshot) {
                final heading = snapshot.data?.heading;
                if (heading == null) {
                  return _noSensorFallback(context, qiblaAngle);
                }

                final diff = (qiblaAngle - heading) * (math.pi / 180);
                final aligned = ((qiblaAngle - heading).abs() % 360) < 5 ||
                    ((qiblaAngle - heading).abs() % 360) > 355;

                return AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Column(
                    children: [
                      SizedBox(
                        width: 240,
                        height: 240,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 220,
                              height: 220,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: aligned ? emerald : gold,
                                  width: 4,
                                ),
                              ),
                            ),
                            Transform.rotate(
                              angle: diff,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.navigation_rounded,
                                    size: 86,
                                    color: aligned ? emerald : gold,
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'KAABA',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        aligned
                            ? 'Waxaad u jeeddaa jihada Qiblada ✓'
                            : 'U leexo jihada fallaartu tilmaamayso',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: aligned ? emerald : inkColor(context),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Compass: ${heading.toStringAsFixed(0)}°',
                        style:
                            TextStyle(fontSize: 12, color: subColor(context)),
                      ),
                    ],
                  ),
                );
              },
            ),
          const SectionTitle('Tilmaamaha Saxnaanta Compass-ka'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '• Ka fogee taleefanka birta, magnet-ka, ama kiisaska birta leh.',
                  style: TextStyle(color: subColor(context), height: 1.5),
                ),
                Text(
                  '• Haddii compass-ku leexleexdo, u dhaqaaji taleefanka qaabka lambar 8 (Figure-8) si uu u hagaago (Calibration).',
                  style: TextStyle(color: subColor(context), height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _noSensorFallback(BuildContext context, double qiblaAngle) {
    return AppCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(Icons.explore_off_rounded, size: 52, color: gold),
          const SizedBox(height: 12),
          Text(
            'Qalabkan ma laha Magnetometer / Compass Sensor firfircoon.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: inkColor(context),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Si aanan kuugu muujin jiho been ah, adeegso xagasha saxda ah ee Qiblada (${qiblaAngle.toStringAsFixed(1)}° marka laga bilaabo Waqooyi/North dhanka saacaddu u wareegto).',
            textAlign: TextAlign.center,
            style:
                TextStyle(fontSize: 13, color: subColor(context), height: 1.5),
          ),
        ],
      ),
    );
  }
}
