import 'dart:math' as math;

import 'package:get/get.dart';

import '../../localization/translation_keys.dart';
import 'proximity_zone.dart';
import 'signal_trend.dart';
import 'xiaomi_band_detector.dart';

/// Signal state and RSSI history for a discovered or tracked BLE device.
class BandSignal {
  static const int maxHistoryLength = 40;
  static const double emaAlpha = 0.35;
  static const int defaultTxPowerDbm = -59;
  static const double indoorPathLossExponent = 2.2;
  static const Duration staleThreshold = Duration(seconds: 7);

  final String id;
  final String rawName;
  final int rawRssi;
  final double smoothedRssi;
  final int bestRssi;
  final int? txPowerLevel;
  final List<int> rssiHistory;
  final DateTime lastSeen;
  final bool isLikelyMiBand;
  final BandMatchResult? matchResult;
  final bool isBonded;
  final bool isConnected;
  final List<int> manufacturerIds;
  final List<String> serviceUuids;
  final bool isManualTarget;

  const BandSignal({
    required this.id,
    required this.rawName,
    required this.rawRssi,
    required this.smoothedRssi,
    required this.bestRssi,
    required this.txPowerLevel,
    required this.rssiHistory,
    required this.lastSeen,
    required this.isLikelyMiBand,
    required this.matchResult,
    required this.isBonded,
    required this.isConnected,
    required this.manufacturerIds,
    required this.serviceUuids,
    this.isManualTarget = false,
  });

  factory BandSignal.initial({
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

    final effectiveMatch =
        match.isLikelyMiBand
            ? match
            : (isManualTarget
                ? const BandMatchResult(
                  isLikelyMiBand: true,
                  type: BandMatchType.manualMac,
                )
                : null);

    return BandSignal(
      id: id,
      rawName: cleanName,
      rawRssi: rssi,
      smoothedRssi: rssi.toDouble(),
      bestRssi: rssi,
      txPowerLevel: txPowerLevel,
      rssiHistory: rssi <= 0 && rssi >= -120 ? [rssi] : const [],
      lastSeen: timestamp,
      isLikelyMiBand: match.isLikelyMiBand || isManualTarget,
      matchResult: effectiveMatch,
      isBonded: isBonded,
      isConnected: isConnected,
      manufacturerIds: List.unmodifiable(manufacturerIds),
      serviceUuids: List.unmodifiable(serviceUuids),
      isManualTarget: isManualTarget,
    );
  }

  String get displayName =>
      rawName.isEmpty ? TranslationKeys.unnamedBleDevice.tr : rawName;

  String? get matchReason => matchResult?.localizedReason;

  BandSignal withNewSample({
    required int rssi,
    required DateTime timestamp,
    String? name,
    int? txPowerLevel,
    bool? isBonded,
    bool? isConnected,
    List<int>? manufacturerIds,
    List<String>? serviceUuids,
  }) {
    final nextName = _pickBestName(rawName, name);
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

    return BandSignal(
      id: id,
      rawName: nextName,
      rawRssi: effectiveRaw,
      smoothedRssi: nextSmoothed,
      bestRssi: nextBest,
      txPowerLevel: txPowerLevel ?? this.txPowerLevel,
      rssiHistory: List.unmodifiable(nextHistory),
      lastSeen: timestamp,
      isLikelyMiBand: match.isLikelyMiBand || isLikelyMiBand || isManualTarget,
      matchResult: match.isLikelyMiBand ? match : matchResult,
      isBonded: nextBonded,
      isConnected: nextConnected,
      manufacturerIds: List.unmodifiable(nextMfg),
      serviceUuids: List.unmodifiable(nextServices),
      isManualTarget: isManualTarget,
    );
  }

  BandSignal copyWithConnection({
    bool? isBonded,
    bool? isConnected,
    String? name,
  }) {
    final nextName = _pickBestName(rawName, name);
    final nextBonded = isBonded ?? this.isBonded;
    final match = XiaomiBandDetector.analyze(
      name: nextName,
      manufacturerIds: manufacturerIds,
      serviceUuids: serviceUuids,
      isBonded: nextBonded,
    );
    return BandSignal(
      id: id,
      rawName: nextName,
      rawRssi: rawRssi,
      smoothedRssi: smoothedRssi,
      bestRssi: bestRssi,
      txPowerLevel: txPowerLevel,
      rssiHistory: rssiHistory,
      lastSeen: lastSeen,
      isLikelyMiBand: match.isLikelyMiBand || isLikelyMiBand || isManualTarget,
      matchResult: match.isLikelyMiBand ? match : matchResult,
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
    if (current.isEmpty) return candidate;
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
    final tx =
        (txPowerLevel != null && txPowerLevel! > -90 && txPowerLevel! < 20)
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

  /// Normalized radial position on radar: 0.10 (center) to 0.92 (outer edge).
  double normalizedRadarRadiusAt(DateTime now) {
    if (!hasSignal) return 0.92;
    final t = ((-38.0 - smoothedRssi) / 62.0).clamp(0.0, 1.0);
    final base = 0.10 + t * 0.82;
    if (isStaleAt(now)) {
      return math.max(base, 0.80);
    }
    return base;
  }

  int get signalPercent {
    if (!hasSignal) return 0;
    return (((smoothedRssi + 100.0) / 60.0) * 100.0).clamp(0, 100).round();
  }

  int signalBarsAt(DateTime now) {
    if (!hasSignal || isStaleAt(now)) return 0;
    if (smoothedRssi >= -58) return 4;
    if (smoothedRssi >= -70) return 3;
    if (smoothedRssi >= -82) return 2;
    return 1;
  }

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

  double get radarAngleRadians {
    var hash = 2166136261;
    for (final unit in id.codeUnits) {
      hash ^= unit;
      hash = (hash * 16777619) & 0x7fffffff;
    }
    return (hash % 3600) * (2 * math.pi / 3600.0);
  }
}
