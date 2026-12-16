import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/islamic_data.dart';
import '../models/islamic_models.dart';
import '../utils/arabic_utils.dart';
import 'database_service.dart';
import 'storage_service.dart';

enum QuranDownloadStatus {
  idle,
  downloading,
  paused,
  completed,
  cancelled,
  error
}

class QuranDownloadState {
  final QuranDownloadStatus status;
  final int completed;
  final int total;
  final String? error;

  const QuranDownloadState({
    this.status = QuranDownloadStatus.idle,
    this.completed = 0,
    this.total = 114,
    this.error,
  });

  double get progress => total == 0 ? 0 : (completed / total).clamp(0.0, 1.0);
}

class QuranService {
  QuranService._();
  static final QuranService instance = QuranService._();

  static const String arabicAttribution = 'AlQuran Cloud — quran-uthmani';
  static const String somaliAttribution =
      'Sheikh Maxamuud Maxamed Cabduhu (so.abduh)';
  static const String englishAttribution = 'Sahih International (en.sahih)';
  static const String tafsirAttribution =
      'Al-Tafsir Al-Muyassar (ar.muyassar) — King Fahd Complex';

  final ValueNotifier<QuranDownloadState> downloadState =
      ValueNotifier(const QuranDownloadState());

  bool _pauseRequested = false;
  bool _cancelRequested = false;

  static String translationLabel(String edition) {
    return edition == 'en.sahih' ? englishAttribution : somaliAttribution;
  }

  /// Surah 1 counts the Bismillah as ayah 1 and surah 9 has none; for the
  /// others the Bismillah is a separate header, so it must not be inside ayah 1.
  List<AyahItem> _cleanBismillah(int surahNumber, List<AyahItem> ayahs) {
    if (surahNumber == 1 || surahNumber == 9 || ayahs.isEmpty) return ayahs;
    final first = ayahs.first;
    final cleaned = stripLeadingBismillah(first.arabic);
    if (cleaned == first.arabic) return ayahs;
    return [
      AyahItem(
        numberInSurah: first.numberInSurah,
        globalNumber: first.globalNumber,
        arabic: cleaned,
        somali: first.somali,
        page: first.page,
        juz: first.juz,
        hizbQuarter: first.hizbQuarter,
      ),
      ...ayahs.skip(1),
    ];
  }

  Future<List<AyahItem>> fetchSurah(int surahNumber,
      {String? editionOverride}) async {
    final raw = await _fetchSurahRaw(surahNumber, editionOverride);
    return _cleanBismillah(surahNumber, raw);
  }

  Future<List<AyahItem>> _fetchSurahRaw(
      int surahNumber, String? editionOverride) async {
    final edition =
        editionOverride ?? StorageService.instance.quranTranslationEdition;
    final expected = surahList.firstWhere(
      (s) => s.number == surahNumber,
      orElse: () => throw ArgumentError('Invalid Surah number: $surahNumber'),
    );

    if (edition == 'so.abduh') {
      final dbCached = await DatabaseService.instance.getSurah(surahNumber);
      if (dbCached != null &&
          dbCached.length == expected.ayahs &&
          dbCached.first.globalNumber > 0) {
        return dbCached;
      }
    }

    final prefCached =
        StorageService.instance.getCachedSurah(surahNumber, edition: edition);
    if (prefCached != null &&
        prefCached.length == expected.ayahs &&
        prefCached.first.globalNumber > 0) {
      return prefCached;
    }

    final url = Uri.parse(
      'https://api.alquran.cloud/v1/surah/$surahNumber/editions/quran-uthmani,$edition',
    );
    final response = await http.get(url).timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw Exception('Suuradda lama soo dejin karin (${response.statusCode})');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final data = body['data'] as List<dynamic>;
    final arabicAyahs = data[0]['ayahs'] as List<dynamic>;
    final transAyahs = data[1]['ayahs'] as List<dynamic>;

    if (arabicAyahs.length != expected.ayahs) {
      throw Exception(
        'Tirada aayadaha suuradda ${expected.name} ma dhammaystirna '
        '(${arabicAyahs.length}/${expected.ayahs}).',
      );
    }

    final result = <AyahItem>[];
    for (var i = 0; i < arabicAyahs.length; i++) {
      final ar = arabicAyahs[i] as Map<String, dynamic>;
      final tr =
          i < transAyahs.length ? transAyahs[i] as Map<String, dynamic> : null;
      final arabicText = (ar['text'] as String?) ?? '';
      if (arabicText.trim().isEmpty) {
        throw Exception(
          'Aayad carabi ah ayaa bannaan (Surah $surahNumber:${i + 1}).',
        );
      }
      result.add(
        AyahItem(
          numberInSurah: ar['numberInSurah'] as int,
          globalNumber: (ar['number'] as int?) ?? 0,
          arabic: arabicText,
          somali: (tr?['text'] as String?) ?? '',
          page: (ar['page'] as int?) ?? 0,
          juz: (ar['juz'] as int?) ?? 0,
          hizbQuarter: (ar['hizbQuarter'] as int?) ?? 0,
        ),
      );
    }

    if (edition == 'so.abduh') {
      await DatabaseService.instance.saveSurah(
        surahNumber: surahNumber,
        ayahs: result,
        arabicSource: arabicAttribution,
        translationSource: somaliAttribution,
      );
    } else {
      await StorageService.instance
          .cacheSurah(surahNumber, result, edition: edition);
    }
    return result;
  }

  Future<String> fetchAyahTafsir(int surahNumber, int ayahNumber) async {
    final cached =
        await DatabaseService.instance.getCachedTafsir(surahNumber, ayahNumber);
    if (cached != null && cached.isNotEmpty) return cached;

    final url = Uri.parse(
      'https://api.alquran.cloud/v1/ayah/$surahNumber:$ayahNumber/ar.muyassar',
    );
    final response = await http.get(url).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception(
          'Tafsiirka lama soo dejin karin (${response.statusCode})');
    }
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final data = body['data'] as Map<String, dynamic>;
    final tafsir = (data['text'] as String?) ?? '';
    await DatabaseService.instance.cacheTafsir(
      surahNumber: surahNumber,
      ayahNumber: ayahNumber,
      text: tafsir,
    );
    return tafsir;
  }

  Future<List<QuranSearchHit>> searchCachedQuran(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    final qAr = normalizeArabic(query.trim());

    final hits = <QuranSearchHit>[];
    for (final surah in surahList) {
      final stored = await DatabaseService.instance.getSurah(surah.number) ??
          StorageService.instance.getCachedSurah(surah.number);
      if (stored == null) continue;
      final ayahs = _cleanBismillah(surah.number, stored);
      for (final a in ayahs) {
        if (normalizeArabic(a.arabic).contains(qAr) ||
            a.somali.toLowerCase().contains(q)) {
          hits.add(
            QuranSearchHit(
              surahNumber: surah.number,
              surahName: surah.name,
              ayahNumber: a.numberInSurah,
              arabic: a.arabic,
              translation: a.somali,
            ),
          );
          if (hits.length >= 60) return hits;
        }
      }
    }
    return hits;
  }

  void pauseDownload() {
    _pauseRequested = true;
    final cur = downloadState.value;
    if (cur.status == QuranDownloadStatus.downloading) {
      downloadState.value = QuranDownloadState(
        status: QuranDownloadStatus.paused,
        completed: cur.completed,
        total: cur.total,
      );
    }
  }

  /// Resume a paused download. The original loop is still waiting, so we must
  /// NOT start a second downloadAllSurahs() (that ran two loops at once).
  void resumeDownload() {
    final cur = downloadState.value;
    if (cur.status != QuranDownloadStatus.paused) return;
    _pauseRequested = false;
    downloadState.value = QuranDownloadState(
      status: QuranDownloadStatus.downloading,
      completed: cur.completed,
      total: cur.total,
    );
  }

  void cancelDownload() {
    _cancelRequested = true;
    _pauseRequested = false;
    final cur = downloadState.value;
    downloadState.value = QuranDownloadState(
      status: QuranDownloadStatus.cancelled,
      completed: cur.completed,
      total: cur.total,
    );
  }

  Future<void> downloadAllSurahs({
    void Function(int completed, int total)? onProgress,
  }) async {
    _pauseRequested = false;
    _cancelRequested = false;

    final already = await DatabaseService.instance.getDownloadedSurahNumbers();
    var completed = already.length;
    downloadState.value = QuranDownloadState(
      status: QuranDownloadStatus.downloading,
      completed: completed,
      total: 114,
    );
    onProgress?.call(completed, 114);

    try {
      for (var i = 1; i <= 114; i++) {
        if (_cancelRequested) return;
        while (_pauseRequested) {
          if (_cancelRequested) return;
          await Future.delayed(const Duration(milliseconds: 250));
        }
        if (!already.contains(i)) {
          await fetchSurah(i, editionOverride: 'so.abduh');
          completed++;
        }
        downloadState.value = QuranDownloadState(
          status: QuranDownloadStatus.downloading,
          completed: completed,
          total: 114,
        );
        onProgress?.call(completed, 114);
      }
      downloadState.value = const QuranDownloadState(
        status: QuranDownloadStatus.completed,
        completed: 114,
        total: 114,
      );
    } catch (e) {
      downloadState.value = QuranDownloadState(
        status: QuranDownloadStatus.error,
        completed: completed,
        total: 114,
        error: e.toString(),
      );
      rethrow;
    }
  }
}
