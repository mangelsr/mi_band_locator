import 'package:get/get.dart';

import '../../localization/translation_keys.dart';

enum BandMatchType {
  name,
  huamiManufacturer,
  xiaomiManufacturer,
  bleService,
  bondedDevice,
  manualMac,
}

/// Result of inspecting BLE metadata for Xiaomi / Huami / Mi Band signatures.
class BandMatchResult {
  final bool isLikelyMiBand;
  final BandMatchType? type;
  final String? serviceToken;

  const BandMatchResult({
    required this.isLikelyMiBand,
    this.type,
    this.serviceToken,
  });

  String? get localizedReason {
    switch (type) {
      case BandMatchType.name:
        return TranslationKeys.matchName.tr;
      case BandMatchType.huamiManufacturer:
        return TranslationKeys.matchHuami.tr;
      case BandMatchType.xiaomiManufacturer:
        return TranslationKeys.matchXiaomi.tr;
      case BandMatchType.bleService:
        return TranslationKeys.matchService.trParams({
          'token': (serviceToken ?? '').toUpperCase(),
        });
      case BandMatchType.bondedDevice:
        return TranslationKeys.matchBonded.tr;
      case BandMatchType.manualMac:
        return TranslationKeys.matchManualMac.tr;
      case null:
        return null;
    }
  }
}

/// Detects Xiaomi Mi Band / Smart Band / Amazfit / Huami BLE devices by name,
/// Bluetooth SIG manufacturer ID, and known GATT service UUIDs.
abstract final class XiaomiBandDetector {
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
          type: BandMatchType.name,
        );
      }
    }

    for (final id in manufacturerIds) {
      if (id == huamiManufacturerId) {
        return const BandMatchResult(
          isLikelyMiBand: true,
          type: BandMatchType.huamiManufacturer,
        );
      }
      if (id == xiaomiManufacturerId) {
        return const BandMatchResult(
          isLikelyMiBand: true,
          type: BandMatchType.xiaomiManufacturer,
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
            type: BandMatchType.bleService,
            serviceToken: token,
          );
        }
      }
    }

    if (isBonded && normalizedName.contains('band')) {
      return const BandMatchResult(
        isLikelyMiBand: true,
        type: BandMatchType.bondedDevice,
      );
    }

    return const BandMatchResult(isLikelyMiBand: false);
  }
}
