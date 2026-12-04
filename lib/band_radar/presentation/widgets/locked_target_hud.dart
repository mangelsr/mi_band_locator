// GetX 4.7.3 binds MaterialApp/Theme via flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../localization/translation_keys.dart';
import '../../domain/band_signal.dart';
import '../../domain/proximity_zone.dart';
import '../../domain/signal_trend.dart';
import 'signal_sparkline.dart';

class LockedTargetHud extends StatelessWidget {
  final BandSignal device;
  final DateTime now;
  final bool directGattTracking;
  final bool isBusyAction;
  final VoidCallback onUnlock;
  final VoidCallback onVibrate;
  final VoidCallback onToggleGatt;

  const LockedTargetHud({
    super.key,
    required this.device,
    required this.now,
    required this.directGattTracking,
    required this.isBusyAction,
    required this.onUnlock,
    required this.onVibrate,
    required this.onToggleGatt,
  });

  @override
  Widget build(BuildContext context) {
    final zone = device.proximityZoneAt(now);
    final zoneColor = zone.color;
    final trend = device.trend;
    final staleSecs = device.secondsSinceSeen(now);

    IconData trendIcon;
    Color trendColor;
    switch (trend) {
      case SignalTrend.approaching:
        trendIcon = Icons.trending_up;
        trendColor = const Color(0xFF00FFB2);
      case SignalTrend.receding:
        trendIcon = Icons.trending_down;
        trendColor = const Color(0xFFFF6B35);
      case SignalTrend.stable:
        trendIcon = Icons.trending_flat;
        trendColor = Colors.white70;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1824),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: zoneColor.withValues(alpha: 0.55), width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: zoneColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  zone.label,
                  style: TextStyle(
                    color: zoneColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (device.hasSignal)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(trendIcon, size: 16, color: trendColor),
                    const SizedBox(width: 4),
                    Text(
                      trend.label,
                      style: TextStyle(
                        color: trendColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              const Spacer(),
              TextButton.icon(
                onPressed: onUnlock,
                icon: const Icon(Icons.close, size: 16),
                label: Text(TranslationKeys.actionUnlockTarget.tr),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            device.displayName,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          Text(
            '${device.id}${device.matchReason != null ? ' • ${device.matchReason}' : ''}',
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.60),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _HudMetric(
                label: TranslationKeys.hudMetricRssi.tr,
                value:
                    device.hasSignal
                        ? '${device.smoothedRssi.round()} dBm'
                        : '-- dBm',
                accent: zoneColor,
              ),
              _HudMetric(
                label: TranslationKeys.hudMetricDistance.tr,
                value: device.formattedDistance,
                accent: Colors.white,
              ),
              _HudMetric(
                label: TranslationKeys.hudMetricBestSignal.tr,
                value: device.hasSignal ? '${device.bestRssi} dBm' : '--',
                accent: const Color(0xFF93C5FD),
              ),
              _HudMetric(
                label: TranslationKeys.hudMetricLastPacket.tr,
                value:
                    device.hasSignal
                        ? TranslationKeys.hudLastSeenSeconds.trParams({
                          'seconds': '$staleSecs',
                        })
                        : TranslationKeys.hudPending.tr,
                accent:
                    staleSecs > 5 ? const Color(0xFFFF6B35) : Colors.white70,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            zone.hint,
            style: TextStyle(
              fontSize: 12,
              color: zoneColor.withValues(alpha: 0.92),
            ),
          ),
          const SizedBox(height: 10),
          SignalSparkline(
            samples: device.rssiHistory,
            bestRssi: device.bestRssi,
            accentColor: zoneColor,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isBusyAction ? null : onVibrate,
                  icon: const Icon(Icons.vibration, size: 18),
                  label: Text(TranslationKeys.actionVibrate.tr),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: isBusyAction ? null : onToggleGatt,
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        directGattTracking
                            ? const Color(0xFF00FFB2).withValues(alpha: 0.20)
                            : const Color(0xFF15293B),
                  ),
                  icon: Icon(
                    directGattTracking ? Icons.link_off : Icons.link,
                    size: 18,
                  ),
                  label: Text(
                    directGattTracking
                        ? TranslationKeys.actionStopGatt.tr
                        : TranslationKeys.actionStartGatt.tr,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HudMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;

  const _HudMetric({
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              color: Colors.white.withValues(alpha: 0.55),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}
