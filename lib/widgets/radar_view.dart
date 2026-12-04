import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/ble_device_signal.dart';

/// Interactive animated Bluetooth radar scope.
///
/// Maps smoothed RSSI values onto radial distance from the center:
/// stronger signal = closer to center; weaker signal = outer perimeter.
class RadarView extends StatefulWidget {
  final List<BleDeviceSignal> devices;
  final BleDeviceSignal? selectedDevice;
  final bool isScanning;
  final DateTime now;
  final ValueChanged<BleDeviceSignal> onSelectDevice;

  const RadarView({
    super.key,
    required this.devices,
    required this.selectedDevice,
    required this.isScanning,
    required this.now,
    required this.onSelectDevice,
  });

  @override
  State<RadarView> createState() => _RadarViewState();
}

class _RadarViewState extends State<RadarView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweepController;

  @override
  void initState() {
    super.initState();
    _sweepController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    if (widget.isScanning || widget.selectedDevice != null) {
      _sweepController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant RadarView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final shouldAnimate = widget.isScanning || widget.selectedDevice != null;
    if (shouldAnimate && !_sweepController.isAnimating) {
      _sweepController.repeat();
    } else if (!shouldAnimate && _sweepController.isAnimating) {
      _sweepController.stop();
    }
  }

  @override
  void dispose() {
    _sweepController.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details, double size) {
    final center = Offset(size / 2, size / 2);
    final maxRadius = (size / 2) - 18;
    final candidates =
        widget.selectedDevice != null
            ? [widget.selectedDevice!]
            : widget.devices.where((d) => d.hasSignal).take(16).toList();

    BleDeviceSignal? closest;
    var bestDistance = 32.0;

    for (final device in candidates) {
      final r = device.normalizedRadarRadiusAt(widget.now) * maxRadius;
      final angle = device.radarAngleRadians;
      final blipCenter = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );
      final tapDistance = (details.localPosition - blipCenter).distance;
      if (tapDistance < bestDistance) {
        bestDistance = tapDistance;
        closest = device;
      }
    }

    if (closest != null) {
      widget.onSelectDevice(closest);
    }
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.selectedDevice;
    final accentColor =
        target != null
            ? target.proximityZoneAt(widget.now).color
            : const Color(0xFF00FFB2);

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = math.min(constraints.maxWidth, constraints.maxHeight);
        return Center(
          child: SizedBox(
            width: size,
            height: size,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) => _handleTapDown(details, size),
              child: AnimatedBuilder(
                animation: _sweepController,
                builder: (context, _) {
                  return CustomPaint(
                    size: Size(size, size),
                    painter: _RadarPainter(
                      sweepProgress: _sweepController.value,
                      isActive: widget.isScanning || target != null,
                      accentColor: accentColor,
                      devices: widget.devices,
                      selectedDevice: target,
                      now: widget.now,
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RadarPainter extends CustomPainter {
  final double sweepProgress;
  final bool isActive;
  final Color accentColor;
  final List<BleDeviceSignal> devices;
  final BleDeviceSignal? selectedDevice;
  final DateTime now;

  _RadarPainter({
    required this.sweepProgress,
    required this.isActive,
    required this.accentColor,
    required this.devices,
    required this.selectedDevice,
    required this.now,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = (math.min(size.width, size.height) / 2) - 14;
    if (maxRadius <= 20) return;

    // 1. Background radar disc
    final bgPaint =
        Paint()
          ..shader = RadialGradient(
            colors: [
              accentColor.withValues(alpha: 0.12),
              const Color(0xFF0A1926),
              const Color(0xFF050B11),
            ],
            stops: const [0.0, 0.58, 1.0],
          ).createShader(Rect.fromCircle(center: center, radius: maxRadius));
    canvas.drawCircle(center, maxRadius, bgPaint);

    // 2. Outer glowing bezel
    final outerRingPaint =
        Paint()
          ..color = accentColor.withValues(alpha: 0.42)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6;
    canvas.drawCircle(center, maxRadius, outerRingPaint);

    // 3. Concentric distance rings
    const ringFractions = [0.25, 0.50, 0.75, 1.0];
    const ringLabels = ['< 1m', '3m', '7m', '15m'];
    final gridPaint =
        Paint()
          ..color = accentColor.withValues(alpha: 0.18)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0;

    for (var i = 0; i < ringFractions.length; i++) {
      final r = maxRadius * ringFractions[i];
      if (i < ringFractions.length - 1) {
        canvas.drawCircle(center, r, gridPaint);
      }
      _drawLabel(
        canvas,
        ringLabels[i],
        Offset(center.dx + 4, center.dy - r + 3),
        TextStyle(
          color: accentColor.withValues(alpha: 0.55),
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
        ),
      );
    }

    // 4. Crosshairs and degree ticks
    canvas.drawLine(
      Offset(center.dx - maxRadius, center.dy),
      Offset(center.dx + maxRadius, center.dy),
      gridPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - maxRadius),
      Offset(center.dx, center.dy + maxRadius),
      gridPaint,
    );

    final tickPaint =
        Paint()
          ..color = accentColor.withValues(alpha: 0.30)
          ..strokeWidth = 1.1;
    for (var deg = 0; deg < 360; deg += 15) {
      final rad = deg * math.pi / 180.0;
      final isMajor = deg % 45 == 0;
      final inner = maxRadius - (isMajor ? 8.0 : 4.0);
      canvas.drawLine(
        Offset(center.dx + math.cos(rad) * inner, center.dy + math.sin(rad) * inner),
        Offset(center.dx + math.cos(rad) * maxRadius, center.dy + math.sin(rad) * maxRadius),
        tickPaint,
      );
    }

    // 5. Rotating sweep cone
    final sweepAngle = sweepProgress * 2 * math.pi;
    if (isActive) {
      final rect = Rect.fromCircle(center: center, radius: maxRadius);
      final sweepPaint =
          Paint()
            ..shader = SweepGradient(
              startAngle: 0.0,
              endAngle: 2 * math.pi,
              colors: [
                accentColor.withValues(alpha: 0.0),
                accentColor.withValues(alpha: 0.02),
                accentColor.withValues(alpha: 0.28),
              ],
              stops: const [0.0, 0.72, 1.0],
              transform: GradientRotation(sweepAngle),
            ).createShader(rect);
      canvas.drawCircle(center, maxRadius, sweepPaint);

      final beamEnd = Offset(
        center.dx + math.cos(sweepAngle) * maxRadius,
        center.dy + math.sin(sweepAngle) * maxRadius,
      );
      canvas.drawLine(
        center,
        beamEnd,
        Paint()
          ..color = accentColor.withValues(alpha: 0.85)
          ..strokeWidth = 1.8,
      );
    }

    // 6. Plot blips
    if (selectedDevice != null) {
      _drawLockedTarget(canvas, center, maxRadius, selectedDevice!, sweepProgress);
    } else {
      final visible =
          devices.where((d) => d.hasSignal).take(16).toList(growable: false);
      for (final d in visible.reversed) {
        _drawOverviewBlip(canvas, center, maxRadius, d, sweepAngle);
      }
    }

    // 7. Center observer dot ("TÚ")
    canvas.drawCircle(
      center,
      10,
      Paint()..color = const Color(0xFF0A1926),
    );
    canvas.drawCircle(
      center,
      10,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(
      center,
      4.5,
      Paint()..color = Colors.white,
    );
  }

  void _drawLockedTarget(
    Canvas canvas,
    Offset center,
    double maxRadius,
    BleDeviceSignal target,
    double pulse,
  ) {
    final zone = target.proximityZoneAt(now);
    final zoneColor = zone.color;
    final normRadius = target.normalizedRadarRadiusAt(now);
    final targetRadius = normRadius * maxRadius;

    // Proximity halo ring at the exact RSSI radius
    canvas.drawCircle(
      center,
      targetRadius,
      Paint()
        ..color = zoneColor.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    if (!target.hasSignal) {
      return;
    }

    final angle = target.radarAngleRadians;
    final pos = Offset(
      center.dx + math.cos(angle) * targetRadius,
      center.dy + math.sin(angle) * targetRadius,
    );

    // Connecting vector from center to target
    canvas.drawLine(
      center,
      pos,
      Paint()
        ..color = zoneColor.withValues(alpha: 0.35)
        ..strokeWidth = 1.2,
    );

    // Expanding sonar pulse around target
    final rippleRadius = 10.0 + pulse * 24.0;
    final rippleAlpha = (1.0 - pulse) * 0.55;
    canvas.drawCircle(
      pos,
      rippleRadius,
      Paint()
        ..color = zoneColor.withValues(alpha: rippleAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Target core blip
    canvas.drawCircle(
      pos,
      11,
      Paint()..color = zoneColor.withValues(alpha: 0.25),
    );
    canvas.drawCircle(
      pos,
      6.5,
      Paint()..color = zoneColor,
    );
    canvas.drawCircle(
      pos,
      2.5,
      Paint()..color = Colors.white,
    );

    // Blip caption
    final caption = '${target.smoothedRssi.round()} dBm';
    final labelOffset = Offset(
      (pos.dx - 24).clamp(center.dx - maxRadius + 8, center.dx + maxRadius - 62),
      pos.dy > center.dy ? pos.dy + 12 : pos.dy - 24,
    );
    _drawPillLabel(canvas, caption, labelOffset, zoneColor);
  }

  void _drawOverviewBlip(
    Canvas canvas,
    Offset center,
    double maxRadius,
    BleDeviceSignal device,
    double sweepAngle,
  ) {
    final r = device.normalizedRadarRadiusAt(now) * maxRadius;
    final angle = device.radarAngleRadians;
    final pos = Offset(
      center.dx + math.cos(angle) * r,
      center.dy + math.sin(angle) * r,
    );

    final isMiBand = device.isLikelyMiBand;
    final isStale = device.isStaleAt(now);
    final baseColor =
        isMiBand ? const Color(0xFF00FFB2) : const Color(0xFF60A5FA);
    final alpha = isStale ? 0.30 : (isMiBand ? 0.95 : 0.60);

    // Subtle flare when the sweep beam recently passed this angle
    var angleDiff = (sweepAngle - angle) % (2 * math.pi);
    if (angleDiff < 0) angleDiff += 2 * math.pi;
    final sweepBoost = angleDiff < 0.75 ? (1.0 - angleDiff / 0.75) : 0.0;

    if (isMiBand || sweepBoost > 0.1) {
      canvas.drawCircle(
        pos,
        (isMiBand ? 12.0 : 8.0) + sweepBoost * 5.0,
        Paint()..color = baseColor.withValues(alpha: alpha * 0.28),
      );
    }

    canvas.drawCircle(
      pos,
      isMiBand ? 5.5 : 3.8,
      Paint()..color = baseColor.withValues(alpha: alpha),
    );

    if (isMiBand && !isStale) {
      final shortName =
          device.name.length > 14
              ? '${device.name.substring(0, 13)}…'
              : device.name;
      final labelOffset = Offset(
        (pos.dx - 34).clamp(center.dx - maxRadius + 4, center.dx + maxRadius - 92),
        pos.dy > center.dy ? pos.dy + 9 : pos.dy - 21,
      );
      _drawPillLabel(canvas, shortName, labelOffset, baseColor);
    }
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset offset,
    TextStyle style,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, offset);
  }

  void _drawPillLabel(
    Canvas canvas,
    String text,
    Offset offset,
    Color color,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        offset.dx - 5,
        offset.dy - 2,
        painter.width + 10,
        painter.height + 4,
      ),
      const Radius.circular(6),
    );
    canvas.drawRRect(
      rect,
      Paint()..color = const Color(0xCC061018),
    );
    canvas.drawRRect(
      rect,
      Paint()
        ..color = color.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) => true;
}
