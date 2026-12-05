# Mi Band Radar (`mi_band_locator`)

Ad-free, privacy-first Bluetooth Low Energy (BLE) radar application built with Flutter to locate lost **Xiaomi Mi Band / Smart Band / Amazfit / Huami** wearables — without ads, trackers, or accounts.

---

## Features

- **Tactical BLE Radar UI**: Animated sonar sweep and concentric proximity rings (`< 1m`, `3m`, `7m`, `15m`) mapping smoothed RSSI to radial distance.
- **Smart Xiaomi / Huami Detection**: Automatically highlights wearables by advertised name (`Mi Band`, `Xiaomi Smart Band`, `Amazfit`, `Redmi`, etc.), Bluetooth SIG manufacturer IDs (`0x0157` Huami/Zepp, `0x038F` Xiaomi), and GATT service UUIDs (`FEE0`, `FEE1`, `FE95`).
- **Signal Smoothing & Trend Graph**: Exponential Moving Average (EMA) RSSI filtering, peak signal tracking, proximity zones, approximate distance estimation, and a real-time sparkline showing whether you are getting closer or moving away.
- **Geiger-style Haptic Sonar**: Optional haptic pulse cadence that speeds up as you approach your band.
- **Direct GATT Tracking & Vibration Alert**: Supports polling live RSSI over GATT (`readRssi`) for paired/connected bands that stop advertising, plus an optional Immediate Alert (`0x1802` / `0x1811`) vibration ping when supported by the band.
- **Manual MAC Targeting**: Enter a known Bluetooth MAC address (`AA:BB:CC:DD:EE:FF`) directly if your band hides its broadcast name.
- **Internationalization (i18n)**: Powered by GetX with automatic device locale detection and live in-app switching for **Español (`es`)**, **English (`en`)**, and **Português (`pt`)**.

---

## Architecture (Screaming Architecture + GetX)

The `lib/` directory is structured around domain capabilities rather than technical layers:

```text
lib/
├── main.dart
├── app/                         # App bootstrap, theme, and GetX DI bindings
│   ├── mi_band_radar_app.dart
│   ├── radar_bindings.dart
│   └── radar_theme.dart
├── band_radar/                  # Core radar tracking domain, state, and UI
│   ├── domain/
│   │   ├── band_signal.dart
│   │   ├── proximity_zone.dart
│   │   ├── signal_trend.dart
│   │   └── xiaomi_band_detector.dart
│   ├── state/
│   │   └── band_radar_controller.dart
│   └── presentation/
│       ├── pages/band_radar_page.dart
│       └── widgets/
├── bluetooth/                   # BLE gateway abstraction & FlutterBluePlus impl
│   ├── domain/
│   └── infrastructure/
├── localization/                # GetX Translations (ES / EN / PT)
├── manual_target/               # Manual MAC validation & lock dialog
└── search_tips/                 # Practical search tips & privacy sheet
```

### Stack

- **Flutter** (`material_ui`)
- **GetX (`get`)** for reactive state management (`GetxController`, `Obx`), dependency injection (`Bindings`), and internationalization (`Translations`, `.tr`, `Get.updateLocale`).
- **`flutter_blue_plus`** for BLE scanning, bonded/system device lookup, and GATT RSSI polling.
- **`permission_handler`** for Android 12+ (`BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT`) and legacy Android (`ACCESS_FINE_LOCATION`) runtime permissions.

---

## Getting Started

### Prerequisites

- Flutter SDK (`3.50+` / Dart `3.14+`)
- Android SDK (API 37 `compileSdk` configured in `android/app/build.gradle.kts`)

### Install Dependencies & Run Tests

```bash
flutter pub get
flutter analyze
flutter test
```

### Build for Android

```bash
# Release APK
flutter build apk --release

# Play Store App Bundle (configure release signing keystore first)
flutter build appbundle --release
```

### Store Publishing Checklist

1. Copy `android/key.properties.example` to `android/key.properties` and configure your upload keystore credentials (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`).
2. Android `applicationId` and namespace are configured as `io.github.mangelsr.mi_band_locator` in `android/app/build.gradle.kts` (review `CFBundleIdentifier` in iOS Runner settings before App Store builds).
3. Custom adaptive launcher icons, dark launch screen, privacy policy (`docs/privacy-policy.html`), and Play Store assets (`play_store/LISTING.md`, `play_store/ic_launcher_512.png`, `play_store/feature_graphic_1024x500.png`) are included.
4. Note that `flutter_blue_plus` uses a dual license (free for personal/nonprofit/educational use; commercial license required for commercial distribution — check the `flutter_blue_plus` license terms if publishing commercially).

---

## License

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.
