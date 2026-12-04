import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../domain/ble_gateway.dart';
import '../domain/ble_models.dart';

/// Production BLE implementation backed by [FlutterBluePlus].
class FlutterBluePlusGateway implements BleGateway {
  final bool Function()? isAndroidOverride;
  final bool Function()? isLinuxOverride;

  FlutterBluePlusGateway({
    @visibleForTesting this.isAndroidOverride,
    @visibleForTesting this.isLinuxOverride,
  }) {
    FlutterBluePlus.setLogLevel(LogLevel.warning, color: false);
  }

  bool get _isAndroid => isAndroidOverride?.call() ?? Platform.isAndroid;
  bool get _isLinux => isLinuxOverride?.call() ?? Platform.isLinux;

  @override
  Stream<BleAdapterStatus> get adapterStatusStream =>
      FlutterBluePlus.adapterState.map(_mapAdapterState);

  @override
  Stream<bool> get isScanningStream => FlutterBluePlus.isScanning;

  @override
  Stream<List<BleScanPacket>> get scanPacketsStream =>
      FlutterBluePlus.scanResults.map(
        (results) => results.map(_mapScanResult).toList(growable: false),
      );

  static BleAdapterStatus _mapAdapterState(BluetoothAdapterState state) {
    switch (state) {
      case BluetoothAdapterState.on:
        return BleAdapterStatus.on;
      case BluetoothAdapterState.off:
      case BluetoothAdapterState.turningOff:
      case BluetoothAdapterState.turningOn:
        return BleAdapterStatus.off;
      case BluetoothAdapterState.unauthorized:
        return BleAdapterStatus.unauthorized;
      case BluetoothAdapterState.unavailable:
        return BleAdapterStatus.unsupported;
      case BluetoothAdapterState.unknown:
        return BleAdapterStatus.unknown;
    }
  }

  static BleScanPacket _mapScanResult(ScanResult r) {
    final advName = r.advertisementData.advName.trim();
    final platformName = r.device.platformName.trim();
    final bestName = advName.isNotEmpty ? advName : platformName;

    return BleScanPacket(
      id: r.device.remoteId.str.toUpperCase(),
      name: bestName,
      rssi: r.rssi,
      txPowerLevel: r.advertisementData.txPowerLevel,
      manufacturerIds: r.advertisementData.manufacturerData.keys.toList(),
      serviceUuids:
          r.advertisementData.serviceUuids.map((g) => g.str).toList(),
      timestamp: r.timeStamp,
    );
  }

  @override
  Future<bool> isSupported() => FlutterBluePlus.isSupported;

  @override
  Future<BlePermissionState> ensurePermissions() async {
    if (kIsWeb || !_isAndroid) {
      return BlePermissionState.granted;
    }

    final statuses =
        await [
          Permission.bluetoothScan,
          Permission.bluetoothConnect,
        ].request();

    final scanStatus = statuses[Permission.bluetoothScan];
    final connectStatus = statuses[Permission.bluetoothConnect];

    if (scanStatus == PermissionStatus.permanentlyDenied ||
        connectStatus == PermissionStatus.permanentlyDenied) {
      return BlePermissionState.permanentlyDenied;
    }

    if (scanStatus != PermissionStatus.granted ||
        connectStatus != PermissionStatus.granted) {
      return BlePermissionState.denied;
    }

    final locationStatus = await Permission.locationWhenInUse.status;
    if (!locationStatus.isGranted) {
      final requestedLocation = await Permission.locationWhenInUse.request();
      if (requestedLocation.isPermanentlyDenied) {
        return BlePermissionState.permanentlyDenied;
      }
    }

    return BlePermissionState.granted;
  }

  @override
  Future<void> openSettings() async {
    await openAppSettings();
  }

  @override
  Future<void> turnOnBluetooth() async {
    if (!kIsWeb && (_isAndroid || _isLinux)) {
      await FlutterBluePlus.turnOn();
    }
  }

  @override
  Future<List<BleKnownDevice>> getKnownDevices() async {
    final map = <String, BleKnownDevice>{};

    try {
      final bonded = await FlutterBluePlus.bondedDevices;
      for (final d in bonded) {
        final id = d.remoteId.str.toUpperCase();
        map[id] = BleKnownDevice(
          id: id,
          name: d.platformName.trim(),
          isBonded: true,
          isConnected: d.isConnected,
        );
      }
    } catch (_) {
      // Ignore if BLUETOOTH_CONNECT is not yet granted.
    }

    try {
      final system = await FlutterBluePlus.systemDevices([]);
      for (final d in system) {
        final id = d.remoteId.str.toUpperCase();
        final prev = map[id];
        map[id] = BleKnownDevice(
          id: id,
          name:
              d.platformName.trim().isNotEmpty
                  ? d.platformName.trim()
                  : (prev?.name ?? ''),
          isBonded: prev?.isBonded ?? false,
          isConnected: true,
        );
      }
    } catch (_) {
      // Ignore on unsupported states.
    }

    return map.values.toList(growable: false);
  }

  @override
  Future<void> startScan() async {
    await FlutterBluePlus.startScan(
      continuousUpdates: true,
      continuousDivisor: 1,
      androidScanMode: AndroidScanMode.lowLatency,
      androidUsesFineLocation: false,
    );
  }

  @override
  Future<void> stopScan() async {
    await FlutterBluePlus.stopScan();
  }

  @override
  Future<void> connect(String deviceId) async {
    final device = BluetoothDevice.fromId(deviceId);
    if (!device.isConnected) {
      await device.connect(
        license: License.nonprofit,
        timeout: const Duration(seconds: 12),
        mtu: null,
      );
    }
  }

  @override
  Future<void> disconnect(String deviceId) async {
    final device = BluetoothDevice.fromId(deviceId);
    if (device.isConnected) {
      await device.disconnect();
    }
  }

  @override
  Future<int?> readRssi(String deviceId) async {
    final device = BluetoothDevice.fromId(deviceId);
    if (!device.isConnected) return null;
    return device.readRssi(timeout: 4);
  }

  @override
  Future<BleVibrationOutcome> triggerVibrationAlert(String deviceId) async {
    final device = BluetoothDevice.fromId(deviceId);
    if (!device.isConnected) {
      await device.connect(
        license: License.nonprofit,
        timeout: const Duration(seconds: 10),
        mtu: null,
      );
    }

    final services = await device.discoverServices();

    // 1. Standard Immediate Alert Service (0x1802) -> Alert Level (0x2A06)
    for (final service in services) {
      final sUuid = service.serviceUuid.str.toLowerCase();
      if (sUuid == '1802' || sUuid.startsWith('00001802-')) {
        for (final chr in service.characteristics) {
          final cUuid = chr.characteristicUuid.str.toLowerCase();
          if (cUuid == '2a06' || cUuid.startsWith('00002a06-')) {
            await chr.write(
              const [0x02],
              withoutResponse: chr.properties.writeWithoutResponse,
            );
            return BleVibrationOutcome.immediateAlertSent;
          }
        }
      }
    }

    // 2. Alert Notification Service (0x1811) -> New Alert (0x2A46)
    for (final service in services) {
      final sUuid = service.serviceUuid.str.toLowerCase();
      if (sUuid == '1811' || sUuid.startsWith('00001811-')) {
        for (final chr in service.characteristics) {
          final cUuid = chr.characteristicUuid.str.toLowerCase();
          if (cUuid == '2a46' || cUuid.startsWith('00002a46-')) {
            await chr.write(
              const [0x05, 0x01, 0x42, 0x61, 0x6E, 0x64],
              withoutResponse: chr.properties.writeWithoutResponse,
            );
            return BleVibrationOutcome.alertNotificationSent;
          }
        }
      }
    }

    return BleVibrationOutcome.unsupportedByBand;
  }
}
