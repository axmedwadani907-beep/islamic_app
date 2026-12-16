import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'prayer_service.dart';
import 'storage_service.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (kIsWeb || _initialized) return;
    tz.initializeTimeZones();

    final offsetMs = DateTime.now().timeZoneOffset.inMilliseconds;
    final match = tz.timeZoneDatabase.locations.values.where(
      (loc) => loc.currentTimeZone.offset == offsetMs,
    );
    tz.setLocalLocation(
      match.isNotEmpty ? match.first : tz.getLocation('Africa/Mogadishu'),
    );

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
    );

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();

    _initialized = true;
  }

  Future<void> rescheduleAllFromSettings() async {
    if (kIsWeb) return;
    await _plugin.cancelAll();
    final storage = StorageService.instance;

    if (storage.adanNotifEnabled) {
      await _scheduleDailyPrayers();
    }
    if (storage.adhkarNotifEnabled) {
      await _scheduleDailyAt(
        id: 201,
        hour: storage.morningAdhkarHour,
        minute: storage.morningAdhkarMinute,
        title: 'Adkaarta Subaxda',
        body:
            'Waqtigii Adkaarta Subaxda (Sabax) waa la gaadhay. Ku bilow maalintaada xusuusta Allah.',
      );
      await _scheduleDailyAt(
        id: 202,
        hour: storage.eveningAdhkarHour,
        minute: storage.eveningAdhkarMinute,
        title: 'Adkaarta Fiidka',
        body:
            'Waqtigii Adkaarta Fiidka (Masaa) waa la gaadhay. Ilaali naftaada Adkaarta.',
      );
    }
    if (storage.challengeNotifEnabled) {
      await _scheduleDailyAt(
        id: 301,
        hour: 20,
        minute: 0,
        title: '90 Maalin Challenge',
        body:
            'Ha ilaawin inaad calaamadayso caadooyinkaaga wanaagsan ee maanta!',
      );
    }
  }

  Future<void> _scheduleDailyPrayers() async {
    final storage = StorageService.instance;
    final cityName = PrayerService.instance.getCurrentCity().name;
    final now = tz.TZDateTime.now(tz.local);
    // Prayer times move a little every day, so a single repeating
    // "same clock time" notification drifts. Schedule the next 7 days with
    // their real times; this is refreshed on every app launch / setting change.
    for (var day = 0; day < 7; day++) {
      final date = DateTime.now().add(Duration(days: day));
      final entries = PrayerService.instance
          .getEntries(date)
          .where((e) => e.isAdhanPrayer)
          .toList();
      for (var i = 0; i < entries.length; i++) {
        final p = entries[i];
        if (!storage.getPrayerNotifEnabled(p.key)) continue;
        final when = tz.TZDateTime.from(p.time, tz.local);
        if (!when.isAfter(now)) continue;
        await _scheduleDailyAt(
          id: 1000 + day * 10 + i,
          hour: when.hour,
          minute: when.minute,
          exactTime: when,
          title: 'Waqtiga Salaadda ${p.name}',
          body: 'Waqtiga ${p.name} waa la gaadhay ($cityName).',
          silent: storage.silentAdhanNotif,
        );
      }
    }
  }

  Future<void> _scheduleDailyAt({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
    bool silent = false,
    tz.TZDateTime? exactTime, // one-off notification at this exact moment
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = exactTime ??
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (exactTime == null && scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduled,
      NotificationDetails(
        android: AndroidNotificationDetails(
          silent ? 'jabra_silent_channel' : 'jabra_daily_channel',
          silent ? 'Jabra Silent Reminders' : 'Jabra Islamic Reminders',
          channelDescription:
              'Adan, Adkaar Sabax & Masaa, and Challenge reminders',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
        ),
        iOS: const DarwinNotificationDetails(presentSound: true),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents:
          exactTime == null ? DateTimeComponents.time : null,
    );
  }

  Future<void> showTestNotification() async {
    if (kIsWeb) return;
    final silent = StorageService.instance.silentAdhanNotif;
    await _plugin.show(
      999,
      'JABRA ISLAMIC APP',
      'Ogeysiisyadu si sax ah ayay u shaqaynayaan! Assalaamu Calaykum.',
      NotificationDetails(
        android: AndroidNotificationDetails(
          silent ? 'jabra_silent_channel' : 'jabra_daily_channel',
          silent ? 'Jabra Silent Reminders' : 'Jabra Islamic Reminders',
          channelDescription:
              'Adan, Adkaar Sabax & Masaa, and Challenge reminders',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
        ),
        iOS: const DarwinNotificationDetails(presentSound: true),
      ),
    );
  }
}
