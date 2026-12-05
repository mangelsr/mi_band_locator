# Google Play Store Release Guide — Mi Band Radar

- **Application ID (`applicationId`):** `io.github.mangelsr.mi_band_locator`
- **Version:** `1.0.0` (`versionCode: 1` in `pubspec.yaml`)
- **Min SDK:** API 24 (Android 7.0) | **Target SDK:** API 36 (Android 16) | **Compile SDK:** API 37

---

## 1. Upload Keystore & Signing Setup

Release builds read signing credentials from `android/key.properties` (already listed in `android/.gitignore`).

### Option A: Generate a new upload keystore
```bash
keytool -genkey -v \
  -keystore android/upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias upload
```

### Option B: Configure `android/key.properties`
Copy `android/key.properties.example` to `android/key.properties` and enter your keystore path and passwords:
```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=../upload-keystore.jks
```
*(Or point `storeFile` to an existing `.jks` path such as `/home/miguel/upload-keystore.jks` if reusing your Play upload key.)*

---

## 2. Build Signed Play Store App Bundle (`.aab`)

```bash
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build appbundle --release \
  --obfuscate \
  --split-debug-info=build/app/outputs/symbols
```

Artifacts produced:
- **Play Store Bundle:** `build/app/outputs/bundle/release/app-release.aab`
- **Dart Obfuscation Symbols:** `build/app/outputs/symbols/`
- **R8 Mapping File:** `build/app/outputs/mapping/release/mapping.txt`
- **Native Debug Symbols:** Embedded inside the AAB (`ndk.debugSymbolLevel = "SYMBOL_TABLE"`) so Google Play Console receives native crash symbolication automatically without needing a manual symbols ZIP upload.

---

## 3. Store Listing Copy (Ready for Play Console)

> **Trademark / Policy Note:** To minimize automated Play Store impersonation flags on third-party accessory utilities, consider phrasing the public store title as **`Radar for Mi Band & Smart Band`** (or keeping **`Mi Band Radar`** if your account includes clear disclaimer text in the full description).

### English (`en-US`)
- **Short description (<= 80 chars):**
  `Ad-free BLE radar to locate your lost Mi Band, Smart Band, or Amazfit.` *(69 chars)*
- **Full description:**
  Find your misplaced Xiaomi Mi Band, Xiaomi Smart Band, Amazfit, or Redmi wearable using live Bluetooth Low Energy (BLE) signal strength.

  **Features:**
  - **Tactical BLE Radar:** Real-time proximity rings (`< 1m`, `3m`, `7m`, `15m`) driven by smoothed RSSI values.
  - **Smart Wearable Detection:** Highlights Xiaomi / Huami devices by advertised name, manufacturer ID (`0x0157`, `0x038F`), and BLE service UUIDs (`FEE0`, `FEE1`, `FE95`).
  - **Signal Trend & Haptic Sonar:** Live sparkline and optional Geiger-style haptic pulses that accelerate as you approach your band.
  - **Direct GATT Tracking & Vibration:** Poll live RSSI over GATT for already-paired bands and send an Immediate Alert vibration ping on supported models.
  - **Manual MAC Targeting:** Lock onto any known Bluetooth MAC address even when your band hides its broadcast name.
  - **100% Private & Ad-Free:** No ads, no accounts, no analytics, and no data leaves your device.

  *Disclaimer: Independent third-party utility; not affiliated with or endorsed by Xiaomi Inc. or Zepp Health.*

### Español (`es-ES` / `es-419`)
- **Descripción corta (<= 80 chars):**
  `Radar BLE sin anuncios para encontrar tu Mi Band, Smart Band o Amazfit.` *(70 chars)*
- **Descripción completa:**
  Encuentra tu pulsera Xiaomi Mi Band, Xiaomi Smart Band, Amazfit o Redmi perdida usando la intensidad de señal Bluetooth Low Energy (BLE) en tiempo real.

  **Características:**
  - **Radar BLE Táctico:** Anillos de proximidad (`< 1m`, `3m`, `7m`, `15m`) con filtrado EMA de señal RSSI.
  - **Detección Inteligente:** Identifica pulseras Xiaomi / Huami por nombre, ID de fabricante (`0x0157`, `0x038F`) y servicios BLE (`FEE0`, `FEE1`, `FE95`).
  - **Tendencia y Pulso Háptico:** Gráfico de señal en vivo y vibración estilo Geiger que acelera al acercarte.
  - **Rastreo Directo GATT y Vibración:** Lectura RSSI por GATT para pulseras ya vinculadas y alerta de vibración en modelos compatibles.
  - **Búsqueda por MAC Manual:** Rastrea una dirección MAC conocida incluso si la pulsera oculta su nombre.
  - **100% Privada y Sin Anuncios:** Sin publicidad, sin cuentas y sin rastreadores.

  *Aviso: Utilidad independiente de terceros; no está afiliada ni respaldada por Xiaomi Inc. ni Zepp Health.*

---

## 4. Play Console Forms & Assets Checklist

- **Graphics included in `play_store/`:**
  - App Icon (512x512): `play_store/ic_launcher_512.png`
  - Feature Graphic (1024x500): `play_store/feature_graphic_1024x500.png`
  - Phone Screenshots: Capture 2–8 screenshots (`1080x2400` or similar 9:16) on an Android device/emulator.
- **Privacy Policy:** `docs/privacy-policy.html` (host via GitHub Pages at `https://mangelsr.github.io/mi_band_locator/privacy-policy.html`).
- **Data Safety Form:**
  - *Does your app collect or share any of the required user data types?* -> **No** (all BLE scanning happens strictly in RAM with `neverForLocation` on Android 12+).
- **App Content / Permissions Justification:**
  - `BLUETOOTH_SCAN` (`neverForLocation`) & `BLUETOOTH_CONNECT`: Core functionality to scan nearby BLE peripherals and read RSSI / trigger find vibration.
  - `ACCESS_FINE_LOCATION` (`maxSdkVersion="30"`): Required by Android <= 11 OS policy to receive BLE scan callbacks; GPS is never accessed.
- **Dependency License Note (`flutter_blue_plus`):**
  - Free for non-commercial / personal / open-source distribution; review `flutter_blue_plus` commercial license terms if you add paid monetization later.
