import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_strings.dart';
import '../data/islamic_data.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../services/prayer_service.dart';
import '../services/quran_audio_service.dart';
import 'about_privacy_page.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _storage = StorageService.instance;

  Future<void> _updateNotifications() async {
    await NotificationService.instance.rescheduleAllFromSettings();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final city = PrayerService.instance.getCurrentCity();
    final methods = ['mwl', 'umm_al_qura', 'egyptian', 'karachi', 'isna'];
    const prayerKeys = [
      ('fajr', 'Subax (Fajr)'),
      ('dhuhr', 'Duhur'),
      ('asr', 'Casar'),
      ('maghrib', 'Maqrib'),
      ('isha', 'Cishe'),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Dejinta (Settings)')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        children: [
          const SectionTitle('Muuqaalka & Dareenka'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Habka Madow (Dark Mode)'),
                  secondary: const Icon(Icons.dark_mode_rounded),
                  value: themeNotifier.value == ThemeMode.dark,
                  onChanged: (v) async {
                    themeNotifier.value = v ? ThemeMode.dark : ThemeMode.light;
                    await _storage.setDarkMode(v);
                    setState(() {});
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Gariirka (Haptics)'),
                  secondary: const Icon(Icons.vibration_rounded),
                  value: hapticsNotifier.value,
                  onChanged: (v) async {
                    hapticsNotifier.value = v;
                    await _storage.setHapticsEnabled(v);
                    setState(() {});
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.language_rounded),
                  title: Text(
                    AppStrings.tr('Luqadda (Language)', 'Language', 'اللغة'),
                  ),
                  subtitle: Text(
                    langNotifier.value == 'ar'
                        ? 'العربية'
                        : langNotifier.value == 'en'
                            ? 'English'
                            : 'Soomaali',
                  ),
                  trailing: DropdownButton<String>(
                    value: langNotifier.value,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(value: 'so', child: Text('Soomaali')),
                      DropdownMenuItem(value: 'en', child: Text('English')),
                      DropdownMenuItem(value: 'ar', child: Text('العربية')),
                    ],
                    onChanged: (val) async {
                      if (val == null) return;
                      langNotifier.value = val;
                      await _storage.setLanguageCode(val);
                      setState(() {});
                    },
                  ),
                ),
              ],
            ),
          ),
          const SectionTitle('Ogeysiisyada (Notifications)'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Ogeysiiska Aadaanka (5 Salaadood)'),
                  subtitle: Text('Magaalada: ${city.name}'),
                  secondary: const Icon(Icons.mosque_rounded),
                  value: _storage.adanNotifEnabled,
                  onChanged: (v) async {
                    await _storage.setAdanNotifEnabled(v);
                    await _updateNotifications();
                  },
                ),
                if (_storage.adanNotifEnabled) ...[
                  for (final (key, label) in prayerKeys)
                    CheckboxListTile(
                      dense: true,
                      contentPadding:
                          const EdgeInsets.only(left: 56, right: 16),
                      title: Text(label),
                      value: _storage.getPrayerNotifEnabled(key),
                      onChanged: (v) async {
                        await _storage.setPrayerNotifEnabled(key, v ?? true);
                        await _updateNotifications();
                      },
                    ),
                ],
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Ogeysiis Aamusan (Silent)'),
                  subtitle: const Text('Cod la\'aan (kaliya qoraal)'),
                  secondary: const Icon(Icons.notifications_off_outlined),
                  value: _storage.silentAdhanNotif,
                  onChanged: (v) async {
                    await _storage.setSilentAdhanNotif(v);
                    await _updateNotifications();
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Adkaar Sabax & Masaa'),
                  subtitle: Text(
                    'Subax ${_storage.morningAdhkarHour.toString().padLeft(2, '0')}:${_storage.morningAdhkarMinute.toString().padLeft(2, '0')} • Fiid ${_storage.eveningAdhkarHour.toString().padLeft(2, '0')}:${_storage.eveningAdhkarMinute.toString().padLeft(2, '0')}',
                  ),
                  secondary: const Icon(Icons.wb_twilight_rounded),
                  value: _storage.adhkarNotifEnabled,
                  onChanged: (v) async {
                    await _storage.setAdhkarNotifEnabled(v);
                    await _updateNotifications();
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Xusuusinta 90 Maalin Challenge'),
                  subtitle: const Text('Maalin kasta 08:00 PM'),
                  secondary: const Icon(Icons.flag_rounded),
                  value: _storage.challengeNotifEnabled,
                  onChanged: (v) async {
                    await _storage.setChallengeNotifEnabled(v);
                    await _updateNotifications();
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.notifications_active_rounded),
                  title: const Text('Tijaabi Ogeysiiska'),
                  subtitle: const Text('Dir ogeysiis tijaabo ah hadda'),
                  onTap: () async {
                    await NotificationService.instance.showTestNotification();
                  },
                ),
              ],
            ),
          ),
          const SectionTitle('Xisaabinta Salaadda & Hijriga'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.location_city_rounded),
                  title: const Text('Magaalada'),
                  subtitle: Text('${city.name}, ${city.country}'),
                  trailing: DropdownButton<String>(
                    // 'gps' is not in the list; a value with no matching item crashes.
                    value: cityLocations.any((c) => c.id == city.id)
                        ? city.id
                        : null,
                    hint: const Text('GPS'),
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final c in cityLocations)
                        DropdownMenuItem(value: c.id, child: Text(c.name)),
                    ],
                    onChanged: (val) async {
                      if (val == null) return;
                      // Otherwise GPS keeps overriding the chosen city.
                      await _storage.setUseGpsLocation(false);
                      await _storage.setCityId(val);
                      await _updateNotifications();
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.calculate_rounded),
                  title: const Text('Habka Xisaabinta'),
                  subtitle:
                      Text(PrayerService.methodLabel(_storage.calcMethod)),
                  trailing: DropdownButton<String>(
                    value: _storage.calcMethod,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final m in methods)
                        DropdownMenuItem(
                          value: m,
                          child: Text(PrayerService.methodShortLabel(m)),
                        ),
                    ],
                    onChanged: (val) async {
                      if (val == null) return;
                      await _storage.setCalcMethod(val);
                      await _updateNotifications();
                    },
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Xisaabinta Casar ee Hanafi'),
                  subtitle: const Text(
                    'Haddii la damiyo waxaa la adeegsanayaa Shaafici/Jumhuur',
                  ),
                  secondary: const Icon(Icons.schedule_rounded),
                  value: _storage.hanafiAsr,
                  onChanged: (v) async {
                    await _storage.setHanafiAsr(v);
                    await _updateNotifications();
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.nights_stay_rounded),
                  title: const Text('Hagaajinta Taariikhda Hijriga'),
                  subtitle: Text(
                    'Farqiga bisha: ${_storage.hijriOffsetDays >= 0 ? '+${_storage.hijriOffsetDays}' : '${_storage.hijriOffsetDays}'} maalin',
                  ),
                  trailing: DropdownButton<int>(
                    value: _storage.hijriOffsetDays,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(value: -2, child: Text('-2 maalin')),
                      DropdownMenuItem(value: -1, child: Text('-1 maalin')),
                      DropdownMenuItem(value: 0, child: Text('0 (Caadi)')),
                      DropdownMenuItem(value: 1, child: Text('+1 maalin')),
                      DropdownMenuItem(value: 2, child: Text('+2 maalin')),
                    ],
                    onChanged: (val) async {
                      if (val == null) return;
                      await _storage.setHijriOffsetDays(val);
                      setState(() {});
                    },
                  ),
                ),
              ],
            ),
          ),
          const SectionTitle('Quraanka & Codka (Audio)'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  title: Text(
                    availableQaris
                        .firstWhere(
                          (q) => q.id == _storage.selectedQari,
                          orElse: () => availableQaris.first,
                        )
                        .name,
                  ),
                  trailing: DropdownButton<String>(
                    value: _storage.selectedQari,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final q in availableQaris)
                        DropdownMenuItem(value: q.id, child: Text(q.name)),
                    ],
                    onChanged: (val) async {
                      if (val == null) return;
                      await _storage.setSelectedQari(val);
                      setState(() {});
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.delete_sweep_rounded),
                  title: const Text('Maamul Kaydka Offline'),
                  subtitle: const Text('Tirtir suuradaha Quraanka ee kaydsan'),
                  onTap: () async {
                    await DatabaseService.instance.deleteAllQuranCache();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                            'Kaydka offline ee Quraanka waa la nadiifiyey.'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SectionTitle('Kaydka Xogta & Ku Saabsan'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.download_rounded),
                  title: const Text('Koobi Xogtaada (JSON Backup)'),
                  subtitle: const Text('Bookmarks, Salaadaha & Sadaqada'),
                  onTap: () async {
                    final json =
                        await DatabaseService.instance.exportBackupJson();
                    await Clipboard.setData(ClipboardData(text: json));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Xogtaada JSON waa la koobiyey!'),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text('Ku saabsan JABRA & Asturnaanta'),
                  subtitle: const Text('Nooca App-ka: v3.0.0+1'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AboutPrivacyPage()),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
