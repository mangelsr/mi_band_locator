// GetX 4.7.3 binds MaterialApp/Theme via flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'en_translations.dart';
import 'es_translations.dart';
import 'pt_translations.dart';

class RadarTranslations extends Translations {
  static const Locale fallbackLocale = Locale('en', 'US');

  static const List<Locale> supportedLocales = [
    Locale('es', 'ES'),
    Locale('en', 'US'),
    Locale('pt', 'BR'),
  ];

  @override
  Map<String, Map<String, String>> get keys => {
    'es': esTranslations,
    'es_ES': esTranslations,
    'en': enTranslations,
    'en_US': enTranslations,
    'pt': ptTranslations,
    'pt_BR': ptTranslations,
  };
}
