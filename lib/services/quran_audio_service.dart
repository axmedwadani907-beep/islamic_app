import 'dart:async';
import 'dart:io';
import 'audio_cache_service.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/islamic_models.dart';
import 'storage_service.dart';

enum QuranAudioErrorType {
  noInternet,
  timeout,
  serverUnavailable,
  missingAudio,
  invalidAyah,
  playbackError,
}

class QuranAudioException implements Exception {
  final QuranAudioErrorType type;
  final String message;

  const QuranAudioException(this.type, this.message);

  @override
  String toString() => message;
}

const List<QariInfo> availableQaris = [
  QariInfo(
    id: 'ar.alafasy',
    name: 'Mishary Rashid Alafasy',
    style: 'Murattal',
  ),
  QariInfo(
    id: 'ar.husary',
    name: 'Mahmoud Khalil Al-Husary',
    style: 'Murattal',
  ),
  QariInfo(
    id: 'ar.minshawi',
    name: 'Mohamed Siddiq El-Minshawi',
    style: 'Murattal',
  ),
];

class QuranAudioService {
  static final QuranAudioService instance = QuranAudioService._();

  final AudioPlayer player = AudioPlayer();

  bool repeatAyah = false;
  bool repeatSurah = false;
  double speed = 1.0;

  QuranAudioService._() {
    player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        if (repeatAyah) {
          player.seek(Duration.zero);
          player.play();
        }
      }
    });
  }

  /// Not every edition is published at 128 kbps. Abdul Basit is listed at
  /// 192 kbps on alquran.cloud/cdn (unverified for this exact edition id:
  /// confirm against https://api.alquran.cloud/v1/edition/format/audio).
  static const Map<String, int> _bitrateByQari = {
    'ar.ab+dulbasitmurattal': 192,
  };

  String audioUrl(String qariId, int globalAyahNumber) {
    final kbps = _bitrateByQari[qariId] ?? 128;
    return 'https://cdn.islamic.network/quran/audio/$kbps/$qariId/$globalAyahNumber.mp3';
  }

  QuranAudioException classifyError(Object error) {
    if (error is QuranAudioException) return error;
    if (error is SocketException) {
      return const QuranAudioException(
        QuranAudioErrorType.noInternet,
        'Internet la\'aan: Codka lama soo dejin karo offline haddii aan horay loo kaydin.',
      );
    }
    if (error is TimeoutException) {
      return const QuranAudioException(
        QuranAudioErrorType.timeout,
        'Xiriirka codka waa daahay (Timeout). Fadlan isku day mar kale.',
      );
    }
    if (error is PlayerException) {
      final msg = (error.message ?? '').toLowerCase();
      if (msg.contains('404')) {
        return const QuranAudioException(
          QuranAudioErrorType.missingAudio,
          'Faylka codka aayaddan lagama helin server-ka (404).',
        );
      }
      return QuranAudioException(
        QuranAudioErrorType.playbackError,
        'Khalad dhanka cod-bixiyaha ah: ${error.message ?? 'Playback error'}',
      );
    }
    return QuranAudioException(
      QuranAudioErrorType.playbackError,
      'Codka lama shidi karin: $error',
    );
  }

  Future<File?> _localAudioFile(
      String qariId, int surahNumber, int ayahNumber) async {
    if (kIsWeb) return null;
    final dir = await getApplicationDocumentsDirectory();
    return File(
      p.join(
          dir.path, 'quran_audio', qariId, '$surahNumber', '$ayahNumber.mp3'),
    );
  }

  Future<bool> isSurahAudioDownloaded(int surahNumber, int ayahCount,
      {required String qariId}) async {
    if (kIsWeb) return false;
    final first = await _localAudioFile(qariId, surahNumber, 1);
    final last = await _localAudioFile(qariId, surahNumber, ayahCount);
    if (first == null || last == null) return false;
    return first.existsSync() && last.existsSync();
  }

  Future<void> downloadSurahAudio({
    required int surahNumber,
    required List<AyahItem> ayahs,
    required String qariId,
    required void Function(int done, int total) onProgress,
  }) async {
    if (kIsWeb) return;
    for (var i = 0; i < ayahs.length; i++) {
      final a = ayahs[i];
      if (a.globalNumber <= 0) continue;
      final file = await _localAudioFile(qariId, surahNumber, a.numberInSurah);
      if (file == null) continue;
      if (!file.existsSync()) {
        await file.parent.create(recursive: true);
        final res = await http
            .get(Uri.parse(audioUrl(qariId, a.globalNumber)))
            .timeout(const Duration(seconds: 20));
        if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
          await file.writeAsBytes(res.bodyBytes);
        } else if (res.statusCode == 404) {
          throw const QuranAudioException(
            QuranAudioErrorType.missingAudio,
            'Faylka codka aayadda lagama helin server-ka (404).',
          );
        } else if (res.statusCode >= 500) {
          throw QuranAudioException(
            QuranAudioErrorType.serverUnavailable,
            'Server-ka codka wuu mashquulsan yahay (${res.statusCode}).',
          );
        }
      }
      onProgress(i + 1, ayahs.length);
    }
  }

  /// Prefetch next Ayah in background on mobile so consecutive playback has minimal delay.
  Future<void> prefetchAyah({
    required int surahNumber,
    required AyahItem ayah,
  }) async {
    if (kIsWeb || ayah.globalNumber <= 0) return;
    try {
      final qariId = StorageService.instance.selectedQari;
      final file =
          await _localAudioFile(qariId, surahNumber, ayah.numberInSurah);
      if (file == null || file.existsSync()) return;
      await file.parent.create(recursive: true);
      final res = await http
          .get(Uri.parse(audioUrl(qariId, ayah.globalNumber)))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
        await file.writeAsBytes(res.bodyBytes);
      }
    } catch (_) {
      // Background prefetch is best-effort and must never interrupt playback.
    }
  }

  Future<void> playAyah({
    required int surahNumber,
    required AyahItem ayah,
  }) async {
    if (ayah.globalNumber <= 0) {
      throw const QuranAudioException(
        QuranAudioErrorType.invalidAyah,
        'Lambarka aayadda codka lama hayo. Soo deji suuradda mar kale.',
      );
    }

    final qariId = StorageService.instance.selectedQari;
    final local =
        await _localAudioFile(qariId, surahNumber, ayah.numberInSurah);

    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        if (local != null && local.existsSync()) {
          await player.setFilePath(local.path);
        } else {
          if (await AudioCacheService()
              .isAudioFileCached('${qariId}_${ayah.globalNumber}.mp3')) {
            final cachedPath = await AudioCacheService()
                .getAudioFilePath('${qariId}_${ayah.globalNumber}.mp3');
            await player.setFilePath(cachedPath);
          } else {
            final res = await http
                .get(Uri.parse(audioUrl(qariId, ayah.globalNumber)))
                .timeout(const Duration(seconds: 15));
            if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
              await AudioCacheService().cacheAudioFile(
                  '${qariId}_${ayah.globalNumber}.mp3', res.bodyBytes);
              final cachedPath = await AudioCacheService()
                  .getAudioFilePath('${qariId}_${ayah.globalNumber}.mp3');
              await player.setFilePath(cachedPath);
            } else if (res.statusCode == 404) {
              throw const QuranAudioException(
                QuranAudioErrorType.missingAudio,
                'Faylka codka aayaddan lagama helin server-ka (404).',
              );
            } else if (res.statusCode >= 500) {
              throw QuranAudioException(
                QuranAudioErrorType.serverUnavailable,
                'Server-ka codka wuu mashquulsan yahay (${res.statusCode}).',
              );
            }
          }
        }
        await player.setSpeed(speed);
        await player.play();
        return;
      } catch (e) {
        final classified = classifyError(e);
        if (attempt == 0 &&
            (classified.type == QuranAudioErrorType.timeout ||
                classified.type == QuranAudioErrorType.serverUnavailable)) {
          await Future.delayed(const Duration(milliseconds: 500));
          continue;
        }
        throw classified;
      }
    }
  }

  Future<void> setSpeed(double newSpeed) async {
    speed = newSpeed;
    await player.setSpeed(newSpeed);
  }
}
