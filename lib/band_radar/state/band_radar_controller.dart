import 'dart:async';

// GetX 4.7.3 binds MaterialApp/Theme via flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../bluetooth/domain/ble_gateway.dart';
import '../../bluetooth/domain/ble_models.dart';
import '../../bluetooth/infrastructure/flutter_blue_plus_gateway.dart';
import '../../localization/translation_keys.dart';
import '../../manual_target/domain/mac_address_validator.dart';
import '../domain/band_signal.dart';
import '../domain/proximity_zone.dart';

/// GetX state controller coordinating BLE scanning, RSSI radar tracking,
/// direct GATT polling, haptic sonar pulses, and localization switching.
class BandRadarController extends GetxController {
  final BleGateway _gateway;
  final DateTime Function() _clock;
  final Future<void> Function()? onHapticPulse;
  final bool autoStartScan;

  BandRadarController({
    BleGateway? gateway,
    DateTime Function()? clock,
    this.onHapticPulse,
    this.autoStartScan = true,
  }) : _gateway = gateway ?? FlutterBluePlusGateway(),
       _clock = clock ?? DateTime.now;

  final devices = <String, BandSignal>{}.obs;
  final adapterStatus = BleAdapterStatus.unknown.obs;
  final permissionState = BlePermissionState.unknown.obs;
  final isScanning = false.obs;
  final onlyXiaomi = false.obs;
  final hapticsEnabled = true.obs;
  final directGattTracking = false.obs;
  final isBusyAction = false.obs;
  final searchQuery = ''.obs;
  final selectedDeviceId = RxnString();
  final statusMessage = RxnString();
  final errorMessage = RxnString();
  final currentLocale = (Get.locale ?? const Locale('es', 'ES')).obs;
  late final Rx<DateTime> currentTime = _clock().obs;

  StreamSubscription<BleAdapterStatus>? _adapterSub;
  StreamSubscription<bool>? _scanningSub;
  StreamSubscription<List<BleScanPacket>>? _packetsSub;
  Timer? _uiTickTimer;
  Timer? _gattPollTimer;
  DateTime _lastHapticAt = DateTime.fromMillisecondsSinceEpoch(0);
  bool _initialized = false;

  BandSignal? get selectedDevice {
    final id = selectedDeviceId.value;
    return id == null ? null : devices[id];
  }

  int get totalDiscoveredCount => devices.length;

  int get xiaomiDetectedCount =>
      devices.values.where((d) => d.isLikelyMiBand).length;

  /// All devices sorted by target lock, Xiaomi signature, freshness, and RSSI.
  List<BandSignal> get filteredDevices {
    final now = currentTime.value;
    final query = searchQuery.value.trim().toLowerCase();
    final filterXiaomi = onlyXiaomi.value;
    final lockedId = selectedDeviceId.value;

    final list =
        devices.values.where((d) {
          if (filterXiaomi && !d.isLikelyMiBand) return false;
          if (query.isNotEmpty) {
            final matchesName = d.displayName.toLowerCase().contains(query);
            final matchesId = d.id.toLowerCase().contains(query);
            if (!matchesName && !matchesId) return false;
          }
          return true;
        }).toList();

    list.sort((a, b) {
      if (a.id == lockedId && b.id != lockedId) return -1;
      if (b.id == lockedId && a.id != lockedId) return 1;

      if (a.isLikelyMiBand != b.isLikelyMiBand) {
        return a.isLikelyMiBand ? -1 : 1;
      }

      final aActive = a.hasSignal && !a.isStaleAt(now);
      final bActive = b.hasSignal && !b.isStaleAt(now);
      if (aActive != bActive) return aActive ? -1 : 1;

      if (a.hasSignal && b.hasSignal) {
        final cmp = b.smoothedRssi.compareTo(a.smoothedRssi);
        if (cmp != 0) return cmp;
      } else if (a.hasSignal != b.hasSignal) {
        return a.hasSignal ? -1 : 1;
      }

      if (a.isBonded != b.isBonded) return a.isBonded ? -1 : 1;
      return a.displayName.compareTo(b.displayName);
    });

    return list;
  }

  @override
  void onInit() {
    super.onInit();
    initialize(autoStart: autoStartScan);
  }

  Future<void> initialize({bool autoStart = true}) async {
    if (_initialized) return;
    _initialized = true;

    final supported = await _gateway.isSupported();
    if (!supported) {
      adapterStatus.value = BleAdapterStatus.unsupported;
      errorMessage.value = TranslationKeys.msgBleUnsupported.tr;
      return;
    }

    _adapterSub?.cancel();
    _adapterSub = _gateway.adapterStatusStream.listen((status) {
      adapterStatus.value = status;
      if (status != BleAdapterStatus.on && isScanning.value) {
        isScanning.value = false;
      }
    });

    _scanningSub?.cancel();
    _scanningSub = _gateway.isScanningStream.listen((scanning) {
      isScanning.value = scanning;
    });

    _packetsSub?.cancel();
    _packetsSub = _gateway.scanPacketsStream.listen(_handlePackets);

    _uiTickTimer?.cancel();
    _uiTickTimer = Timer.periodic(
      const Duration(milliseconds: 220),
      (_) => _onTick(),
    );

    if (autoStart) {
      await startScan();
    }
  }

  void _onTick() {
    final now = _clock();
    final target = selectedDevice;
    if (hapticsEnabled.value && target != null) {
      final zone = target.proximityZoneAt(now);
      final intervalMs = zone.hapticIntervalMs;
      if (intervalMs != null &&
          now.difference(_lastHapticAt).inMilliseconds >= intervalMs) {
        _lastHapticAt = now;
        if (onHapticPulse != null) {
          onHapticPulse!();
        } else {
          HapticFeedback.mediumImpact();
        }
      }
    }

    if (devices.isNotEmpty || isScanning.value) {
      currentTime.value = now;
    }
  }

  void _handlePackets(List<BleScanPacket> packets) {
    for (final packet in packets) {
      final existing = devices[packet.id];
      if (existing == null) {
        devices[packet.id] = BandSignal.initial(
          id: packet.id,
          name: packet.name,
          rssi: packet.rssi,
          timestamp: packet.timestamp,
          txPowerLevel: packet.txPowerLevel,
          manufacturerIds: packet.manufacturerIds,
          serviceUuids: packet.serviceUuids,
        );
      } else {
        devices[packet.id] = existing.withNewSample(
          rssi: packet.rssi,
          timestamp: packet.timestamp,
          name: packet.name,
          txPowerLevel: packet.txPowerLevel,
          manufacturerIds: packet.manufacturerIds,
          serviceUuids: packet.serviceUuids,
        );
      }
    }
    currentTime.value = _clock();
    devices.refresh();
  }

  Future<void> refreshKnownDevices() async {
    final known = await _gateway.getKnownDevices();
    for (final item in known) {
      final existing = devices[item.id];
      if (existing == null) {
        devices[item.id] = BandSignal.initial(
          id: item.id,
          name: item.name,
          rssi: -127,
          timestamp: _clock(),
          isBonded: item.isBonded,
          isConnected: item.isConnected,
        );
      } else {
        devices[item.id] = existing.copyWithConnection(
          isBonded: item.isBonded,
          isConnected: item.isConnected,
          name: item.name,
        );
      }
    }
    devices.refresh();
  }

  Future<void> startScan() async {
    errorMessage.value = null;
    statusMessage.value = null;

    final permission = await _gateway.ensurePermissions();
    permissionState.value = permission;
    if (permission != BlePermissionState.granted) {
      errorMessage.value =
          permission == BlePermissionState.permanentlyDenied
              ? TranslationKeys.msgPermPermanent.tr
              : TranslationKeys.msgPermRequired.tr;
      return;
    }

    await refreshKnownDevices();

    try {
      await _gateway.startScan();
      isScanning.value = true;
    } catch (e) {
      final msg = e.toString().toLowerCase();
      if (msg.contains('location')) {
        errorMessage.value = TranslationKeys.msgLocationRequired.tr;
      } else if (msg.contains('bluetooth must be turned on') ||
          adapterStatus.value == BleAdapterStatus.off) {
        errorMessage.value = TranslationKeys.msgEnableBluetooth.tr;
      } else {
        errorMessage.value = TranslationKeys.msgScanFailed.trParams({
          'error': e.toString(),
        });
      }
      isScanning.value = false;
    }
  }

  Future<void> stopScan() async {
    try {
      await _gateway.stopScan();
    } catch (_) {}
    isScanning.value = false;
  }

  Future<void> toggleScan() async {
    if (isScanning.value) {
      await stopScan();
    } else {
      await startScan();
    }
  }

  Future<void> turnOnBluetooth() async {
    errorMessage.value = null;
    try {
      await _gateway.turnOnBluetooth();
      await startScan();
    } catch (_) {
      errorMessage.value = TranslationKeys.msgBluetoothTurnOnFailed.tr;
    }
  }

  Future<void> openAppSettingsPage() => _gateway.openSettings();

  void setOnlyXiaomi(bool value) => onlyXiaomi.value = value;

  void setHapticsEnabled(bool value) => hapticsEnabled.value = value;

  void setSearchQuery(String query) => searchQuery.value = query;

  void clearMessages() {
    statusMessage.value = null;
    errorMessage.value = null;
  }

  void changeLocale(Locale locale) {
    Get.locale = locale;
    currentLocale.value = locale;
    Get.appUpdate();
    devices.refresh();
  }

  void selectDevice(String? deviceId) {
    if (selectedDeviceId.value != deviceId && directGattTracking.value) {
      stopDirectGattTracking();
    }
    selectedDeviceId.value = deviceId;
    statusMessage.value = null;
    errorMessage.value = null;
  }

  bool addManualMac(String rawMac, {String? customName}) {
    final normalized = MacAddressValidator.normalize(rawMac);
    if (normalized == null) {
      errorMessage.value = TranslationKeys.msgInvalidMac.tr;
      return false;
    }

    final existing = devices[normalized];
    final cleanLabel = customName?.trim() ?? '';
    if (existing == null) {
      devices[normalized] = BandSignal.initial(
        id: normalized,
        name:
            cleanLabel.isNotEmpty
                ? cleanLabel
                : TranslationKeys.manualBandDefaultLabel.tr,
        rssi: -127,
        timestamp: _clock(),
        isManualTarget: true,
      );
    } else {
      devices[normalized] = existing.copyWithConnection(name: cleanLabel);
    }

    devices.refresh();
    selectedDeviceId.value = normalized;
    errorMessage.value = null;
    statusMessage.value = TranslationKeys.msgRadarLockedMac.trParams({
      'mac': normalized,
    });
    return true;
  }

  Future<void> toggleDirectGattTracking() async {
    final targetId = selectedDeviceId.value;
    if (targetId == null) return;

    if (directGattTracking.value) {
      await stopDirectGattTracking();
      return;
    }

    isBusyAction.value = true;
    errorMessage.value = null;
    statusMessage.value = TranslationKeys.msgGattConnecting.trParams({
      'mac': targetId,
    });

    try {
      await _gateway.connect(targetId);
      directGattTracking.value = true;
      statusMessage.value = TranslationKeys.msgGattActive.tr;

      final existing = devices[targetId];
      if (existing != null) {
        devices[targetId] = existing.copyWithConnection(isConnected: true);
        devices.refresh();
      }

      _gattPollTimer?.cancel();
      _gattPollTimer = Timer.periodic(
        const Duration(milliseconds: 650),
        (_) => _pollGattRssi(targetId),
      );
      await _pollGattRssi(targetId);
    } catch (_) {
      directGattTracking.value = false;
      errorMessage.value = TranslationKeys.msgGattFailed.tr;
    } finally {
      isBusyAction.value = false;
    }
  }

  Future<void> _pollGattRssi(String targetId) async {
    if (!directGattTracking.value || selectedDeviceId.value != targetId) return;
    try {
      final rssi = await _gateway.readRssi(targetId);
      if (rssi != null) {
        final existing = devices[targetId];
        if (existing != null) {
          devices[targetId] = existing.withNewSample(
            rssi: rssi,
            timestamp: _clock(),
            isConnected: true,
          );
          currentTime.value = _clock();
          devices.refresh();
        }
      }
    } catch (_) {
      await stopDirectGattTracking();
    }
  }

  Future<void> stopDirectGattTracking() async {
    _gattPollTimer?.cancel();
    _gattPollTimer = null;
    final targetId = selectedDeviceId.value;
    directGattTracking.value = false;
    if (targetId != null) {
      try {
        await _gateway.disconnect(targetId);
      } catch (_) {}
      final existing = devices[targetId];
      if (existing != null) {
        devices[targetId] = existing.copyWithConnection(isConnected: false);
        devices.refresh();
      }
    }
  }

  Future<void> triggerBandVibration() async {
    final targetId = selectedDeviceId.value;
    if (targetId == null || isBusyAction.value) return;

    isBusyAction.value = true;
    errorMessage.value = null;
    statusMessage.value = TranslationKeys.msgVibratingTry.tr;

    try {
      final outcome = await _gateway.triggerVibrationAlert(targetId);
      switch (outcome) {
        case BleVibrationOutcome.immediateAlertSent:
          statusMessage.value = TranslationKeys.msgVibrationSent.tr;
        case BleVibrationOutcome.alertNotificationSent:
          statusMessage.value = TranslationKeys.msgAlertNotificationSent.tr;
        case BleVibrationOutcome.unsupportedByBand:
          statusMessage.value = TranslationKeys.msgVibrationUnsupported.tr;
      }
    } catch (_) {
      errorMessage.value = TranslationKeys.msgVibrationFailed.tr;
    } finally {
      isBusyAction.value = false;
    }
  }

  @override
  void onClose() {
    _adapterSub?.cancel();
    _scanningSub?.cancel();
    _packetsSub?.cancel();
    _uiTickTimer?.cancel();
    _gattPollTimer?.cancel();
    super.onClose();
  }
}
