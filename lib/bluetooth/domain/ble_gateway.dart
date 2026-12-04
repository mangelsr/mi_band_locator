import 'ble_models.dart';

/// Platform abstraction for BLE scanning, permissions, and GATT operations.
abstract class BleGateway {
  Stream<BleAdapterStatus> get adapterStatusStream;
  Stream<bool> get isScanningStream;
  Stream<List<BleScanPacket>> get scanPacketsStream;

  Future<bool> isSupported();
  Future<BlePermissionState> ensurePermissions();
  Future<void> openSettings();
  Future<void> turnOnBluetooth();

  Future<List<BleKnownDevice>> getKnownDevices();
  Future<void> startScan();
  Future<void> stopScan();

  Future<void> connect(String deviceId);
  Future<void> disconnect(String deviceId);
  Future<int?> readRssi(String deviceId);
  Future<BleVibrationOutcome> triggerVibrationAlert(String deviceId);
}
