// GetX 4.7.3 binds MaterialApp/Theme via flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../band_radar/presentation/pages/band_radar_page.dart';
import '../localization/radar_translations.dart';
import '../localization/translation_keys.dart';
import 'radar_bindings.dart';
import 'radar_theme.dart';

class MiBandRadarApp extends StatelessWidget {
  final Bindings? initialBinding;
  final Locale? initialLocale;

  const MiBandRadarApp({
    super.key,
    this.initialBinding,
    this.initialLocale,
  });

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: TranslationKeys.appTitle.tr,
      debugShowCheckedModeBanner: false,
      translations: RadarTranslations(),
      locale: initialLocale ?? Get.deviceLocale ?? const Locale('es', 'ES'),
      fallbackLocale: RadarTranslations.fallbackLocale,
      theme: RadarTheme.dark,
      initialBinding: initialBinding ?? RadarBindings(),
      home: const BandRadarPage(),
    );
  }
}
