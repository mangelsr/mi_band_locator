// GetX 4.7.3's GetMaterialApp expects ThemeData from package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

abstract final class RadarTheme {
  static ThemeData get dark {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF00FFB2),
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: baseScheme.copyWith(
        primary: const Color(0xFF00FFB2),
        surface: const Color(0xFF08131E),
      ),
      scaffoldBackgroundColor: const Color(0xFF050B11),
    );
  }
}
