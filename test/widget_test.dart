import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:mi_band_locator/main.dart';
import 'package:mi_band_locator/models/ble_device_signal.dart';
import 'package:mi_band_locator/services/ble_radar_controller.dart';

class FakeBleRadarBackend implements BleRadarBackend {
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
  String vibrationResponse = '¡Alerta de vibración enviada a la pulsera!';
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
  Future<String> triggerVibrationAlert(String deviceId) async =>
      vibrationResponse;

  void dispose() {
    adapterController.close();
    scanningController.close();
    packetsController.close();
  }
}

void main() {
  group('XiaomiBandDetector', () {
    test('detects Mi Band by name, manufacturer ID, and service UUID', () {
      final byName = XiaomiBandDetector.analyze(
        name: 'Xiaomi Smart Band 8',
        manufacturerIds: const [],
        serviceUuids: const [],
      );
      expect(byName.isLikelyMiBand, isTrue);

      final byHuami = XiaomiBandDetector.analyze(
        name: '',
        manufacturerIds: const [0x0157],
        serviceUuids: const [],
      );
      expect(byHuami.isLikelyMiBand, isTrue);
      expect(byHuami.reason, contains('Huami'));

      final byService = XiaomiBandDetector.analyze(
        name: '',
        manufacturerIds: const [],
        serviceUuids: const ['0000fee0-0000-1000-8000-00805f9b34fb'],
      );
      expect(byService.isLikelyMiBand, isTrue);

      final unrelated = XiaomiBandDetector.analyze(
        name: 'JBL Flip 6',
        manufacturerIds: const [0x004C],
        serviceUuids: const ['180a'],
      );
      expect(unrelated.isLikelyMiBand, isFalse);
    });
  });

  group('BleDeviceSignal', () {
    test('smooths RSSI with EMA, tracks best RSSI, and detects trend', () {
      final t0 = DateTime(2026, 12, 3, 23, 0, 0);
      var signal = BleDeviceSignal.initial(
        id: 'C4:7C:8D:11:22:33',
        name: 'Mi Smart Band 6',
        rssi: -86,
        timestamp: t0,
      );

      expect(signal.proximityZoneAt(t0), ProximityZone.far);
      expect(signal.bestRssi, -86);

      // Walk closer: RSSI improves from -84 -> -52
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

      // Stale signal transitions to lost zone
      final lateTime = t0.add(const Duration(seconds: 20));
      expect(signal.proximityZoneAt(lateTime), ProximityZone.lost);
    });
  });

  group('BleRadarController', () {
    test('prioritizes Xiaomi devices, filters, and supports manual MAC', () async {
      final fake = FakeBleRadarBackend();
      final now = DateTime(2026, 12, 3, 23, 10, 0);
      final controller = BleRadarController(
        backend: fake,
        clock: () => now,
      );

      await controller.initialize();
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
      // Xiaomi band should sort above stronger non-Xiaomi TV
      expect(controller.filteredDevices.first.id, 'C4:7C:8D:00:00:02');

      controller.setOnlyXiaomi(true);
      expect(controller.filteredDevices.length, 1);

      // Add manual MAC
      final ok = controller.addManualMac('11-22-33-44-55-66', customName: 'Mi Band 7');
      expect(ok, isTrue);
      expect(controller.selectedDeviceId, '11:22:33:44:55:66');

      controller.dispose();
      fake.dispose();
    });
  });

  testWidgets('MiBandRadarApp renders radar, locks onto Mi Band, and triggers vibration', (
    WidgetTester tester,
  ) async {
    final fake = FakeBleRadarBackend();
    final now = DateTime(2026, 12, 3, 23, 15, 0);
    final controller = BleRadarController(
      backend: fake,
      clock: () => now,
    );

    await tester.pumpWidget(MiBandRadarApp(controller: controller));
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

    // Tap the Xiaomi band card to lock the radar onto it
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

    // Also verify GATT direct tracking toggle
    await tester.ensureVisible(find.text('Rastreo GATT'));
    await tester.pump();
    await tester.tap(find.text('Rastreo GATT'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(fake.gattConnected, isTrue);
    expect(find.text('Detener GATT'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    fake.dispose();
  });
}
