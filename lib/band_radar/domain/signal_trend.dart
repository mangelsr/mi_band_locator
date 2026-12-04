import 'package:get/get.dart';

import '../../localization/translation_keys.dart';

/// Direction of RSSI change over the latest samples.
enum SignalTrend {
  approaching,
  receding,
  stable,
}

extension SignalTrendInfo on SignalTrend {
  String get label {
    switch (this) {
      case SignalTrend.approaching:
        return TranslationKeys.trendApproaching.tr;
      case SignalTrend.receding:
        return TranslationKeys.trendReceding.tr;
      case SignalTrend.stable:
        return TranslationKeys.trendStable.tr;
    }
  }
}
