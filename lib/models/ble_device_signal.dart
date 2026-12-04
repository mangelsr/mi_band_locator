import 'dart:math' as math;
import 'dart:ui' show Color;

/// Proximity buckets derived from smoothed RSSI (dBm) and signal freshness.
enum ProximityZone {
  immediate,
  near,
  medium,
  far,
  veryFar,
  lost,
}

extension ProximityZoneInfo on ProximityZone {
  String get label {
    switch (this) {
      case ProximityZone.immediate:
        return '¡AQUÍ ESTÁ!';
      case ProximityZone.near:
        return 'MUY CERCA';
      case ProximityZone.medium:
        return 'CERCA';
      case ProximityZone.far:
        return 'LEJOS';
      case ProximityZone.veryFar:
        return 'MUY LEJOS';
      case ProximityZone.lost:
        return 'SIN SEÑAL';
    }
  }

  String get hint {
    switch (this) {
      case ProximityZone.immediate:
        return 'Revisa a menos de 1 metro a tu alrededor';
      case ProximityZone.near:
        return 'Estás en la zona correcta, muévete despacio';
      case ProximityZone.medium:
        return 'En la misma habitación o muy próximo';
      case ProximityZone.far:
        return 'Señal débil, acércate buscando que suba dBm';
      case ProximityZone.veryFar:
        return 'Al límite del alcance Bluetooth';
      case ProximityZone.lost:
        return 'Sin paquetes recientes; camina por la zona';
    }
  }

  Color get color {
    switch (this) {
      case ProximityZone.immediate:
        return const Color(0xFF00FFB2);
      case ProximityZone.near:
        return const Color(0xFF2EE59D);
      case ProximityZone.medium:
        return const Color(0xFFFFB800);
      case ProximityZone.far:
        return const Color(0xFFFF6B35);
      case ProximityZone.veryFar:
        return const Color(0xFFFF3B5C);
      case ProximityZone.lost:
        return const Color(0xFF64748B);
    }
  }

  /// Suggested interval in milliseconds for Geiger-like haptic pulses.
  int? get hapticIntervalMs {
    switch (this) {
      case ProximityZone.immediate:
        return 240;
      case ProximityZone.near:
        return 460;
      case ProximityZone.medium:
        return 820;
      case ProximityZone.far:
        return 1350;
      case ProximityZone.veryFar:
      case ProximityZone.lost:
        return null;
    }
  }
}

/// Direction of RSSI change over the latest samples.
enum SignalTrend {
  approaching,
  receding,
  stable,
}

extension SignalTrendInfo on SignalTrend {
  String get label {
    switch (this) {
      case SignalTrend.approaching:
        return 'Acercándote';
      case SignalTrend.receding:
        return 'Alejándote';
      case SignalTrend.stable:
        return 'Estable';
    }
  }
}

/// Result of inspecting BLE metadata for Xiaomi / Huami / Mi Band signatures.
class BandMatchResult {
  final bool isLikelyMiBand;
  final String? reason;

  const BandMatchResult({required this.isLikelyMiBand, this.reason});
}

/// Detects Xiaomi Mi Band / Smart Band / Amazfit / Huami BLE devices by name,
/// Bluetooth SIG manufacturer ID, and known GATT service UUIDs.
class XiaomiBandDetector {
  static const int huamiManufacturerId = 0x0157;
  static const int xiaomiManufacturerId = 0x038F;

  static const List<String> _nameKeywords = [
    'mi smart band',
    'xiaomi smart band',
    'mi band',
    'smart band',
    'xiaomi band',
    'redmi band',
    'redmi watch',
    'amazfit',
    'huami',
    'xiaomi',
    'mi watch',
  ];

  static const Set<String> _bandServiceTokens = {
    'fee0',
    'fee1',
    'fe95',
  };

  static BandMatchResult analyze({
    required String name,
    required Iterable<int> manufacturerIds,
    required Iterable<String> serviceUuids,
    bool isBonded = false,
  }) {
    final normalizedName = name.trim().toLowerCase();

    for (final keyword in _nameKeywords) {
      if (normalizedName.contains(keyword)) {
        return const BandMatchResult(
          isLikelyMiBand: true,
          reason: 'Nombre Xiaomi / Mi Band',
        );
      }
    }

    for (final id in manufacturerIds) {
      if (id == huamiManufacturerId) {
        return const BandMatchResult(
          isLikelyMiBand: true,
          reason: 'Fabricante Huami / Zepp (0x0157)',
        );
      }
      if (id == xiaomiManufacturerId) {
        return const BandMatchResult(
          isLikelyMiBand: true,
          reason: 'Fabricante Xiaomi (0x038F)',
        );
      }
    }

    for (final uuid in serviceUuids) {
      final lower = uuid.toLowerCase();
      for (final token in _bandServiceTokens) {
        if (lower == token ||
            lower.startsWith('0000$token-') ||
            lower.contains(token)) {
          return BandMatchResult(
            isLikelyMiBand: true,
            reason: 'Servicio BLE ${token.toUpperCase()}',
          );
        }
      }
    }

    if (isBonded && normalizedName.contains('band')) {
      return const BandMatchResult(
        isLikelyMiBand: true,
        reason: 'Pulsera vinculada en Android',
      );
    }

    return const BandMatchResult(isLikelyMiBand: false);
  }
}

/// Signal state and history for a discovered or tracked BLE device.
class BleDeviceSignal {
  static const int maxHistoryLength = 40;
  static const double emaAlpha = 0.35;
  static const int defaultTxPowerDbm = -59;
  static const double indoorPathLossExponent = 2.2;
  static const Duration staleThreshold = Duration(seconds: 7);

  final String id;
  final String name;
  final int rawRssi;
  final double smoothedRssi;
  final int bestRssi;
  final int? txPowerLevel;
  final List<int> rssiHistory;
  final DateTime lastSeen;
  final bool isLikelyMiBand;
  final String? matchReason;
  final bool isBonded;
  final bool isConnected;
  final List<int> manufacturerIds;
  final List<String> serviceUuids;
  final bool isManualTarget;

  const BleDeviceSignal({
    required this.id,
    required this.name,
    required this.rawRssi,
    required this.smoothedRssi,
    required this.bestRssi,
    required this.txPowerLevel,
    required this.rssiHistory,
    required this.lastSeen,
    required this.isLikelyMiBand,
    required this.matchReason,
    required this.isBonded,
    required this.isConnected,
    required this.manufacturerIds,
    required this.serviceUuids,
    this.isManualTarget = false,
  });

  factory BleDeviceSignal.initial({
    required String id,
    required String name,
    required int rssi,
    required DateTime timestamp,
    int? txPowerLevel,
    bool isBonded = false,
    bool isConnected = false,
    List<int> manufacturerIds = const [],
    List<String> serviceUuids = const [],
    bool isManualTarget = false,
  }) {
    final cleanName = name.trim();
    final match = XiaomiBandDetector.analyze(
      name: cleanName,
      manufacturerIds: manufacturerIds,
      serviceUuids: serviceUuids,
      isBonded: isBonded,
    );

    return BleDeviceSignal(
      id: id,
      name: cleanName.isEmpty ? 'Dispositivo BLE sin nombre' : cleanName,
      rawRssi: rssi,
      smoothedRssi: rssi.toDouble(),
      bestRssi: rssi,
      txPowerLevel: txPowerLevel,
      rssiHistory: [rssi],
      lastSeen: timestamp,
      isLikelyMiBand: match.isLikelyMiBand || isManualTarget,
      matchReason:
          match.reason ?? (isManualTarget ? 'MAC agregada manualmente' : null),
      isBonded: isBonded,
      isConnected: isConnected,
      manufacturerIds: List.unmodifiable(manufacturerIds),
      serviceUuids: List.unmodifiable(serviceUuids),
      isManualTarget: isManualTarget,
    );
  }

  BleDeviceSignal withNewSample({
    required int rssi,
    required DateTime timestamp,
    String? name,
    int? txPowerLevel,
    bool? isBonded,
    bool? isConnected,
    List<int>? manufacturerIds,
    List<String>? serviceUuids,
  }) {
    final nextName = _pickBestName(this.name, name);
    final nextBonded = isBonded ?? this.isBonded;
    final nextConnected = isConnected ?? this.isConnected;
    final nextMfg =
        (manufacturerIds != null && manufacturerIds.isNotEmpty)
            ? manufacturerIds
            : this.manufacturerIds;
    final nextServices =
        (serviceUuids != null && serviceUuids.isNotEmpty)
            ? serviceUuids
            : this.serviceUuids;

    // Ignore bogus Android sentinel RSSI values like 127 when scanning starts.
    final validRssi = rssi <= 0 && rssi >= -120;
    final effectiveRaw = validRssi ? rssi : rawRssi;
    final nextSmoothed =
        validRssi
            ? (smoothedRssi <= -120
                ? effectiveRaw.toDouble()
                : emaAlpha * effectiveRaw + (1 - emaAlpha) * smoothedRssi)
            : smoothedRssi;
    final nextBest =
        validRssi
            ? (bestRssi <= -120
                ? effectiveRaw
                : math.max(bestRssi, effectiveRaw))
            : bestRssi;

    final nextHistory = List<int>.from(rssiHistory);
    if (validRssi) {
      nextHistory.add(effectiveRaw);
      if (nextHistory.length > maxHistoryLength) {
        nextHistory.removeRange(0, nextHistory.length - maxHistoryLength);
      }
    }

    final match = XiaomiBandDetector.analyze(
      name: nextName,
      manufacturerIds: nextMfg,
      serviceUuids: nextServices,
      isBonded: nextBonded,
    );

    return BleDeviceSignal(
      id: id,
      name: nextName,
      rawRssi: effectiveRaw,
      smoothedRssi: nextSmoothed,
      bestRssi: nextBest,
      txPowerLevel: txPowerLevel ?? this.txPowerLevel,
      rssiHistory: List.unmodifiable(nextHistory),
      lastSeen: timestamp,
      isLikelyMiBand: match.isLikelyMiBand || isLikelyMiBand || isManualTarget,
      matchReason: match.reason ?? matchReason,
      isBonded: nextBonded,
      isConnected: nextConnected,
      manufacturerIds: List.unmodifiable(nextMfg),
      serviceUuids: List.unmodifiable(nextServices),
      isManualTarget: isManualTarget,
    );
  }

  BleDeviceSignal copyWithConnection({
    bool? isBonded,
    bool? isConnected,
    String? name,
  }) {
    final nextName = _pickBestName(this.name, name);
    final nextBonded = isBonded ?? this.isBonded;
    final match = XiaomiBandDetector.analyze(
      name: nextName,
      manufacturerIds: manufacturerIds,
      serviceUuids: serviceUuids,
      isBonded: nextBonded,
    );
    return BleDeviceSignal(
      id: id,
      name: nextName,
      rawRssi: rawRssi,
      smoothedRssi: smoothedRssi,
      bestRssi: bestRssi,
      txPowerLevel: txPowerLevel,
      rssiHistory: rssiHistory,
      lastSeen: lastSeen,
      isLikelyMiBand: match.isLikelyMiBand || isLikelyMiBand || isManualTarget,
      matchReason: match.reason ?? matchReason,
      isBonded: nextBonded,
      isConnected: isConnected ?? this.isConnected,
      manufacturerIds: manufacturerIds,
      serviceUuids: serviceUuids,
      isManualTarget: isManualTarget,
    );
  }

  static String _pickBestName(String current, String? incoming) {
    final candidate = incoming?.trim() ?? '';
    if (candidate.isEmpty) return current;
    if (current == 'Dispositivo BLE sin nombre') return candidate;
    if (candidate.length > current.length) return candidate;
    return current;
  }

  bool get hasSignal => rawRssi > -120 && rssiHistory.isNotEmpty;

  bool isStaleAt(DateTime now) {
    if (!hasSignal) return true;
    return now.difference(lastSeen) > staleThreshold;
  }

  int secondsSinceSeen(DateTime now) {
    return math.max(0, now.difference(lastSeen).inSeconds);
  }

  ProximityZone proximityZoneAt(DateTime now) {
    if (!hasSignal || isStaleAt(now)) {
      return ProximityZone.lost;
    }
    if (smoothedRssi >= -55) return ProximityZone.immediate;
    if (smoothedRssi >= -67) return ProximityZone.near;
    if (smoothedRssi >= -78) return ProximityZone.medium;
    if (smoothedRssi >= -89) return ProximityZone.far;
    return ProximityZone.veryFar;
  }

  /// Approximate indoor distance using the log-distance path loss model.
  double? get estimatedDistanceMeters {
    if (!hasSignal) return null;
    final tx = (txPowerLevel != null && txPowerLevel! > -90 && txPowerLevel! < 20)
        ? txPowerLevel!
        : defaultTxPowerDbm;
    final exponent = (tx - smoothedRssi) / (10.0 * indoorPathLossExponent);
    final meters = math.pow(10.0, exponent).toDouble();
    return meters.clamp(0.15, 50.0);
  }

  String get formattedDistance {
    final d = estimatedDistanceMeters;
    if (d == null) return '--';
    if (d < 1.0) return '< 1 m';
    if (d < 10.0) return '~${d.toStringAsFixed(1)} m';
    return '~${d.round()} m';
  }

  /// Normalized radial position on radar: 0.10 (center) to 0.94 (outer edge).
  double normalizedRadarRadiusAt(DateTime now) {
    if (!hasSignal) return 0.92;
    // Map -38 dBm -> 0.10, -100 dBm -> 0.92
    final t = ((-38.0 - smoothedRssi) / 62.0).clamp(0.0, 1.0);
    final base = 0.10 + t * 0.82;
    if (isStaleAt(now)) {
      return math.max(base, 0.80);
    }
    return base;
  }

  /// Signal quality from 0 to 100%.
  int get signalPercent {
    if (!hasSignal) return 0;
    return (((smoothedRssi + 100.0) / 60.0) * 100.0).clamp(0, 100).round();
  }

  /// Number of signal bars from 0 to 4.
  int signalBarsAt(DateTime now) {
    if (!hasSignal || isStaleAt(now)) return 0;
    if (smoothedRssi >= -58) return 4;
    if (smoothedRssi >= -70) return 3;
    if (smoothedRssi >= -82) return 2;
    return 1;
  }

  /// Compares the latest 4 RSSI samples with the preceding 4 samples.
  SignalTrend get trend {
    if (rssiHistory.length < 6) return SignalTrend.stable;
    final recentStart = rssiHistory.length - 3;
    final prevStart = math.max(0, recentStart - 3);
    final recentSlice = rssiHistory.sublist(recentStart);
    final prevSlice = rssiHistory.sublist(prevStart, recentStart);
    if (prevSlice.isEmpty) return SignalTrend.stable;

    final recentAvg =
        recentSlice.reduce((a, b) => a + b) / recentSlice.length;
    final prevAvg = prevSlice.reduce((a, b) => a + b) / prevSlice.length;
    final delta = recentAvg - prevAvg;
    if (delta >= 2.0) return SignalTrend.approaching;
    if (delta <= -2.0) return SignalTrend.receding;
    return SignalTrend.stable;
  }

  /// Deterministic angle in radians from MAC/remoteId so blips stay steady.
  double get radarAngleRadians {
    var hash = 2166136261;
    for (final unit in id.codeUnits) {
      hash ^= unit;
      hash = (hash * 16777619) & 0x7fffffff;
    }
    return (hash % 3600) * (2 * math.pi / 3600.0);
  }
}
