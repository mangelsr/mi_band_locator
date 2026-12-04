import 'dart:ui' show Color;

import 'package:get/get.dart';

import '../../localization/translation_keys.dart';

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
        return TranslationKeys.zoneImmediateLabel.tr;
      case ProximityZone.near:
        return TranslationKeys.zoneNearLabel.tr;
      case ProximityZone.medium:
        return TranslationKeys.zoneMediumLabel.tr;
      case ProximityZone.far:
        return TranslationKeys.zoneFarLabel.tr;
      case ProximityZone.veryFar:
        return TranslationKeys.zoneVeryFarLabel.tr;
      case ProximityZone.lost:
        return TranslationKeys.zoneLostLabel.tr;
    }
  }

  String get hint {
    switch (this) {
      case ProximityZone.immediate:
        return TranslationKeys.zoneImmediateHint.tr;
      case ProximityZone.near:
        return TranslationKeys.zoneNearHint.tr;
      case ProximityZone.medium:
        return TranslationKeys.zoneMediumHint.tr;
      case ProximityZone.far:
        return TranslationKeys.zoneFarHint.tr;
      case ProximityZone.veryFar:
        return TranslationKeys.zoneVeryFarHint.tr;
      case ProximityZone.lost:
        return TranslationKeys.zoneLostHint.tr;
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
