import 'dart:async';

import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:mi_band_locator/band_radar/state/band_radar_controller.dart';
import 'package:mi_band_locator/bluetooth/domain/ble_gateway.dart';
import 'package:mi_band_locator/bluetooth/domain/ble_models.dart';
import 'package:mi_band_locator/localization/radar_translations.dart';

class MockBleGateway implements BleGateway {
  final StreamController<BleAdapterStatus> adapterController =
      StreamController<BleAdapterStatus>.broadcast();
  final StreamController<bool> scanningController =
      StreamController<bool>.broadcast();
  final StreamController<List<BleScanPacket>> packetsController =
      StreamController<List<BleScanPacket>>.broadcast();

  bool supported = true;
  BlePermissionState permissionState = BlePermissionState.granted;
  List<BleKnownDevice> knownDevices = const [];
  Object? startScanError;
  Object? turnOnError;
  Object? connectError;
  Object? readRssiError;
  Object? vibrationError;
  int? rssiToReturn = -58;
  BleVibrationOutcome vibrationOutcome =
      BleVibrationOutcome.immediateAlertSent;

  bool openSettingsCalled = false;
  bool turnOnCalled = false;
  bool scanStarted = false;
  bool scanStopped = false;
  bool connected = false;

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
  Future<void> openSettings() async {
    openSettingsCalled = true;
  }

  @override
  Future<void> turnOnBluetooth() async {
    if (turnOnError != null) throw turnOnError!;
    turnOnCalled = true;
    adapterController.add(BleAdapterStatus.on);
  }

  @override
  Future<List<BleKnownDevice>> getKnownDevices() async => knownDevices;

  @override
  Future<void> startScan() async {
    if (startScanError != null) throw startScanError!;
    scanStarted = true;
    scanningController.add(true);
  }

  @override
  Future<void> stopScan() async {
    scanStopped = true;
    scanningController.add(false);
  }

  @override
  Future<void> connect(String deviceId) async {
    if (connectError != null) throw connectError!;
    connected = true;
  }

  @override
  Future<void> disconnect(String deviceId) async {
    connected = false;
  }

  @override
  Future<int?> readRssi(String deviceId) async {
    if (readRssiError != null) throw readRssiError!;
    return rssiToReturn;
  }

  @override
  Future<BleVibrationOutcome> triggerVibrationAlert(String deviceId) async {
    if (vibrationError != null) throw vibrationError!;
    return vibrationOutcome;
  }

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

  tearDown(Get.reset);

  test('handles unsupported BLE hardware', () async {
    final gateway = MockBleGateway()..supported = false;
    final ctrl = BandRadarController(gateway: gateway);
    await ctrl.initialize();

    expect(ctrl.adapterStatus.value, BleAdapterStatus.unsupported);
    expect(ctrl.errorMessage.value, isNotEmpty);

    ctrl.onClose();
    gateway.dispose();
  });

  test('handles denied and permanentlyDenied permissions and openSettings', () async {
    final gateway = MockBleGateway()..permissionState = BlePermissionState.denied;
    final ctrl = BandRadarController(gateway: gateway, autoStartScan: false);
    await ctrl.initialize(autoStart: false);

    await ctrl.startScan();
    expect(ctrl.permissionState.value, BlePermissionState.denied);
    expect(ctrl.errorMessage.value, contains('permisos'));

    gateway.permissionState = BlePermissionState.permanentlyDenied;
    await ctrl.startScan();
    expect(ctrl.permissionState.value, BlePermissionState.permanentlyDenied);
    expect(ctrl.errorMessage.value, contains('Ajustes'));

    await ctrl.openAppSettingsPage();
    expect(gateway.openSettingsCalled, isTrue);

    ctrl.onClose();
    gateway.dispose();
  });

  test('handles startScan exceptions (location, bluetooth off, generic) and toggleScan', () async {
    final gateway = MockBleGateway();
    final ctrl = BandRadarController(gateway: gateway, autoStartScan: false);
    await ctrl.initialize(autoStart: false);

    gateway.startScanError = Exception('Location service disabled');
    await ctrl.startScan();
    expect(ctrl.errorMessage.value, contains('Ubicación'));

    gateway.startScanError = Exception('Bluetooth must be turned on');
    await ctrl.startScan();
    expect(ctrl.errorMessage.value, contains('Bluetooth'));

    gateway.startScanError = Exception('Unexpected failure');
    await ctrl.startScan();
    expect(ctrl.errorMessage.value, contains('Unexpected failure'));

    gateway.startScanError = null;
    await ctrl.toggleScan();
    expect(ctrl.isScanning.value, isTrue);

    await ctrl.toggleScan();
    expect(ctrl.isScanning.value, isFalse);
    expect(gateway.scanStopped, isTrue);

    ctrl.onClose();
    gateway.dispose();
  });

  test('turnOnBluetooth success & error, adapter off stops scan, clearMessages', () async {
    final gateway = MockBleGateway();
    final ctrl = BandRadarController(gateway: gateway, autoStartScan: false);
    await ctrl.initialize(autoStart: false);

    await ctrl.turnOnBluetooth();
    expect(gateway.turnOnCalled, isTrue);
    expect(ctrl.isScanning.value, isTrue);

    gateway.adapterController.add(BleAdapterStatus.off);
    await Future<void>.delayed(Duration.zero);
    expect(ctrl.isScanning.value, isFalse);

    gateway.turnOnError = Exception('Cannot enable');
    await ctrl.turnOnBluetooth();
    expect(ctrl.errorMessage.value, isNotEmpty);

    ctrl.clearMessages();
    expect(ctrl.errorMessage.value, isNull);
    expect(ctrl.statusMessage.value, isNull);

    ctrl.onClose();
    gateway.dispose();
  });

  test('loads knownDevices, filters by searchQuery, updates existing MAC, and fires haptics', () async {
    var now = DateTime(2026, 12, 4, 0, 0, 0);
    var hapticsFired = 0;
    final gateway =
        MockBleGateway()
          ..knownDevices = const [
            BleKnownDevice(
              id: 'AA:11:22:33:44:55',
              name: 'Mi Band 7',
              isBonded: true,
              isConnected: false,
            ),
          ];

    final ctrl = BandRadarController(
      gateway: gateway,
      clock: () => now,
      autoStartScan: false,
      onHapticPulse: () async {
        hapticsFired++;
      },
    );
    await ctrl.initialize(autoStart: false);
    await ctrl.startScan();

    expect(ctrl.devices['AA:11:22:33:44:55']?.isBonded, isTrue);

    // Packet updates known device with RSSI -> triggers haptic pulse on tick
    gateway.packetsController.add([
      BleScanPacket(
        id: 'AA:11:22:33:44:55',
        name: 'Mi Band 7',
        rssi: -50,
        timestamp: now,
      ),
      BleScanPacket(
        id: 'BB:11:22:33:44:66',
        name: 'Speaker',
        rssi: -60,
        timestamp: now,
      ),
    ]);
    await Future<void>.delayed(Duration.zero);

    ctrl.selectDevice('AA:11:22:33:44:55');
    now = now.add(const Duration(milliseconds: 300));
    await Future<void>.delayed(const Duration(milliseconds: 260));
    expect(hapticsFired, greaterThan(0));

    // Search filtering by name & MAC
    ctrl.setSearchQuery('speaker');
    expect(ctrl.filteredDevices.length, 1);
    expect(ctrl.filteredDevices.first.id, 'BB:11:22:33:44:66');

    ctrl.setSearchQuery('AA:11');
    expect(ctrl.filteredDevices.length, 1);
    ctrl.setSearchQuery('');

    // Invalid manual MAC sets error
    expect(ctrl.addManualMac('bad-mac'), isFalse);
    expect(ctrl.errorMessage.value, isNotEmpty);

    // Updating existing MAC keeps entry
    expect(ctrl.addManualMac('AA:11:22:33:44:55', customName: 'Mi Band 7 Pro'), isTrue);
    expect(ctrl.devices['AA:11:22:33:44:55']?.displayName, 'Mi Band 7 Pro');

    ctrl.onClose();
    gateway.dispose();
  });

  test('covers GATT tracking lifecycle, failures, and all vibration outcomes', () async {
    final now = DateTime(2026, 12, 4, 0, 5, 0);
    final gateway = MockBleGateway();
    final ctrl = BandRadarController(
      gateway: gateway,
      clock: () => now,
      autoStartScan: false,
      onHapticPulse: () async {},
    );
    await ctrl.initialize(autoStart: false);

    ctrl.addManualMac('11:22:33:44:55:66', customName: 'Mi Band 8');

    // Connect error
    gateway.connectError = Exception('Timeout');
    await ctrl.toggleDirectGattTracking();
    expect(ctrl.directGattTracking.value, isFalse);
    expect(ctrl.errorMessage.value, isNotEmpty);

    // Connect success + readRssi
    gateway.connectError = null;
    await ctrl.toggleDirectGattTracking();
    expect(ctrl.directGattTracking.value, isTrue);
    expect(ctrl.devices['11:22:33:44:55:66']?.rawRssi, -58);

    // Dropping connection via readRssi error stops GATT cleanly
    gateway.readRssiError = Exception('Disconnected');
    await Future<void>.delayed(const Duration(milliseconds: 700));
    expect(ctrl.directGattTracking.value, isFalse);

    // Reconnect and verify unlocking stops GATT
    gateway.readRssiError = null;
    await ctrl.toggleDirectGattTracking();
    expect(ctrl.directGattTracking.value, isTrue);
    ctrl.selectDevice(null);
    await Future<void>.delayed(Duration.zero);
    expect(ctrl.directGattTracking.value, isFalse);

    // Vibration outcomes
    ctrl.selectDevice('11:22:33:44:55:66');
    gateway.vibrationOutcome = BleVibrationOutcome.alertNotificationSent;
    await ctrl.triggerBandVibration();
    expect(ctrl.statusMessage.value, contains('Notificación'));

    gateway.vibrationOutcome = BleVibrationOutcome.unsupportedByBand;
    await ctrl.triggerBandVibration();
    expect(ctrl.statusMessage.value, contains('app oficial'));

    gateway.vibrationError = Exception('GATT write failed');
    await ctrl.triggerBandVibration();
    expect(ctrl.errorMessage.value, isNotEmpty);

    ctrl.onClose();
    gateway.dispose();
  });
}
