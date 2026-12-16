import 'package:diini_app/services/quran_service.dart';
import 'package:flutter/material.dart';

import 'l10n/app_strings.dart';
import 'screens/main_screen.dart';
import 'services/database_service.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await StorageService.instance.init();
  await DatabaseService.instance.init();
  QuranService.instance.downloadAllSurahs();
  themeNotifier.value =
      StorageService.instance.darkMode ? ThemeMode.dark : ThemeMode.light;
  hapticsNotifier.value = StorageService.instance.hapticsEnabled;
  langNotifier.value = StorageService.instance.languageCode;

  // Notifications are optional: a failure here must never stop the app opening.
  try {
    await NotificationService.instance.init();
    await NotificationService.instance.rescheduleAllFromSettings();
  } catch (e) {
    debugPrint('Notification setup failed: $e');
  }

  runApp(const JabraApp());
}

class JabraApp extends StatelessWidget {
  const JabraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: langNotifier,
      builder: (context, lang, _) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: themeNotifier,
          builder: (context, mode, _) {
            return MaterialApp(
              title: 'JABRA ISLAMIC APP',
              debugShowCheckedModeBanner: false,
              themeMode: mode,
              theme: buildTheme(Brightness.light),
              darkTheme: buildTheme(Brightness.dark),
              home: const MainScreen(),
            );
          },
        );
      },
    );
  }
}
