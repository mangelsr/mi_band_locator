import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/ble_device_signal.dart';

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

/// Abstract BLE backend to decouple platform calls from radar logic and tests.
abstract class BleRadarBackend {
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
  Future<String> triggerVibrationAlert(String deviceId);
}

/// Production Android/BLE implementation powered by [FlutterBluePlus].
class FlutterBluePlusBackend implements BleRadarBackend {
  FlutterBluePlusBackend() {
    FlutterBluePlus.setLogLevel(LogLevel.warning, color: false);
  }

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
    if (kIsWeb || !Platform.isAndroid) {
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

    // On Android 11 and lower (API <= 30), BLUETOOTH_SCAN is a no-op and
    // ACCESS_FINE_LOCATION is required for BLE scan results.
    final locationStatus = await Permission.locationWhenInUse.status;
    if (!locationStatus.isGranted) {
      final requestedLocation = await Permission.locationWhenInUse.request();
      if (requestedLocation.isPermanentlyDenied) {
        return BlePermissionState.permanentlyDenied;
      }
      if (!requestedLocation.isGranted &&
          !requestedLocation.isLimited &&
          !requestedLocation.isRestricted) {
        // On Android 12+ with maxSdkVersion="30" on ACCESS_FINE_LOCATION,
        // locationWhenInUse may report denied even though it isn't needed;
        // only treat it as fatal if Android <= 11 rejects startScan.
        return BlePermissionState.granted;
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
    if (!kIsWeb && Platform.isAndroid) {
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
  Future<String> triggerVibrationAlert(String deviceId) async {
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
            return '¡Alerta de vibración enviada a la pulsera!';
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
            return 'Notificación de búsqueda enviada (si está vinculada).';
          }
        }
      }
    }

    return 'Este modelo requiere la app oficial para vibrar; usa el radar RSSI para ubicarla.';
  }
}

/// Central state controller for the Mi Band Bluetooth Radar.
class BleRadarController extends ChangeNotifier {
  final BleRadarBackend _backend;
  final DateTime Function() _clock;
  final Future<void> Function()? onHapticPulse;

  BleRadarController({
    BleRadarBackend? backend,
    DateTime Function()? clock,
    this.onHapticPulse,
  }) : _backend = backend ?? FlutterBluePlusBackend(),
       _clock = clock ?? DateTime.now;

  final Map<String, BleDeviceSignal> _devices = {};
  StreamSubscription<BleAdapterStatus>? _adapterSub;
  StreamSubscription<bool>? _scanningSub;
  StreamSubscription<List<BleScanPacket>>? _packetsSub;
  Timer? _uiTickTimer;
  Timer? _gattPollTimer;

  BleAdapterStatus _adapterStatus = BleAdapterStatus.unknown;
  BlePermissionState _permissionState = BlePermissionState.unknown;
  bool _isScanning = false;
  bool _onlyXiaomi = false;
  bool _hapticsEnabled = true;
  bool _directGattTracking = false;
  bool _isBusyAction = false;
  String _searchQuery = '';
  String? _selectedDeviceId;
  String? _statusMessage;
  String? _errorMessage;
  DateTime _lastHapticAt = DateTime.fromMillisecondsSinceEpoch(0);

  BleAdapterStatus get adapterStatus => _adapterStatus;
  BlePermissionState get permissionState => _permissionState;
  bool get isScanning => _isScanning;
  bool get onlyXiaomi => _onlyXiaomi;
  bool get hapticsEnabled => _hapticsEnabled;
  bool get directGattTracking => _directGattTracking;
  bool get isBusyAction => _isBusyAction;
  String get searchQuery => _searchQuery;
  String? get selectedDeviceId => _selectedDeviceId;
  String? get statusMessage => _statusMessage;
  String? get errorMessage => _errorMessage;
  DateTime get now => _clock();

  BleDeviceSignal? get selectedDevice =>
      _selectedDeviceId == null ? null : _devices[_selectedDeviceId];

  int get totalDiscoveredCount => _devices.length;

  int get xiaomiDetectedCount =>
      _devices.values.where((d) => d.isLikelyMiBand).length;

  /// All devices sorted by Mi Band match, connection, signal freshness, and RSSI.
  List<BleDeviceSignal> get filteredDevices {
    final current = _clock();
    final query = _searchQuery.trim().toLowerCase();

    final list =
        _devices.values.where((d) {
          if (_onlyXiaomi && !d.isLikelyMiBand) return false;
          if (query.isNotEmpty) {
            final matchesName = d.name.toLowerCase().contains(query);
            final matchesId = d.id.toLowerCase().contains(query);
            if (!matchesName && !matchesId) return false;
          }
          return true;
        }).toList();

    list.sort((a, b) {
      // Selected device stays pinned at top
      if (a.id == _selectedDeviceId && b.id != _selectedDeviceId) return -1;
      if (b.id == _selectedDeviceId && a.id != _selectedDeviceId) return 1;

      // Likely Mi Bands first
      if (a.isLikelyMiBand != b.isLikelyMiBand) {
        return a.isLikelyMiBand ? -1 : 1;
      }

      // Active signals before stale/never-seen bonded entries
      final aActive = a.hasSignal && !a.isStaleAt(current);
      final bActive = b.hasSignal && !b.isStaleAt(current);
      if (aActive != bActive) return aActive ? -1 : 1;

      // Stronger smoothed RSSI first
      if (a.hasSignal && b.hasSignal) {
        final cmp = b.smoothedRssi.compareTo(a.smoothedRssi);
        if (cmp != 0) return cmp;
      } else if (a.hasSignal != b.hasSignal) {
        return a.hasSignal ? -1 : 1;
      }

      // Bonded/connected devices next
      if (a.isBonded != b.isBonded) return a.isBonded ? -1 : 1;
      return a.name.compareTo(b.name);
    });

    return list;
  }

  Future<void> initialize({bool autoStartScan = true}) async {
    final supported = await _backend.isSupported();
    if (!supported) {
      _adapterStatus = BleAdapterStatus.unsupported;
      _errorMessage = 'Este dispositivo no tiene soporte Bluetooth Low Energy.';
      notifyListeners();
      return;
    }

    _adapterSub?.cancel();
    _adapterSub = _backend.adapterStatusStream.listen((status) {
      _adapterStatus = status;
      if (status != BleAdapterStatus.on && _isScanning) {
        _isScanning = false;
      }
      notifyListeners();
    });

    _scanningSub?.cancel();
    _scanningSub = _backend.isScanningStream.listen((scanning) {
      _isScanning = scanning;
      notifyListeners();
    });

    _packetsSub?.cancel();
    _packetsSub = _backend.scanPacketsStream.listen(_handlePackets);

    _uiTickTimer?.cancel();
    _uiTickTimer = Timer.periodic(
      const Duration(milliseconds: 220),
      (_) => _onTick(),
    );

    if (autoStartScan) {
      await startScan();
    }
  }

  void _onTick() {
    final target = selectedDevice;
    if (_hapticsEnabled && target != null) {
      final current = _clock();
      final zone = target.proximityZoneAt(current);
      final intervalMs = zone.hapticIntervalMs;
      if (intervalMs != null &&
          current.difference(_lastHapticAt).inMilliseconds >= intervalMs) {
        _lastHapticAt = current;
        if (onHapticPulse != null) {
          onHapticPulse!();
        } else {
          HapticFeedback.mediumImpact();
        }
      }
    }

    if (_devices.isNotEmpty || _isScanning) {
      notifyListeners();
    }
  }

  void _handlePackets(List<BleScanPacket> packets) {
    for (final packet in packets) {
      final existing = _devices[packet.id];
      if (existing == null) {
        _devices[packet.id] = BleDeviceSignal.initial(
          id: packet.id,
          name: packet.name,
          rssi: packet.rssi,
          timestamp: packet.timestamp,
          txPowerLevel: packet.txPowerLevel,
          manufacturerIds: packet.manufacturerIds,
          serviceUuids: packet.serviceUuids,
        );
      } else {
        _devices[packet.id] = existing.withNewSample(
          rssi: packet.rssi,
          timestamp: packet.timestamp,
          name: packet.name,
          txPowerLevel: packet.txPowerLevel,
          manufacturerIds: packet.manufacturerIds,
          serviceUuids: packet.serviceUuids,
        );
      }
    }
    notifyListeners();
  }

  Future<void> refreshKnownDevices() async {
    final known = await _backend.getKnownDevices();
    for (final item in known) {
      final existing = _devices[item.id];
      if (existing == null) {
        _devices[item.id] = BleDeviceSignal.initial(
          id: item.id,
          name: item.name,
          rssi: -127,
          timestamp: _clock(),
          isBonded: item.isBonded,
          isConnected: item.isConnected,
        );
      } else {
        _devices[item.id] = existing.copyWithConnection(
          isBonded: item.isBonded,
          isConnected: item.isConnected,
          name: item.name,
        );
      }
    }
    notifyListeners();
  }

  Future<void> startScan() async {
    _errorMessage = null;
    _statusMessage = null;
    notifyListeners();

    final permission = await _backend.ensurePermissions();
    _permissionState = permission;
    if (permission != BlePermissionState.granted) {
      _errorMessage =
          permission == BlePermissionState.permanentlyDenied
              ? 'Permisos Bluetooth denegados permanentemente. Ábrelos en Ajustes.'
              : 'Se necesitan permisos de Bluetooth para escanear tu Mi Band.';
      notifyListeners();
      return;
    }

    await refreshKnownDevices();

    try {
      await _backend.startScan();
      _isScanning = true;
      notifyListeners();
    } catch (e) {
      final msg = e.toString();
      if (msg.toLowerCase().contains('location')) {
        _errorMessage =
            'En Android 11 o inferior debes activar la Ubicación (GPS) para escanear Bluetooth.';
      } else if (msg.toLowerCase().contains('bluetooth must be turned on') ||
          _adapterStatus == BleAdapterStatus.off) {
        _errorMessage = 'Activa el Bluetooth para iniciar el radar.';
      } else {
        _errorMessage = 'No se pudo iniciar el escaneo BLE: $msg';
      }
      _isScanning = false;
      notifyListeners();
    }
  }

  Future<void> stopScan() async {
    try {
      await _backend.stopScan();
    } catch (_) {}
    _isScanning = false;
    notifyListeners();
  }

  Future<void> toggleScan() async {
    if (_isScanning) {
      await stopScan();
    } else {
      await startScan();
    }
  }

  Future<void> turnOnBluetooth() async {
    _errorMessage = null;
    try {
      await _backend.turnOnBluetooth();
      await startScan();
    } catch (e) {
      _errorMessage = 'No se pudo activar el Bluetooth automáticamente.';
      notifyListeners();
    }
  }

  Future<void> openAppSettingsPage() => _backend.openSettings();

  void setOnlyXiaomi(bool value) {
    if (_onlyXiaomi == value) return;
    _onlyXiaomi = value;
    notifyListeners();
  }

  void setHapticsEnabled(bool value) {
    if (_hapticsEnabled == value) return;
    _hapticsEnabled = value;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void clearMessages() {
    _statusMessage = null;
    _errorMessage = null;
    notifyListeners();
  }

  void selectDevice(String? deviceId) {
    if (_selectedDeviceId != deviceId && _directGattTracking) {
      stopDirectGattTracking();
    }
    _selectedDeviceId = deviceId;
    _statusMessage = null;
    _errorMessage = null;
    notifyListeners();
  }

  /// Normalizes and validates a Bluetooth MAC address like AA:BB:CC:DD:EE:FF.
  static String? normalizeMacAddress(String raw) {
    final cleaned = raw.trim().toUpperCase().replaceAll('-', ':');
    final macRegex = RegExp(r'^([0-9A-F]{2}:){5}[0-9A-F]{2}$');
    if (macRegex.hasMatch(cleaned)) {
      return cleaned;
    }
    final hexOnly = cleaned.replaceAll(':', '');
    if (RegExp(r'^[0-9A-F]{12}$').hasMatch(hexOnly)) {
      final parts = <String>[];
      for (var i = 0; i < 12; i += 2) {
        parts.add(hexOnly.substring(i, i + 2));
      }
      return parts.join(':');
    }
    return null;
  }

  /// Adds or focuses a known Mi Band MAC address and locks the radar onto it.
  bool addManualMac(String rawMac, {String? customName}) {
    final normalized = normalizeMacAddress(rawMac);
    if (normalized == null) {
      _errorMessage = 'Formato MAC inválido. Ejemplo: C4:7C:8D:1A:2B:3C';
      notifyListeners();
      return false;
    }

    final existing = _devices[normalized];
    if (existing == null) {
      _devices[normalized] = BleDeviceSignal.initial(
        id: normalized,
        name:
            (customName != null && customName.trim().isNotEmpty)
                ? customName.trim()
                : 'Mi Band (MAC manual)',
        rssi: -127,
        timestamp: _clock(),
        isManualTarget: true,
      );
    } else {
      _devices[normalized] = existing.copyWithConnection(name: customName);
    }

    _selectedDeviceId = normalized;
    _errorMessage = null;
    _statusMessage = 'Radar fijado en $normalized. Camina despacio para captar señal.';
    notifyListeners();
    return true;
  }

  /// Connects via GATT and polls live RSSI (for paired/connected bands that stop advertising).
  Future<void> toggleDirectGattTracking() async {
    final targetId = _selectedDeviceId;
    if (targetId == null) return;

    if (_directGattTracking) {
      await stopDirectGattTracking();
      return;
    }

    _isBusyAction = true;
    _errorMessage = null;
    _statusMessage = 'Conectando por GATT a $targetId...';
    notifyListeners();

    try {
      await _backend.connect(targetId);
      _directGattTracking = true;
      _statusMessage = 'Rastreo directo GATT activo (leyendo RSSI en vivo).';

      final existing = _devices[targetId];
      if (existing != null) {
        _devices[targetId] = existing.copyWithConnection(isConnected: true);
      }

      _gattPollTimer?.cancel();
      _gattPollTimer = Timer.periodic(
        const Duration(milliseconds: 650),
        (_) => _pollGattRssi(targetId),
      );
      await _pollGattRssi(targetId);
    } catch (e) {
      _directGattTracking = false;
      _errorMessage =
          'No se pudo conectar por GATT. Si la pulsera está lejos, usa el escaneo BLE normal.';
    } finally {
      _isBusyAction = false;
      notifyListeners();
    }
  }

  Future<void> _pollGattRssi(String targetId) async {
    if (!_directGattTracking || _selectedDeviceId != targetId) return;
    try {
      final rssi = await _backend.readRssi(targetId);
      if (rssi != null) {
        final existing = _devices[targetId];
        if (existing != null) {
          _devices[targetId] = existing.withNewSample(
            rssi: rssi,
            timestamp: _clock(),
            isConnected: true,
          );
          notifyListeners();
        }
      }
    } catch (_) {
      // Connection dropped; keep last known data and stop polling cleanly.
      await stopDirectGattTracking();
    }
  }

  Future<void> stopDirectGattTracking() async {
    _gattPollTimer?.cancel();
    _gattPollTimer = null;
    final targetId = _selectedDeviceId;
    _directGattTracking = false;
    if (targetId != null) {
      try {
        await _backend.disconnect(targetId);
      } catch (_) {}
      final existing = _devices[targetId];
      if (existing != null) {
        _devices[targetId] = existing.copyWithConnection(isConnected: false);
      }
    }
    notifyListeners();
  }

  Future<void> triggerBandVibration() async {
    final targetId = _selectedDeviceId;
    if (targetId == null || _isBusyAction) return;

    _isBusyAction = true;
    _errorMessage = null;
    _statusMessage = 'Intentando hacer vibrar la pulsera...';
    notifyListeners();

    try {
      final result = await _backend.triggerVibrationAlert(targetId);
      _statusMessage = result;
    } catch (e) {
      _errorMessage =
          'No se pudo enviar alerta de vibración (puede estar fuera de alcance o requerir Zepp/Mi Fitness).';
    } finally {
      _isBusyAction = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _adapterSub?.cancel();
    _scanningSub?.cancel();
    _packetsSub?.cancel();
    _uiTickTimer?.cancel();
    _gattPollTimer?.cancel();
    super.dispose();
  }
}
