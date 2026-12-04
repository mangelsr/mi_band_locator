// GetX 4.7.3 binds MaterialApp/Theme via flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../localization/translation_keys.dart';
import '../../domain/band_signal.dart';
import '../../domain/proximity_zone.dart';

class DiscoveredDeviceTile extends StatelessWidget {
  final BandSignal device;
  final DateTime now;
  final bool isSelected;
  final VoidCallback onTap;

  const DiscoveredDeviceTile({
    super.key,
    required this.device,
    required this.now,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final zone = device.proximityZoneAt(now);
    final bars = device.signalBarsAt(now);
    final staleSecs = device.secondsSinceSeen(now);
    final accent =
        device.isLikelyMiBand ? const Color(0xFF00FFB2) : zone.color;

    return Material(
      color:
          isSelected ? const Color(0xFF102536) : const Color(0xFF0A1621),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color:
                  isSelected
                      ? accent
                      : (device.isLikelyMiBand
                          ? accent.withValues(alpha: 0.45)
                          : const Color(0xFF152839)),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              _SignalBarsIcon(bars: bars, color: zone.color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            device.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                        if (device.isLikelyMiBand) ...[
                          const SizedBox(width: 6),
                          _MiniTag(
                            text: TranslationKeys.tagXiaomi.tr,
                            color: const Color(0xFF00FFB2),
                          ),
                        ],
                        if (device.isBonded || device.isConnected) ...[
                          const SizedBox(width: 6),
                          _MiniTag(
                            text:
                                device.isConnected
                                    ? TranslationKeys.tagConnected.tr
                                    : TranslationKeys.tagBonded.tr,
                            color: const Color(0xFF60A5FA),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${device.id}${device.matchReason != null ? ' • ${device.matchReason}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.white.withValues(alpha: 0.58),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    device.hasSignal
                        ? '${device.smoothedRssi.round()} dBm'
                        : TranslationKeys.tileNoRssi.tr,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: zone.color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    device.hasSignal
                        ? TranslationKeys.tileDistanceAndAge.trParams({
                          'distance': device.formattedDistance,
                          'seconds': '$staleSecs',
                        })
                        : TranslationKeys.tileTapToTrack.tr,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.55),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SignalBarsIcon extends StatelessWidget {
  final int bars;
  final Color color;

  const _SignalBarsIcon({required this.bars, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(4, (i) {
        final active = i < bars;
        return Container(
          width: 4,
          height: 6.0 + i * 4.0,
          margin: const EdgeInsets.symmetric(horizontal: 1.2),
          decoration: BoxDecoration(
            color: active ? color : Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }),
    );
  }
}

class _MiniTag extends StatelessWidget {
  final String text;
  final Color color;

  const _MiniTag({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
