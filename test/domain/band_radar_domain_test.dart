import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:mi_band_locator/band_radar/domain/band_signal.dart';
import 'package:mi_band_locator/band_radar/domain/proximity_zone.dart';
import 'package:mi_band_locator/band_radar/domain/signal_trend.dart';
import 'package:mi_band_locator/band_radar/domain/xiaomi_band_detector.dart';
import 'package:mi_band_locator/localization/radar_translations.dart';
import 'package:mi_band_locator/manual_target/domain/mac_address_validator.dart';

void main() {
  setUp(() {
    Get.testMode = true;
    Get.reset();
    Get.addTranslations(RadarTranslations().keys);
    Get.locale = const Locale('es', 'ES');
    Get.fallbackLocale = RadarTranslations.fallbackLocale;
  });

  tearDown(Get.reset);

  group('ProximityZoneInfo', () {
    test('exposes labels, hints, colors, and haptic intervals for all zones', () {
      for (final zone in ProximityZone.values) {
        expect(zone.label, isNotEmpty);
        expect(zone.hint, isNotEmpty);
        expect(zone.color.a, greaterThan(0));
      }

      expect(ProximityZone.immediate.hapticIntervalMs, 240);
      expect(ProximityZone.near.hapticIntervalMs, 460);
      expect(ProximityZone.medium.hapticIntervalMs, 820);
      expect(ProximityZone.far.hapticIntervalMs, 1350);
      expect(ProximityZone.veryFar.hapticIntervalMs, isNull);
      expect(ProximityZone.lost.hapticIntervalMs, isNull);
    });
  });

  group('SignalTrendInfo', () {
    test('exposes localized labels for every trend', () {
      expect(SignalTrend.approaching.label, 'Acercándote');
      expect(SignalTrend.receding.label, 'Alejándote');
      expect(SignalTrend.stable.label, 'Estable');
    });
  });

  group('XiaomiBandDetector', () {
    test('detects all Xiaomi/Huami signatures and ignores unrelated devices', () {
      final byName = XiaomiBandDetector.analyze(
        name: 'Xiaomi Smart Band 8',
        manufacturerIds: const [],
        serviceUuids: const [],
      );
      expect(byName.isLikelyMiBand, isTrue);
      expect(byName.type, BandMatchType.name);
      expect(byName.localizedReason, 'Nombre Xiaomi / Mi Band');

      final byHuami = XiaomiBandDetector.analyze(
        name: '',
        manufacturerIds: const [XiaomiBandDetector.huamiManufacturerId],
        serviceUuids: const [],
      );
      expect(byHuami.type, BandMatchType.huamiManufacturer);
      expect(byHuami.localizedReason, contains('0x0157'));

      final byXiaomi = XiaomiBandDetector.analyze(
        name: '',
        manufacturerIds: const [XiaomiBandDetector.xiaomiManufacturerId],
        serviceUuids: const [],
      );
      expect(byXiaomi.type, BandMatchType.xiaomiManufacturer);
      expect(byXiaomi.localizedReason, contains('0x038F'));

      final byService = XiaomiBandDetector.analyze(
        name: '',
        manufacturerIds: const [],
        serviceUuids: const ['0000fee0-0000-1000-8000-00805f9b34fb'],
      );
      expect(byService.type, BandMatchType.bleService);
      expect(byService.localizedReason, contains('FEE0'));

      final byBonded = XiaomiBandDetector.analyze(
        name: 'My Band',
        manufacturerIds: const [],
        serviceUuids: const [],
        isBonded: true,
      );
      expect(byBonded.type, BandMatchType.bondedDevice);
      expect(byBonded.localizedReason, isNotNull);

      const manual = BandMatchResult(
        isLikelyMiBand: true,
        type: BandMatchType.manualMac,
      );
      expect(manual.localizedReason, 'MAC agregada manualmente');

      final unrelated = XiaomiBandDetector.analyze(
        name: 'JBL Flip 6',
        manufacturerIds: const [0x004C],
        serviceUuids: const ['180a'],
      );
      expect(unrelated.isLikelyMiBand, isFalse);
      expect(unrelated.localizedReason, isNull);
    });
  });

  group('MacAddressValidator', () {
    test('normalizes dashed/raw MACs and rejects invalid input', () {
      expect(
        MacAddressValidator.normalize('c4-7c-8d-1a-2b-3c'),
        'C4:7C:8D:1A:2B:3C',
      );
      expect(
        MacAddressValidator.normalize('c47c8d1a2b3c'),
        'C4:7C:8D:1A:2B:3C',
      );
      expect(MacAddressValidator.normalize('invalid-mac'), isNull);
    });
  });

  group('BandSignal', () {
    test('covers proximity zones, bars, distance formatting, trends, and bogus RSSI', () {
      final t0 = DateTime(2026, 12, 4, 0, 0, 0);

      // No valid RSSI yet
      var signal = BandSignal.initial(
        id: 'C4:7C:8D:11:22:33',
        name: '',
        rssi: -127,
        timestamp: t0,
      );
      expect(signal.hasSignal, isFalse);
      expect(signal.displayName, 'Dispositivo BLE sin nombre');
      expect(signal.formattedDistance, '--');
      expect(signal.signalPercent, 0);
      expect(signal.signalBarsAt(t0), 0);
      expect(signal.normalizedRadarRadiusAt(t0), 0.92);
      expect(signal.proximityZoneAt(t0), ProximityZone.lost);

      // Receive valid sample and upgrade name
      signal = signal.withNewSample(
        rssi: -50,
        timestamp: t0.add(const Duration(seconds: 1)),
        name: 'Mi Band 9',
        txPowerLevel: -59,
      );
      expect(signal.hasSignal, isTrue);
      expect(signal.displayName, 'Mi Band 9');
      expect(signal.proximityZoneAt(t0.add(const Duration(seconds: 1))), ProximityZone.immediate);
      expect(signal.signalBarsAt(t0.add(const Duration(seconds: 1))), 4);
      expect(signal.formattedDistance, '< 1 m');
      expect(signal.signalPercent, greaterThan(70));

      // Bogus sentinel RSSI 127 should be ignored
      final afterBogus = signal.withNewSample(
        rssi: 127,
        timestamp: t0.add(const Duration(seconds: 2)),
      );
      expect(afterBogus.rawRssi, -50);

      // Receding samples -> near -> medium -> far -> veryFar
      var walkAway = BandSignal.initial(
        id: 'AA:BB:CC:DD:EE:FF',
        name: 'Band',
        rssi: -52,
        timestamp: t0,
      );
      for (final rssi in [-54, -56, -70, -76, -84, -95, -96, -98]) {
        walkAway = walkAway.withNewSample(
          rssi: rssi,
          timestamp: t0.add(const Duration(seconds: 2)),
        );
      }
      expect(walkAway.trend, SignalTrend.receding);
      expect(walkAway.signalBarsAt(t0.add(const Duration(seconds: 2))), 1);
      expect(walkAway.formattedDistance, contains('~'));

      // Check medium & near & veryFar zones directly
      final near = BandSignal.initial(id: '1', name: 'A', rssi: -62, timestamp: t0);
      expect(near.proximityZoneAt(t0), ProximityZone.near);
      expect(near.signalBarsAt(t0), 3);

      final medium = BandSignal.initial(id: '2', name: 'B', rssi: -74, timestamp: t0);
      expect(medium.proximityZoneAt(t0), ProximityZone.medium);
      expect(medium.signalBarsAt(t0), 2);

      final veryFar = BandSignal.initial(id: '3', name: 'C', rssi: -94, timestamp: t0);
      expect(veryFar.proximityZoneAt(t0), ProximityZone.veryFar);

      // Stale radius clamps outward
      expect(
        near.normalizedRadarRadiusAt(t0.add(const Duration(seconds: 15))),
        greaterThanOrEqualTo(0.80),
      );
      expect(
        near.copyWithConnection(isBonded: true, isConnected: true).isConnected,
        isTrue,
      );
    });
  });
}
