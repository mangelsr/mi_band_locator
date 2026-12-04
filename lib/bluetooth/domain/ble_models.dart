/// Snapshot of an incoming BLE advertisement packet.
class BleScanPacket {
  final String id;
  final String name;
  final int rssi;
  final int? txPowerLevel;
  final List<int> manufacturerIds;
  final List<String> serviceUuids;
  final DateTime timestamp;

  const BleScanPacket({
    required this.id,
    required this.name,
    required this.rssi,
    required this.timestamp,
    this.txPowerLevel,
    this.manufacturerIds = const [],
    this.serviceUuids = const [],
  });
}

/// Snapshot of a bonded or system-connected Bluetooth device.
class BleKnownDevice {
  final String id;
  final String name;
  final bool isBonded;
  final bool isConnected;

  const BleKnownDevice({
    required this.id,
    required this.name,
    required this.isBonded,
    required this.isConnected,
  });
}

enum BlePermissionState {
  unknown,
  granted,
  denied,
  permanentlyDenied,
}

enum BleAdapterStatus {
  unknown,
  unsupported,
  on,
  off,
  unauthorized,
}

enum BleVibrationOutcome {
  immediateAlertSent,
  alertNotificationSent,
  unsupportedByBand,
}
