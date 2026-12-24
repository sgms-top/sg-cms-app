<!--
  =====================================================================
  SG APP — White-Label Reference & Copyright
  =====================================================================
  Copyright © SGWA (https://sgwa.net). All rights reserved.

  Current Default App Configuration:
  - App Name:           SG APP
  - Package / Bundle:   net.sgwa.cms
  - Default Domain:     rd.sgwa.net
  - Default BASE_URL:   https://rd.sgwa.net/api/v1/app
  - Apple Team ID:      86QG48T2U3
  - Android Debug SHA-256:
    64:0F:4B:D1:BB:4A:C9:2C:E5:F5:F0:B8:ED:91:69:B7:A5:84:E6:89:30:26:9C:05:1A:DF:77:B4:93:5C:C7:1B
  =====================================================================
-->

# White-Label Build Checklist

This Flutter app is fully White-Label ready. Branding (logos, light/dark colors), languages, Firebase FCM client config, Realtime config, and Passkey Relying Party IDs (`rpId`) are all loaded dynamically from the backend API (`/api/v1/app/config`).

To clone and build the app for a new client, follow these **3 steps**:

---

## Step 1: Set Client App Identity (Name, Package/Bundle ID, Icons)

1. **Android**
   - `android/app/build.gradle.kts` → update `namespace` and `applicationId` (e.g. `com.client.app`).
   - `android/app/src/main/AndroidManifest.xml` → update `android:label="Client App"`.
   - Move `MainActivity.kt` to match the new package path if changing `namespace`.
2. **iOS**
   - `ios/Runner.xcodeproj/project.pbxproj` → update `PRODUCT_BUNDLE_IDENTIFIER` (for `Debug`, `Release`, `Profile`) and `DEVELOPMENT_TEAM`.
   - `ios/Runner/Info.plist` → update `CFBundleDisplayName` and `CFBundleName`.
3. **Icons & Fallback Splash Logo**
   - Replace `assets/icon/splash_logo.png` (and regenerate launcher icons for Android/iOS).
   - *(Note: The live logo & colors are fetched automatically from `GET /api/v1/app/config`.)*

---

## Step 2: Configure Associated Domain (for Passkeys)

Update the client domain in both iOS entitlement files:
- `ios/Runner/Runner.entitlements`:
  ```xml
  <string>webcredentials:client.example.com</string>
  ```
- `ios/Runner/RunnerDebug.entitlements`:
  ```xml
  <string>webcredentials:client.example.com?mode=developer</string>
  ```

And in the client's **Web Dashboard → Settings → Mobile App**:
- Set **Apple Team ID** & **Bundle ID** (serves `/.well-known/apple-app-site-association`).
- Set **Android SHA-256 Cert Fingerprints** (serves `/.well-known/assetlinks.json`).
- Enter **Firebase Cloud Messaging (FCM)** client keys & Service Account JSON (no `GoogleService-Info.plist` or `google-services.json` needed in the Flutter repo!).

---

## Step 3: Build with `--dart-define=BASE_URL`

Pass the client's API base URL at build time — **no Dart files need to be edited**:

```bash
# Android APK / AppBundle
flutter build appbundle --release \
  --dart-define=BASE_URL=https://client.example.com/api/v1/app

# iOS IPA
flutter build ipa --release \
  --dart-define=BASE_URL=https://client.example.com/api/v1/app

# Local Run / Testing
flutter run --dart-define=BASE_URL=https://client.example.com/api/v1/app
```
