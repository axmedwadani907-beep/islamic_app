import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diini_app/models/islamic_models.dart';
import 'package:diini_app/screens/home_page.dart';
import 'package:diini_app/services/quran_audio_service.dart';
import 'package:diini_app/services/quran_service.dart';
import 'package:diini_app/services/storage_service.dart';
import 'package:diini_app/theme/app_theme.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('AyahItem preserves page, juz, and hizbQuarter metadata', () {
    const ayah = AyahItem(
      numberInSurah: 1,
      globalNumber: 1,
      arabic: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      somali: 'Magaca Eebbe',
      page: 1,
      juz: 1,
      hizbQuarter: 1,
    );
    final roundTrip = AyahItem.fromJson(ayah.toJson());
    expect(roundTrip.page, 1);
    expect(roundTrip.juz, 1);
    expect(roundTrip.hizbQuarter, 1);

    // Backward compatibility when old cache lacks page/juz keys
    final legacy = AyahItem.fromJson({
      'n': 2,
      'g': 2,
      'ar': 'الْحَمْدُ لِلَّهِ',
      'so': 'Mahad Eebbe',
    });
    expect(legacy.page, 0);
    expect(legacy.juz, 0);
  });

  test(
      'QuranAudioService classifies network, timeout, 404, and playback errors',
      () {
    final netErr = QuranAudioService.instance
        .classifyError(const SocketException('Failed host'));
    expect(netErr.type, QuranAudioErrorType.noInternet);

    final timeoutErr =
        QuranAudioService.instance.classifyError(TimeoutException('Timed out'));
    expect(timeoutErr.type, QuranAudioErrorType.timeout);

    final missingErr = QuranAudioService.instance.classifyError(
      PlayerException(404, '404 Not Found', null),
    );
    expect(missingErr.type, QuranAudioErrorType.missingAudio);
  });

  test('QuranDownloadState calculates bounded progress', () {
    const half = QuranDownloadState(
      status: QuranDownloadStatus.downloading,
      completed: 57,
      total: 114,
    );
    expect(half.progress, 0.5);
  });

  testWidgets('HomePage renders cleanly on compact 320px screen without errors',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await StorageService.instance.init();

    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: HomePage(onNavigate: (_) {}),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('JABRA'), findsOneWidget);
    expect(find.text('Assalaamu Calaykum'), findsOneWidget);
  });
}
