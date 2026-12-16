import 'dart:io';
import 'package:path_provider/path_provider.dart';

class AudioCacheService {
  static final AudioCacheService _instance = AudioCacheService._internal();

  factory AudioCacheService() {
    return _instance;
  }

  AudioCacheService._internal();

  Future<String> getAudioFilePath(String fileName) async {
    final directory = await getTemporaryDirectory();
    final filePath = '${directory.path}/$fileName';
    return filePath;
  }

  Future<void> cacheAudioFile(String fileName, List<int> bytes) async {
    final filePath = await getAudioFilePath(fileName);
    final file = File(filePath);
    await file.writeAsBytes(bytes);
  }

  Future<bool> isAudioFileCached(String fileName) async {
    final filePath = await getAudioFilePath(fileName);
    final file = File(filePath);
    return await file.exists();
  }
}
