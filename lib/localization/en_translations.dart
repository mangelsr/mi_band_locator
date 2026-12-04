import 'translation_keys.dart';

const Map<String, String> enTranslations = {
  TranslationKeys.appTitle: 'Mi Band Radar',
  TranslationKeys.subtitleScanning: 'Live BLE scanning • Ad-free',
  TranslationKeys.subtitlePaused: 'Radar paused • Ad-free',

  TranslationKeys.actionScan: 'Scan',
  TranslationKeys.actionPause: 'Pause',
  TranslationKeys.actionEnableBluetooth: 'Turn On',
  TranslationKeys.actionGrantPermission: 'Allow',
  TranslationKeys.actionOpenSettings: 'Open Settings',
  TranslationKeys.actionCancel: 'Cancel',
  TranslationKeys.actionLockRadar: 'Lock radar',
  TranslationKeys.actionUnlockTarget: 'Release',
  TranslationKeys.actionVibrate: 'Vibrate band',
  TranslationKeys.actionStartGatt: 'GATT Tracking',
  TranslationKeys.actionStopGatt: 'Stop GATT',

  TranslationKeys.tooltipToggleHapticsOn: 'Disable haptic pulse',
  TranslationKeys.tooltipToggleHapticsOff: 'Enable haptic pulse',
  TranslationKeys.tooltipTips: 'Search tips',
  TranslationKeys.tooltipLanguage: 'Language',

  TranslationKeys.languageSpanish: 'Español',
  TranslationKeys.languageEnglish: 'English',
  TranslationKeys.languagePortuguese: 'Português',

  TranslationKeys.bannerBluetoothOff:
      'Bluetooth is turned off. Enable it to locate your band.',
  TranslationKeys.bannerPermissionDenied:
      'Allow nearby Bluetooth access to scan for your band.',
  TranslationKeys.bannerPermissionPermanent:
      'Bluetooth permissions are denied in Settings.',

  TranslationKeys.radarHintOverview:
      'Tap a green blip (Xiaomi) or select your band from the list below',
  TranslationKeys.radarHintLocked:
      'Walk slowly: the closer the blip gets to the center, the closer your Mi Band is',

  TranslationKeys.zoneImmediateLabel: 'RIGHT HERE!',
  TranslationKeys.zoneImmediateHint: 'Check within 1 meter around you',
  TranslationKeys.zoneNearLabel: 'VERY CLOSE',
  TranslationKeys.zoneNearHint: 'You are in the right spot, move slowly',
  TranslationKeys.zoneMediumLabel: 'NEARBY',
  TranslationKeys.zoneMediumHint: 'In the same room or very close',
  TranslationKeys.zoneFarLabel: 'FAR',
  TranslationKeys.zoneFarHint: 'Weak signal, walk toward higher dBm values',
  TranslationKeys.zoneVeryFarLabel: 'VERY FAR',
  TranslationKeys.zoneVeryFarHint: 'At the edge of Bluetooth range',
  TranslationKeys.zoneLostLabel: 'NO SIGNAL',
  TranslationKeys.zoneLostHint: 'No recent packets; walk around the area',

  TranslationKeys.trendApproaching: 'Getting closer',
  TranslationKeys.trendReceding: 'Moving away',
  TranslationKeys.trendStable: 'Stable',

  TranslationKeys.matchName: 'Xiaomi / Mi Band name',
  TranslationKeys.matchHuami: 'Huami / Zepp manufacturer (0x0157)',
  TranslationKeys.matchXiaomi: 'Xiaomi manufacturer (0x038F)',
  TranslationKeys.matchService: 'BLE service @token',
  TranslationKeys.matchBonded: 'Paired band on device',
  TranslationKeys.matchManualMac: 'Manually added MAC',

  TranslationKeys.unnamedBleDevice: 'Unnamed BLE device',
  TranslationKeys.manualBandDefaultLabel: 'My Xiaomi Band',

  TranslationKeys.hudMetricRssi: 'Signal (RSSI)',
  TranslationKeys.hudMetricDistance: 'Approx. distance',
  TranslationKeys.hudMetricBestSignal: 'Peak signal',
  TranslationKeys.hudMetricLastPacket: 'Last packet',
  TranslationKeys.hudLastSeenSeconds: '@seconds s ago',
  TranslationKeys.hudPending: 'pending',
  TranslationKeys.sparklineWaiting:
      'Waiting for more RSSI packets to plot trend…',

  TranslationKeys.filterXiaomiOnly: 'Xiaomi / Mi Band (@count)',
  TranslationKeys.filterAllBle: 'All BLE (@count)',
  TranslationKeys.filterManualMac: 'Manual MAC',
  TranslationKeys.searchHint: 'Filter by name or MAC address…',

  TranslationKeys.emptyXiaomiOnly:
      'No Xiaomi / Mi Band detected yet.\nTry switching to "All BLE" or entering the MAC manually.',
  TranslationKeys.emptyAllDevices: 'Scanning nearby Bluetooth devices…',

  TranslationKeys.tagXiaomi: 'XIAOMI',
  TranslationKeys.tagConnected: 'CONNECTED',
  TranslationKeys.tagBonded: 'PAIRED',
  TranslationKeys.tileNoRssi: 'No RSSI',
  TranslationKeys.tileTapToTrack: 'Tap to track',
  TranslationKeys.tileDistanceAndAge: '@distance • @seconds s',

  TranslationKeys.dialogMacTitle: 'Find by MAC address',
  TranslationKeys.dialogMacHelper:
      'If your band hides its name, check its Bluetooth address in Mi Fitness or Zepp Life → Device → About.',
  TranslationKeys.dialogMacFieldLabel: 'MAC address',
  TranslationKeys.dialogMacError: 'Use AA:BB:CC:DD:EE:FF format',
  TranslationKeys.dialogMacAliasLabel: 'Optional label',

  TranslationKeys.tipsTitle: 'Tips to find your Mi Band',
  TranslationKeys.tip1Title: '1. Walk slowly and watch dBm',
  TranslationKeys.tip1Body:
      'Bluetooth uses a single antenna, so the radar shows proximity (radius), not compass bearing. Closer to 0 (e.g. -52 dBm vs -82 dBm) means closer to the band.',
  TranslationKeys.tip2Title: '2. Already connected to your phone?',
  TranslationKeys.tip2Body:
      'While connected to Mi Fitness or Zepp Life, a Mi Band may stop advertising publicly. Check devices marked "PAIRED" and use "GATT Tracking".',
  TranslationKeys.tip3Title: '3. Not showing a Xiaomi name?',
  TranslationKeys.tip3Body:
      'Some models advertise without a name when discoverable mode is off. Switch to "All BLE" or enter its MAC address manually.',
  TranslationKeys.tip4Title: '4. Avoid blocking the signal with your body',
  TranslationKeys.tip4Body:
      'The human body absorbs 2.4 GHz signals. Turn 360° slowly holding your phone in front of you to see which direction boosts signal strength.',
  TranslationKeys.privacyNote:
      '100% private: no ads, no accounts, and no data ever leaves your device.',

  TranslationKeys.msgBleUnsupported:
      'This device does not support Bluetooth Low Energy.',
  TranslationKeys.msgPermPermanent:
      'Bluetooth permissions are permanently denied. Open Settings to allow them.',
  TranslationKeys.msgPermRequired:
      'Bluetooth permissions are required to scan for your Mi Band.',
  TranslationKeys.msgLocationRequired:
      'On Android 11 or lower, Location (GPS) must be enabled for BLE scanning.',
  TranslationKeys.msgEnableBluetooth: 'Turn on Bluetooth to start the radar.',
  TranslationKeys.msgScanFailed: 'Could not start BLE scan: @error',
  TranslationKeys.msgBluetoothTurnOnFailed:
      'Could not turn on Bluetooth automatically.',
  TranslationKeys.msgInvalidMac: 'Invalid MAC format. Example: C4:7C:8D:1A:2B:3C',
  TranslationKeys.msgRadarLockedMac:
      'Radar locked on @mac. Walk slowly to pick up packets.',
  TranslationKeys.msgGattConnecting: 'Connecting via GATT to @mac…',
  TranslationKeys.msgGattActive:
      'Direct GATT tracking active (reading live RSSI).',
  TranslationKeys.msgGattFailed:
      'Could not connect via GATT. If the band is far away, use standard BLE scanning.',
  TranslationKeys.msgVibratingTry: 'Trying to vibrate the band…',
  TranslationKeys.msgVibrationSent: 'Vibration alert sent to the band!',
  TranslationKeys.msgAlertNotificationSent:
      'Find alert notification sent (if paired).',
  TranslationKeys.msgVibrationUnsupported:
      'This model requires the official app to vibrate; use the RSSI radar to locate it.',
  TranslationKeys.msgVibrationFailed:
      'Could not send vibration alert (it may be out of range or require Zepp/Mi Fitness).',
};
