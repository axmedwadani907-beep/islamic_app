# JABRA ISLAMIC APP — Release & QA Checklist (Phase 14)

## 1. App Identity & Branding
- Application Name: **JABRA** (or **JABRA Islamic App**) in `android/app/src/main/AndroidManifest.xml` (`android:label`).
- Package Identifier: Verify unique `applicationId` in `android/app/build.gradle.kts` (e.g. `com.jabra.islamic`).
- Version: `3.0.0+1` (`pubspec.yaml`).
- App Icon & Splash Screen: Configure adaptive launcher icon (`mipmap-*`) and splash screen (`launch_background.xml`) using deep Islamic green (`#073B2D`) and gold (`#D4A84B`).

## 2. Android Permissions (`android/app/src/main/AndroidManifest.xml`)
Ensure only necessary permissions are included:
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
```

## 3. Release Signing (`android/app/build.gradle.kts`)
1. Generate an upload keystore:
   ```bash
   keytool -genkey -v -keystore jabra-upload-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias jabra
   ```
2. Configure `android/key.properties` (never commit `.jks` or `key.properties` to Git).
3. Build release App Bundle or APK:
   ```bash
   flutter build appbundle --release
   flutter build apk --release
   ```

## 4. Pre-Release Verification Commands
```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
flutter run --release
```

## 5. Samsung Physical Device QA Checklist
- Verify `SafeArea`, bottom navigation clearance, and zero card overflow on Light & Dark modes.
- Verify Arabic text alignment and harakat rendering.
- Verify offline Quran reading after downloading Surahs, plus Pause/Resume/Cancel/Delete.
- Verify consecutive Quran Ayah audio playback, speed, repeat, and airplane-mode error messages.
- Verify GPS prayer times, Qibla compass calibration, and local Adhan/Adhkar notifications.

## 6. Islamic Content & Privacy Review
- Have a qualified Islamic scholar review all Somali/English translations, Hadith references, 99 Names explanations, and Zakat guidance before publishing.
- Confirm Privacy Policy link/content matches `lib/screens/about_privacy_page.dart`.


## Review follow-ups (needs a machine with Flutter)
- [ ] `flutter analyze` and `flutter test` (edits were made without a compiler)
- [ ] Confirm `quran-uthmani` ayah 1 Bismillah handling on a real response
- [ ] Confirm audio CDN bitrate for ar.abdulbasitmurattal (set to 192)
- [ ] Confirm hadith refs: Muslim 2709 / Tirmidhi 3604; Muslim 2692/2694 for the 100x tasbih
