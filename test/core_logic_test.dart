import 'package:flutter_test/flutter_test.dart';
import 'package:diini_app/data/asma_ul_husna_data.dart';
import 'package:diini_app/data/islamic_data.dart';
import 'package:diini_app/screens/zakat_sadaqah_page.dart';
import 'package:diini_app/services/prayer_service.dart';
import 'package:diini_app/services/storage_service.dart';
import 'package:diini_app/utils/hijri_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Quran metadata has all 114 Surahs and 6236 total Ayahs', () {
    expect(surahList.length, 114);
    final totalAyahs = surahList.fold<int>(0, (sum, s) => sum + s.ayahs);
    expect(totalAyahs, 6236);
    expect(surahList.first.name, 'Al-Faatixa');
    expect(surahList.last.name, 'An-Naas');
  });

  test('Asma ul-Husna dataset contains all 99 Names of Allah', () {
    expect(asmaUlHusna.length, 99);
    expect(asmaUlHusna.first.number, 1);
    expect(asmaUlHusna.last.number, 99);
  });

  test('Hijri date conversion and offset work within valid month bounds', () {
    final h = hijriDate(DateTime(2026, 12, 8), offsetDays: 0);
    expect(h.length, 3);
    expect(h[1], inInclusiveRange(1, 12));
    expect(h[0], inInclusiveRange(1, 30));

    final hPlus = hijriDate(DateTime(2026, 12, 8), offsetDays: 1);
    expect(hPlus[1], inInclusiveRange(1, 12));
  });

  test('PrayerService calculates 5 daily prayers and Mogadishu Qibla bearing',
      () async {
    SharedPreferences.setMockInitialValues({});
    await StorageService.instance.init();

    final entries = PrayerService.instance.getEntries(DateTime(2026, 12, 8));
    expect(entries.length, 6);
    expect(entries.where((e) => e.isAdhanPrayer).length, 5);
    expect(entries[0].time.isBefore(entries[2].time), isTrue);
    expect(entries[2].time.isBefore(entries[4].time), isTrue);

    final qibla = PrayerService.instance.getQiblaDirection();
    expect(qibla, inInclusiveRange(330.0, 355.0)); // Mogadishu -> Makkah ~NNW
  });

  test('Zakat calculator respects Nisab threshold and 2.5% rate', () {
    final below = calculateZakat(
      cashAndSavings: 1000,
      goldValue: 0,
      silverValue: 0,
      businessInventory: 0,
      liabilities: 0,
      nisabThreshold: 7225,
    );
    expect(below, 0.0);

    final above = calculateZakat(
      cashAndSavings: 10000,
      goldValue: 0,
      silverValue: 0,
      businessInventory: 0,
      liabilities: 2000,
      nisabThreshold: 7225,
    );
    expect(above, 200.0); // (10000 - 2000) * 0.025 = 200
  });
}
