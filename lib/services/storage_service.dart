import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/islamic_models.dart';
import '../utils/hijri_utils.dart';

class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // Appearance & Language
  bool get darkMode => _prefs.getBool('dark_mode') ?? false;
  Future<void> setDarkMode(bool v) => _prefs.setBool('dark_mode', v);

  String get languageCode => _prefs.getString('app_lang') ?? 'so';
  Future<void> setLanguageCode(String code) =>
      _prefs.setString('app_lang', code);

  bool get hapticsEnabled => _prefs.getBool('haptics') ?? true;
  Future<void> setHapticsEnabled(bool v) => _prefs.setBool('haptics', v);

  bool get tasbihSoundEnabled => _prefs.getBool('tasbih_sound') ?? false;
  Future<void> setTasbihSoundEnabled(bool v) =>
      _prefs.setBool('tasbih_sound', v);

  // Prayer City, Custom GPS Coordinates, Calculation Method & Adjustments
  String get cityId => _prefs.getString('prayer_city_id') ?? 'mogadishu';
  Future<void> setCityId(String id) => _prefs.setString('prayer_city_id', id);

  bool get useGpsLocation => _prefs.getBool('use_gps_location') ?? false;
  Future<void> setUseGpsLocation(bool v) =>
      _prefs.setBool('use_gps_location', v);

  double? get gpsLatitude => _prefs.getDouble('gps_lat');
  double? get gpsLongitude => _prefs.getDouble('gps_lng');
  String get gpsLabel => _prefs.getString('gps_label') ?? 'Goobtaada GPS';
  Future<void> setGpsCoordinates(double lat, double lng, String label) async {
    await _prefs.setDouble('gps_lat', lat);
    await _prefs.setDouble('gps_lng', lng);
    await _prefs.setString('gps_label', label);
    await _prefs.setBool('use_gps_location', true);
  }

  String get calcMethod => _prefs.getString('prayer_method') ?? 'mwl';
  Future<void> setCalcMethod(String m) => _prefs.setString('prayer_method', m);

  bool get hanafiAsr => _prefs.getBool('prayer_hanafi_asr') ?? false;
  Future<void> setHanafiAsr(bool v) => _prefs.setBool('prayer_hanafi_asr', v);

  String get highLatitudeRule =>
      _prefs.getString('prayer_high_lat') ?? 'middle_of_the_night';
  Future<void> setHighLatitudeRule(String v) =>
      _prefs.setString('prayer_high_lat', v);

  int getPrayerAdjustment(String prayerKey) =>
      _prefs.getInt('prayer_adj_$prayerKey') ?? 0;
  Future<void> setPrayerAdjustment(String prayerKey, int minutes) =>
      _prefs.setInt('prayer_adj_$prayerKey', minutes.clamp(-30, 30));

  // Hijri Manual Offset (-2 to +2 days)
  int get hijriOffsetDays => _prefs.getInt('hijri_offset_days') ?? 0;
  Future<void> setHijriOffsetDays(int days) =>
      _prefs.setInt('hijri_offset_days', days.clamp(-2, 2));

  // Notifications
  bool get adanNotifEnabled => _prefs.getBool('notif_adan') ?? true;
  Future<void> setAdanNotifEnabled(bool v) => _prefs.setBool('notif_adan', v);

  bool getPrayerNotifEnabled(String prayerKey) =>
      _prefs.getBool('notif_prayer_$prayerKey') ?? true;
  Future<void> setPrayerNotifEnabled(String prayerKey, bool v) =>
      _prefs.setBool('notif_prayer_$prayerKey', v);

  bool get silentAdhanNotif => _prefs.getBool('notif_silent') ?? false;
  Future<void> setSilentAdhanNotif(bool v) =>
      _prefs.setBool('notif_silent', v);

  bool get adhkarNotifEnabled => _prefs.getBool('notif_adhkar') ?? true;
  Future<void> setAdhkarNotifEnabled(bool v) =>
      _prefs.setBool('notif_adhkar', v);

  int get morningAdhkarHour => _prefs.getInt('notif_morning_h') ?? 5;
  int get morningAdhkarMinute => _prefs.getInt('notif_morning_m') ?? 30;
  Future<void> setMorningAdhkarTime(int h, int m) async {
    await _prefs.setInt('notif_morning_h', h);
    await _prefs.setInt('notif_morning_m', m);
  }

  int get eveningAdhkarHour => _prefs.getInt('notif_evening_h') ?? 17;
  int get eveningAdhkarMinute => _prefs.getInt('notif_evening_m') ?? 30;
  Future<void> setEveningAdhkarTime(int h, int m) async {
    await _prefs.setInt('notif_evening_h', h);
    await _prefs.setInt('notif_evening_m', m);
  }

  bool get challengeNotifEnabled => _prefs.getBool('notif_challenge') ?? true;
  Future<void> setChallengeNotifEnabled(bool v) =>
      _prefs.setBool('notif_challenge', v);

  // Tasbih & Custom Dhikrs
  int getTodayDhikrCount() =>
      _prefs.getInt('dhikr_day_${dateKey(DateTime.now())}') ?? 0;

  Future<void> incrementTodayDhikr() async {
    final k = 'dhikr_day_${dateKey(DateTime.now())}';
    await _prefs.setInt(k, (_prefs.getInt(k) ?? 0) + 1);
    final total = (_prefs.getInt('dhikr_all_time') ?? 0) + 1;
    await _prefs.setInt('dhikr_all_time', total);
  }

  int getAllTimeDhikrCount() => _prefs.getInt('dhikr_all_time') ?? 0;

  int getDhikrItemCount(int index) => _prefs.getInt('dhikr_item_$index') ?? 0;
  Future<void> setDhikrItemCount(int index, int value) =>
      _prefs.setInt('dhikr_item_$index', value);

  int getSelectedDhikrIndex() => _prefs.getInt('selected_dhikr_idx') ?? 0;
  Future<void> setSelectedDhikrIndex(int idx) =>
      _prefs.setInt('selected_dhikr_idx', idx);

  List<Dhikr> getCustomDhikrs() {
    final raw = _prefs.getString('custom_dhikrs');
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => Dhikr(
                e['ar'] as String,
                e['name'] as String,
                e['meaning'] as String,
                e['target'] as int,
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> addCustomDhikr(Dhikr d) {
    final current = getCustomDhikrs()..add(d);
    final encoded = jsonEncode(current
        .map((e) => {
              'ar': e.arabic,
              'name': e.name,
              'meaning': e.meaning,
              'target': e.target,
            })
        .toList());
    return _prefs.setString('custom_dhikrs', encoded);
  }

  // Adhkar & Duas & Favourites
  int getAdhkarProgress(String id) {
    final key = 'adhkar_${dateKey(DateTime.now())}_$id';
    return _prefs.getInt(key) ?? 0;
  }

  Future<void> setAdhkarProgress(String id, int count) {
    final key = 'adhkar_${dateKey(DateTime.now())}_$id';
    return _prefs.setInt(key, count);
  }

  Set<String> getFavouriteIds(String group) =>
      (_prefs.getStringList('favs_$group') ?? []).toSet();

  Future<void> toggleFavouriteId(String group, String id) async {
    final favs = getFavouriteIds(group);
    if (favs.contains(id)) {
      favs.remove(id);
    } else {
      favs.add(id);
    }
    await _prefs.setStringList('favs_$group', favs.toList());
  }

  // Quran
  int get lastReadSurah => _prefs.getInt('quran_last_surah') ?? 1;
  Future<void> setLastReadSurah(int surahNumber) =>
      _prefs.setInt('quran_last_surah', surahNumber);

  int get lastReadAyah => _prefs.getInt('quran_last_ayah') ?? 1;
  Future<void> setLastReadAyah(int ayahNumber) =>
      _prefs.setInt('quran_last_ayah', ayahNumber);

  double get quranFontSize => _prefs.getDouble('quran_font_size') ?? 26.0;
  Future<void> setQuranFontSize(double size) =>
      _prefs.setDouble('quran_font_size', size);

  bool get showQuranTranslation =>
      _prefs.getBool('quran_show_translation') ?? true;
  Future<void> setShowQuranTranslation(bool v) =>
      _prefs.setBool('quran_show_translation', v);

  String get quranTranslationEdition =>
      _prefs.getString('quran_translation_edition') ?? 'so.abduh';
  Future<void> setQuranTranslationEdition(String edition) =>
      _prefs.setString('quran_translation_edition', edition);

  String get selectedQari => _prefs.getString('quran_qari') ?? 'ar.alafasy';
  Future<void> setSelectedQari(String qariId) =>
      _prefs.setString('quran_qari', qariId);

  int get lastReadPage => _prefs.getInt('quran_last_page') ?? 0;
  Future<void> setLastReadPage(int p) => _prefs.setInt('quran_last_page', p);

  List<AyahItem>? getCachedSurah(int surahNumber, {String edition = 'so.abduh'}) {
    final key = 'surah_cache_${edition}_$surahNumber';
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => AyahItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      _prefs.remove(key);
      return null;
    }
  }

  Future<void> cacheSurah(int surahNumber, List<AyahItem> ayahs,
      {String edition = 'so.abduh'}) {
    final encoded = jsonEncode(ayahs.map((e) => e.toJson()).toList());
    return _prefs.setString('surah_cache_${edition}_$surahNumber', encoded);
  }

  // Ramadan Fasting Tracker
  Set<String> getRamadanFastedDates() =>
      (_prefs.getStringList('ramadan_fasted_dates') ?? []).toSet();

  Future<void> toggleRamadanFastedDate(String dKey) async {
    final set = getRamadanFastedDates();
    if (set.contains(dKey)) {
      set.remove(dKey);
    } else {
      set.add(dKey);
    }
    await _prefs.setStringList('ramadan_fasted_dates', set.toList());
  }

  // Quiz Score History
  int get bestQuizScore => _prefs.getInt('quiz_best_score') ?? 0;
  Future<void> setBestQuizScore(int s) => _prefs.setInt('quiz_best_score', s);

  // 90-Day Challenge
  Set<int> getCompletedChallengeDays() {
    return (_prefs.getStringList('jabra_challenge') ?? [])
        .map((e) => int.tryParse(e) ?? 0)
        .where((e) => e > 0)
        .toSet();
  }

  Future<void> setCompletedChallengeDays(Set<int> days) {
    return _prefs.setStringList(
      'jabra_challenge',
      days.map((e) => e.toString()).toList(),
    );
  }

  DateTime? getChallengeStartDate() {
    final s = _prefs.getString('challenge_start');
    return s == null ? null : DateTime.tryParse(s);
  }

  Future<void> setChallengeStartDate(DateTime date) =>
      _prefs.setString('challenge_start', date.toIso8601String());

  Future<void> clearChallenge() async {
    await _prefs.remove('jabra_challenge');
    await _prefs.remove('challenge_start');
    await _prefs.remove('challenge_habits_${dateKey(DateTime.now())}');
  }

  Set<int> getTodayChallengeHabits() {
    final raw =
        _prefs.getStringList('challenge_habits_${dateKey(DateTime.now())}') ??
            [];
    return raw.map((e) => int.tryParse(e) ?? -1).where((e) => e >= 0).toSet();
  }

  Future<void> setTodayChallengeHabits(Set<int> indices) {
    return _prefs.setStringList(
      'challenge_habits_${dateKey(DateTime.now())}',
      indices.map((e) => e.toString()).toList(),
    );
  }

  Future<void> resetAllPreferences() async {
    await _prefs.clear();
  }
}
