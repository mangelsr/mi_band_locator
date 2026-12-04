import 'dart:math' as math;

// GetX 4.7.3 binds MaterialApp/Theme via flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../localization/translation_keys.dart';

/// Real-time RSSI waveform showing whether signal strength is rising or falling.
class SignalSparkline extends StatelessWidget {
  final List<int> samples;
  final int bestRssi;
  final Color accentColor;

  const SignalSparkline({
    super.key,
    required this.samples,
    required this.bestRssi,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      decoration: BoxDecoration(
        color: const Color(0xFF07111A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.25)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child:
          samples.length < 2
              ? Center(
                child: Text(
                  TranslationKeys.sparklineWaiting.tr,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 11.5,
                  ),
                ),
              )
              : CustomPaint(
                size: Size.infinite,
                painter: _SparklinePainter(
                  samples: samples,
                  bestRssi: bestRssi,
                  accentColor: accentColor,
                ),
              ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<int> samples;
  final int bestRssi;
  final Color accentColor;

  _SparklinePainter({
    required this.samples,
    required this.bestRssi,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const minDbm = -105.0;
    const maxDbm = -35.0;

    double yFor(num dbm) {
      final t = ((dbm - minDbm) / (maxDbm - minDbm)).clamp(0.0, 1.0);
      return size.height - t * (size.height - 6) - 3;
    }

    if (bestRssi >= -110 && bestRssi <= 0) {
      final bestY = yFor(bestRssi);
      final dashPaint =
          Paint()
            ..color = Colors.white.withValues(alpha: 0.22)
            ..strokeWidth = 1;
      for (double x = 0; x < size.width; x += 8) {
        canvas.drawLine(
          Offset(x, bestY),
          Offset(math.min(x + 4, size.width), bestY),
          dashPaint,
        );
      }
    }

    final linePath = Path();
    final fillPath = Path();
    final count = samples.length;

    for (var i = 0; i < count; i++) {
      final x = (i / (count - 1)) * size.width;
      final y = yFor(samples[i]);
      if (i == 0) {
        linePath.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        linePath.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accentColor.withValues(alpha: 0.30),
            accentColor.withValues(alpha: 0.02),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      linePath,
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final lastOffset = Offset(size.width, yFor(samples.last));
    canvas.drawCircle(lastOffset, 4.0, Paint()..color = accentColor);
    canvas.drawCircle(lastOffset, 1.8, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.samples != samples ||
        oldDelegate.bestRssi != bestRssi ||
        oldDelegate.accentColor != accentColor;
  }
}
