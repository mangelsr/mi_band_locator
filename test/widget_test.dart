import 'dart:async';

// GetX 4.7.3 binds MaterialApp/Theme via flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:mi_band_locator/app/mi_band_radar_app.dart';
import 'package:mi_band_locator/app/radar_bindings.dart';
import 'package:mi_band_locator/band_radar/domain/band_signal.dart';
import 'package:mi_band_locator/band_radar/domain/proximity_zone.dart';
import 'package:mi_band_locator/band_radar/domain/signal_trend.dart';
import 'package:mi_band_locator/band_radar/domain/xiaomi_band_detector.dart';
import 'package:mi_band_locator/band_radar/state/band_radar_controller.dart';
import 'package:mi_band_locator/bluetooth/domain/ble_gateway.dart';
import 'package:mi_band_locator/bluetooth/domain/ble_models.dart';
import 'package:mi_band_locator/localization/radar_translations.dart';
import 'package:mi_band_locator/localization/translation_keys.dart';
import 'package:mi_band_locator/manual_target/domain/mac_address_validator.dart';

class FakeBleGateway implements BleGateway {
  final StreamController<BleAdapterStatus> adapterController =
      StreamController<BleAdapterStatus>.broadcast();
  final StreamController<bool> scanningController =
      StreamController<bool>.broadcast();
  final StreamController<List<BleScanPacket>> packetsController =
      StreamController<List<BleScanPacket>>.broadcast();

  bool supported = true;
  BlePermissionState permissionState = BlePermissionState.granted;
  List<BleKnownDevice> knownDevices = const [];
  int? rssiToReturn = -58;
  BleVibrationOutcome vibrationOutcome =
      BleVibrationOutcome.immediateAlertSent;
  bool scanStarted = false;
  bool gattConnected = false;

  @override
  Stream<BleAdapterStatus> get adapterStatusStream => adapterController.stream;

  @override
  Stream<bool> get isScanningStream => scanningController.stream;

  @override
  Stream<List<BleScanPacket>> get scanPacketsStream => packetsController.stream;

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<BlePermissionState> ensurePermissions() async => permissionState;

  @override
  Future<void> openSettings() async {}

  @override
  Future<void> turnOnBluetooth() async {
    adapterController.add(BleAdapterStatus.on);
  }

  @override
  Future<List<BleKnownDevice>> getKnownDevices() async => knownDevices;

  @override
  Future<void> startScan() async {
    scanStarted = true;
    scanningController.add(true);
  }

  @override
  Future<void> stopScan() async {
    scanStarted = false;
    scanningController.add(false);
  }

  @override
  Future<void> connect(String deviceId) async {
    gattConnected = true;
  }

  @override
  Future<void> disconnect(String deviceId) async {
    gattConnected = false;
  }

  @override
  Future<int?> readRssi(String deviceId) async => rssiToReturn;

  @override
  Future<BleVibrationOutcome> triggerVibrationAlert(String deviceId) async =>
      vibrationOutcome;

  void dispose() {
    adapterController.close();
    scanningController.close();
    packetsController.close();
  }
}

void main() {
  setUp(() {
    Get.testMode = true;
    Get.reset();
    Get.addTranslations(RadarTranslations().keys);
    Get.locale = const Locale('es', 'ES');
    Get.fallbackLocale = RadarTranslations.fallbackLocale;
  });

  tearDown(() {
    Get.reset();
  });

  group('XiaomiBandDetector & MacAddressValidator', () {
    test('detects Mi Band by name, manufacturer ID, and service UUID', () {
      final byName = XiaomiBandDetector.analyze(
        name: 'Xiaomi Smart Band 8',
        manufacturerIds: const [],
        serviceUuids: const [],
      );
      expect(byName.isLikelyMiBand, isTrue);
      expect(byName.type, BandMatchType.name);

      final byHuami = XiaomiBandDetector.analyze(
        name: '',
        manufacturerIds: const [0x0157],
        serviceUuids: const [],
      );
      expect(byHuami.isLikelyMiBand, isTrue);
      expect(byHuami.type, BandMatchType.huamiManufacturer);

      final byService = XiaomiBandDetector.analyze(
        name: '',
        manufacturerIds: const [],
        serviceUuids: const ['0000fee0-0000-1000-8000-00805f9b34fb'],
      );
      expect(byService.isLikelyMiBand, isTrue);
      expect(byService.type, BandMatchType.bleService);

      final unrelated = XiaomiBandDetector.analyze(
        name: 'JBL Flip 6',
        manufacturerIds: const [0x004C],
        serviceUuids: const ['180a'],
      );
      expect(unrelated.isLikelyMiBand, isFalse);
    });

    test('normalizes valid MAC formats and rejects invalid ones', () {
      expect(
        MacAddressValidator.normalize('c4-7c-8d-1a-2b-3c'),
        'C4:7C:8D:1A:2B:3C',
      );
      expect(
        MacAddressValidator.normalize('c47c8d1a2b3c'),
        'C4:7C:8D:1A:2B:3C',
      );
      expect(MacAddressValidator.normalize('invalid-mac'), isNull);
    });
  });

  group('BandSignal', () {
    test('smooths RSSI with EMA, tracks best RSSI, and detects trend', () {
      final t0 = DateTime(2026, 12, 3, 23, 0, 0);
      var signal = BandSignal.initial(
        id: 'C4:7C:8D:11:22:33',
        name: 'Mi Smart Band 6',
        rssi: -86,
        timestamp: t0,
      );

      expect(signal.proximityZoneAt(t0), ProximityZone.far);
      expect(signal.bestRssi, -86);

      final samples = [-84, -82, -74, -66, -58, -52];
      for (var i = 0; i < samples.length; i++) {
        signal = signal.withNewSample(
          rssi: samples[i],
          timestamp: t0.add(Duration(seconds: i + 1)),
        );
      }

      expect(signal.bestRssi, -52);
      expect(signal.smoothedRssi, greaterThan(-68));
      expect(signal.trend, SignalTrend.approaching);
      expect(
        signal.normalizedRadarRadiusAt(t0.add(const Duration(seconds: 6))),
        lessThan(0.55),
      );

      final lateTime = t0.add(const Duration(seconds: 20));
      expect(signal.proximityZoneAt(lateTime), ProximityZone.lost);
    });
  });

  group('BandRadarController (GetX)', () {
    test('prioritizes Xiaomi devices, supports manual MAC, and translates', () async {
      final fake = FakeBleGateway();
      final now = DateTime(2026, 12, 3, 23, 10, 0);
      final controller = Get.put(
        BandRadarController(
          gateway: fake,
          clock: () => now,
        ),
      );

      await Future<void>.delayed(Duration.zero);
      fake.adapterController.add(BleAdapterStatus.on);

      fake.packetsController.add([
        BleScanPacket(
          id: 'AA:BB:CC:DD:EE:01',
          name: 'TV Sala',
          rssi: -45,
          timestamp: now,
        ),
        BleScanPacket(
          id: 'C4:7C:8D:00:00:02',
          name: '',
          rssi: -76,
          manufacturerIds: const [XiaomiBandDetector.huamiManufacturerId],
          timestamp: now,
        ),
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(controller.totalDiscoveredCount, 2);
      expect(controller.xiaomiDetectedCount, 1);
      expect(controller.filteredDevices.first.id, 'C4:7C:8D:00:00:02');

      controller.setOnlyXiaomi(true);
      expect(controller.filteredDevices.length, 1);

      final ok = controller.addManualMac(
        '11-22-33-44-55-66',
        customName: 'Mi Band 7',
      );
      expect(ok, isTrue);
      expect(controller.selectedDeviceId.value, '11:22:33:44:55:66');

      expect(TranslationKeys.zoneImmediateLabel.tr, '¡AQUÍ ESTÁ!');
      Get.locale = const Locale('en', 'US');
      expect(TranslationKeys.zoneImmediateLabel.tr, 'RIGHT HERE!');

      Get.delete<BandRadarController>();
      fake.dispose();
    });
  });

  testWidgets(
    'MiBandRadarApp renders radar, locks onto Mi Band, triggers vibration, and switches language',
    (WidgetTester tester) async {
      final fake = FakeBleGateway();
      final now = DateTime(2026, 12, 3, 23, 15, 0);

      await tester.pumpWidget(
        MiBandRadarApp(
          initialLocale: const Locale('es', 'ES'),
          initialBinding: RadarBindings(
            gatewayOverride: fake,
            clockOverride: () => now,
          ),
        ),
      );
      await tester.pump();

      fake.adapterController.add(BleAdapterStatus.on);
      fake.packetsController.add([
        BleScanPacket(
          id: 'DE:AD:BE:EF:00:01',
          name: 'Xiaomi Smart Band 8',
          rssi: -53,
          timestamp: now,
        ),
      ]);
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Mi Band Radar'), findsOneWidget);
      expect(find.text('Xiaomi Smart Band 8'), findsOneWidget);

      await tester.tap(find.text('Xiaomi Smart Band 8'));
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('¡AQUÍ ESTÁ!'), findsOneWidget);
      expect(find.text('Hacer vibrar'), findsOneWidget);

      await tester.ensureVisible(find.text('Hacer vibrar'));
      await tester.pump();
      await tester.tap(find.text('Hacer vibrar'));
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        find.text('¡Alerta de vibración enviada a la pulsera!'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Rastreo GATT'));
      await tester.pump();
      await tester.tap(find.text('Rastreo GATT'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(fake.gattConnected, isTrue);
      expect(find.text('Detener GATT'), findsOneWidget);

      // Switch language via GetX controller
      Get.find<BandRadarController>().changeLocale(const Locale('en', 'US'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('RIGHT HERE!'), findsOneWidget);
      expect(find.text('Vibrate band'), findsOneWidget);
      expect(find.text('Stop GATT'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      Get.delete<BandRadarController>();
      fake.dispose();
    },
  );
}
