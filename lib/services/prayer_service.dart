import 'package:adhan/adhan.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';

import '../data/islamic_data.dart';
import '../models/islamic_models.dart';
import 'storage_service.dart';

class PrayerEntry {
  final String key;
  final String name;
  final DateTime time;
  final bool isAdhanPrayer;

  const PrayerEntry({
    required this.key,
    required this.name,
    required this.time,
    this.isAdhanPrayer = true,
  });
}

class PrayerService {
  PrayerService._();
  static final PrayerService instance = PrayerService._();

  CityLocation getCurrentCity() {
    final storage = StorageService.instance;
    if (storage.useGpsLocation &&
        storage.gpsLatitude != null &&
        storage.gpsLongitude != null) {
      return CityLocation(
        id: 'gps',
        name: storage.gpsLabel,
        country: 'GPS',
        latitude: storage.gpsLatitude!,
        longitude: storage.gpsLongitude!,
      );
    }
    final id = storage.cityId;
    return cityLocations.firstWhere(
      (c) => c.id == id,
      orElse: () => cityLocations.first,
    );
  }

  double getQiblaDirection([CityLocation? overrideCity]) {
    final city = overrideCity ?? getCurrentCity();
    return Qibla(Coordinates(city.latitude, city.longitude)).direction;
  }

  Future<String?> detectGpsLocation() async {
    if (kIsWeb) {
      return 'GPS toos ah Web-ka lagama heli karo; fadlan dooro magaaladaada.';
    }
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return 'Adeegga GPS (Location) wuu dansan yahay.';
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return 'Ogolaanshaha goobta waa la diiday. Waxaad dooran kartaa magaalo.';
      }
    }
    if (permission == LocationPermission.deniedForever) {
      return 'Ogolaanshaha goobta si joogto ah ayaa loo diiday (ka beddel Settings).';
    }
    final pos = await Geolocator.getCurrentPosition();
    await StorageService.instance.setGpsCoordinates(
      pos.latitude,
      pos.longitude,
      'Goobtaada (${pos.latitude.toStringAsFixed(2)}, ${pos.longitude.toStringAsFixed(2)})',
    );
    return null;
  }

  CalculationParameters _getParams() {
    final storage = StorageService.instance;
    CalculationParameters params;
    switch (storage.calcMethod) {
      case 'umm_al_qura':
        params = CalculationMethod.umm_al_qura.getParameters();
        break;
      case 'egyptian':
        params = CalculationMethod.egyptian.getParameters();
        break;
      case 'karachi':
        params = CalculationMethod.karachi.getParameters();
        break;
      case 'isna':
        params = CalculationMethod.north_america.getParameters();
        break;
      case 'mwl':
      default:
        params = CalculationMethod.muslim_world_league.getParameters();
        break;
    }

    params.madhab = storage.hanafiAsr ? Madhab.hanafi : Madhab.shafi;

    switch (storage.highLatitudeRule) {
      case 'seventh_of_the_night':
        params.highLatitudeRule = HighLatitudeRule.seventh_of_the_night;
        break;
      case 'twilight_angle':
        params.highLatitudeRule = HighLatitudeRule.twilight_angle;
        break;
      case 'middle_of_the_night':
      default:
        params.highLatitudeRule = HighLatitudeRule.middle_of_the_night;
        break;
    }

    params.adjustments.fajr = storage.getPrayerAdjustment('fajr');
    params.adjustments.dhuhr = storage.getPrayerAdjustment('dhuhr');
    params.adjustments.asr = storage.getPrayerAdjustment('asr');
    params.adjustments.maghrib = storage.getPrayerAdjustment('maghrib');
    params.adjustments.isha = storage.getPrayerAdjustment('isha');

    return params;
  }

  PrayerTimes getPrayerTimes([DateTime? date, CityLocation? overrideCity]) {
    final city = overrideCity ?? getCurrentCity();
    final coords = Coordinates(city.latitude, city.longitude);
    final d = date ?? DateTime.now();
    return PrayerTimes(
      coords,
      DateComponents(d.year, d.month, d.day),
      _getParams(),
    );
  }

  List<PrayerEntry> getEntries([DateTime? date, CityLocation? overrideCity]) {
    final pt = getPrayerTimes(date, overrideCity);
    return [
      PrayerEntry(key: 'fajr', name: 'Subax (Fajr)', time: pt.fajr),
      PrayerEntry(
        key: 'sunrise',
        name: 'Qorrax-soo-bax',
        time: pt.sunrise,
        isAdhanPrayer: false,
      ),
      PrayerEntry(key: 'dhuhr', name: 'Duhur', time: pt.dhuhr),
      PrayerEntry(key: 'asr', name: 'Casar', time: pt.asr),
      PrayerEntry(key: 'maghrib', name: 'Maqrib', time: pt.maghrib),
      PrayerEntry(key: 'isha', name: 'Cishe', time: pt.isha),
    ];
  }

  PrayerEntry getNextPrayer() {
    final now = DateTime.now();
    final today = getEntries(now).where((e) => e.isAdhanPrayer).toList();
    for (final entry in today) {
      if (entry.time.isAfter(now)) {
        return entry;
      }
    }
    return getEntries(now.add(const Duration(days: 1)))
        .where((e) => e.isAdhanPrayer)
        .first;
  }

  static const Map<String, String> shortNames = {
    'fajr': 'Subax',
    'sunrise': 'Qorrax',
    'dhuhr': 'Duhur',
    'asr': 'Casar',
    'maghrib': 'Maqrib',
    'isha': 'Cishe',
  };

  static String methodShortLabel(String method) {
    switch (method) {
      case 'umm_al_qura':
        return 'Umm al-Qura';
      case 'egyptian':
        return 'Egypt';
      case 'karachi':
        return 'Karachi';
      case 'isna':
        return 'ISNA';
      case 'mwl':
      default:
        return 'MWL';
    }
  }

  static String methodLabel(String method) {
    switch (method) {
      case 'umm_al_qura':
        return 'Umm al-Qura (Makkah)';
      case 'egyptian':
        return 'Egyptian General Authority';
      case 'karachi':
        return 'University of Karachi';
      case 'isna':
        return 'ISNA (North America)';
      case 'mwl':
      default:
        return 'Muslim World League';
    }
  }
}
