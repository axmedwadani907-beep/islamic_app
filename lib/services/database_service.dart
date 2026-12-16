import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/islamic_models.dart';

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Database? _db;

  Future<void> init() async {
    if (kIsWeb || _db != null) return;
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'jabra_islamic.db');

    _db = await openDatabase(
      path,
      version: 4,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE quran_surahs (
            surah_number INTEGER PRIMARY KEY,
            ayah_count INTEGER NOT NULL,
            arabic_source TEXT NOT NULL,
            translation_source TEXT NOT NULL,
            downloaded_at TEXT NOT NULL,
            ayahs_json TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE quran_bookmarks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            surah_number INTEGER NOT NULL,
            ayah_number INTEGER NOT NULL,
            page_number INTEGER,
            note TEXT NOT NULL DEFAULT '',
            created_at TEXT NOT NULL,
            UNIQUE(surah_number, ayah_number)
          )
        ''');

        await db.execute('''
          CREATE TABLE quran_tafsir_cache (
            surah_number INTEGER NOT NULL,
            ayah_number INTEGER NOT NULL,
            tafsir_text TEXT NOT NULL,
            cached_at TEXT NOT NULL,
            PRIMARY KEY (surah_number, ayah_number)
          )
        ''');

        await db.execute(_quranPositionTableSql('quran_reading_progress'));
        await db.execute(_quranPositionTableSql('quran_playback_state'));

        await db.execute('''
          CREATE TABLE prayer_logs (
            date_key TEXT NOT NULL,
            prayer_key TEXT NOT NULL,
            completed INTEGER NOT NULL DEFAULT 0,
            updated_at TEXT NOT NULL,
            PRIMARY KEY (date_key, prayer_key)
          )
        ''');

        await db.execute('''
          CREATE TABLE sadaqah_logs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            amount REAL NOT NULL,
            currency TEXT NOT NULL DEFAULT 'USD',
            note TEXT NOT NULL DEFAULT '',
            date_key TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE quran_bookmarks ADD COLUMN page_number INTEGER',
          );
        }
        if (oldVersion < 3) {
          await db.execute('''
            CREATE TABLE quran_tafsir_cache (
              surah_number INTEGER NOT NULL,
              ayah_number INTEGER NOT NULL,
              tafsir_text TEXT NOT NULL,
              cached_at TEXT NOT NULL,
              PRIMARY KEY (surah_number, ayah_number)
            )
          ''');
        }
        if (oldVersion < 4) {
          await db.execute(_quranPositionTableSql('quran_reading_progress'));
          await db.execute(_quranPositionTableSql('quran_playback_state'));
        }
      },
    );
  }

  String _quranPositionTableSql(String table) => '''
    CREATE TABLE $table (
      id INTEGER PRIMARY KEY CHECK (id = 1),
      surah_number INTEGER NOT NULL,
      ayah_number INTEGER NOT NULL,
      page_number INTEGER NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''';

  // ---------- QURAN CACHE ----------

  Future<void> saveSurah({
    required int surahNumber,
    required List<AyahItem> ayahs,
    required String arabicSource,
    required String translationSource,
  }) async {
    if (kIsWeb || _db == null) return;
    await _db!.insert(
      'quran_surahs',
      {
        'surah_number': surahNumber,
        'ayah_count': ayahs.length,
        'arabic_source': arabicSource,
        'translation_source': translationSource,
        'downloaded_at': DateTime.now().toIso8601String(),
        'ayahs_json': jsonEncode(ayahs.map((e) => e.toJson()).toList()),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<AyahItem>?> getSurah(int surahNumber) async {
    if (kIsWeb || _db == null) return null;
    final rows = await _db!.query(
      'quran_surahs',
      where: 'surah_number = ?',
      whereArgs: [surahNumber],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    try {
      final list =
          jsonDecode(rows.first['ayahs_json'] as String) as List<dynamic>;
      return list
          .map((e) => AyahItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      await deleteSurahCache(surahNumber);
      return null;
    }
  }

  Future<int> getDownloadedSurahCount() async {
    if (kIsWeb || _db == null) return 0;
    final res = await _db!.rawQuery('SELECT COUNT(*) AS cnt FROM quran_surahs');
    return Sqflite.firstIntValue(res) ?? 0;
  }

  Future<Set<int>> getDownloadedSurahNumbers() async {
    if (kIsWeb || _db == null) return {};
    final rows = await _db!.query('quran_surahs', columns: ['surah_number']);
    return rows.map((r) => r['surah_number'] as int).toSet();
  }

  Future<int> getQuranCacheBytes() async {
    if (kIsWeb || _db == null) return 0;
    final res = await _db!.rawQuery(
      'SELECT COALESCE(SUM(LENGTH(ayahs_json)), 0) AS total FROM quran_surahs',
    );
    return Sqflite.firstIntValue(res) ?? 0;
  }

  Future<void> deleteSurahCache(int surahNumber) async {
    if (kIsWeb || _db == null) return;
    await _db!.delete(
      'quran_surahs',
      where: 'surah_number = ?',
      whereArgs: [surahNumber],
    );
  }

  Future<void> deleteAllQuranCache() async {
    if (kIsWeb || _db == null) return;
    await _db!.delete('quran_surahs');
  }

  // ---------- BOOKMARKS ----------

  Future<void> upsertBookmark({
    required int surahNumber,
    required int ayahNumber,
    int? page,
    String note = '',
  }) async {
    if (kIsWeb || _db == null) return;
    await _db!.insert(
      'quran_bookmarks',
      {
        'surah_number': surahNumber,
        'ayah_number': ayahNumber,
        if (page != null) 'page_number': page,
        'note': note,
        'created_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> removeBookmark(int surahNumber, int ayahNumber) async {
    if (kIsWeb || _db == null) return;
    await _db!.delete(
      'quran_bookmarks',
      where: 'surah_number = ? AND ayah_number = ?',
      whereArgs: [surahNumber, ayahNumber],
    );
  }

  Future<List<Map<String, dynamic>>> getBookmarks() async {
    if (kIsWeb || _db == null) return [];
    return _db!.query('quran_bookmarks', orderBy: 'created_at DESC');
  }

  Future<Map<String, dynamic>?> getQuranReadingProgress() async {
    if (kIsWeb || _db == null) return null;
    final rows = await _db!.query(
      'quran_reading_progress',
      where: 'id = 1',
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> saveQuranReadingProgress({
    required int surahNumber,
    required int ayahNumber,
    required int pageNumber,
  }) async {
    if (kIsWeb || _db == null) return;
    await _saveQuranPosition(
      'quran_reading_progress',
      surahNumber: surahNumber,
      ayahNumber: ayahNumber,
      pageNumber: pageNumber,
    );
  }

  Future<Map<String, dynamic>?> getQuranPlaybackPosition() async {
    if (kIsWeb || _db == null) return null;
    final rows = await _db!.query(
      'quran_playback_state',
      where: 'id = 1',
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> saveQuranPlaybackPosition({
    required int surahNumber,
    required int ayahNumber,
    required int pageNumber,
  }) async {
    if (kIsWeb || _db == null) return;
    await _saveQuranPosition(
      'quran_playback_state',
      surahNumber: surahNumber,
      ayahNumber: ayahNumber,
      pageNumber: pageNumber,
    );
  }

  Future<void> _saveQuranPosition(
    String table, {
    required int surahNumber,
    required int ayahNumber,
    required int pageNumber,
  }) async {
    await _db!.insert(
      table,
      {
        'id': 1,
        'surah_number': surahNumber,
        'ayah_number': ayahNumber,
        'page_number': pageNumber,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getCachedTafsir(int surahNumber, int ayahNumber) async {
    if (kIsWeb || _db == null) return null;
    final rows = await _db!.query(
      'quran_tafsir_cache',
      columns: ['tafsir_text'],
      where: 'surah_number = ? AND ayah_number = ?',
      whereArgs: [surahNumber, ayahNumber],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['tafsir_text'] as String?;
  }

  Future<void> cacheTafsir({
    required int surahNumber,
    required int ayahNumber,
    required String text,
  }) async {
    if (kIsWeb || _db == null || text.isEmpty) return;
    await _db!.insert(
      'quran_tafsir_cache',
      {
        'surah_number': surahNumber,
        'ayah_number': ayahNumber,
        'tafsir_text': text,
        'cached_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------- PRAYER LOGS ----------

  Future<void> setPrayerCompleted(
      String dateKey, String prayerKey, bool completed) async {
    if (kIsWeb || _db == null) return;
    await _db!.insert(
      'prayer_logs',
      {
        'date_key': dateKey,
        'prayer_key': prayerKey,
        'completed': completed ? 1 : 0,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, bool>> getPrayerLogsForDate(String dateKey) async {
    if (kIsWeb || _db == null) return {};
    final rows = await _db!.query(
      'prayer_logs',
      where: 'date_key = ?',
      whereArgs: [dateKey],
    );
    return {
      for (final r in rows)
        r['prayer_key'] as String: (r['completed'] as int) == 1,
    };
  }

  Future<int> getCompletedPrayerCountSince(DateTime startDate) async {
    if (kIsWeb || _db == null) return 0;
    final key =
        '${startDate.year}-${startDate.month.toString().padLeft(2, '0')}-${startDate.day.toString().padLeft(2, '0')}';
    final res = await _db!.rawQuery(
      'SELECT COUNT(*) AS cnt FROM prayer_logs WHERE completed = 1 AND date_key >= ?',
      [key],
    );
    return Sqflite.firstIntValue(res) ?? 0;
  }

  // ---------- SADAQAH LOGS ----------

  Future<void> addSadaqah({
    required double amount,
    required String currency,
    required String note,
    required String dateKey,
  }) async {
    if (kIsWeb || _db == null) return;
    await _db!.insert('sadaqah_logs', {
      'amount': amount,
      'currency': currency,
      'note': note,
      'date_key': dateKey,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getSadaqahLogs() async {
    if (kIsWeb || _db == null) return [];
    return _db!.query('sadaqah_logs', orderBy: 'created_at DESC');
  }

  Future<void> deleteSadaqah(int id) async {
    if (kIsWeb || _db == null) return;
    await _db!.delete('sadaqah_logs', where: 'id = ?', whereArgs: [id]);
  }

  // ---------- BACKUP / EXPORT ----------

  Future<String> exportBackupJson() async {
    if (kIsWeb || _db == null) return '{}';
    final bookmarks = await _db!.query('quran_bookmarks');
    final prayers = await _db!.query('prayer_logs');
    final sadaqah = await _db!.query('sadaqah_logs');
    return jsonEncode({
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'quran_bookmarks': bookmarks,
      'prayer_logs': prayers,
      'sadaqah_logs': sadaqah,
    });
  }
}
