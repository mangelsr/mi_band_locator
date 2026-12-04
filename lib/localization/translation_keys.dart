/// Typed translation keys consumed with GetX `.tr` and `.trParams`.
abstract final class TranslationKeys {
  static const appTitle = 'app_title';
  static const subtitleScanning = 'subtitle_scanning';
  static const subtitlePaused = 'subtitle_paused';

  static const actionScan = 'action_scan';
  static const actionPause = 'action_pause';
  static const actionEnableBluetooth = 'action_enable_bluetooth';
  static const actionGrantPermission = 'action_grant_permission';
  static const actionOpenSettings = 'action_open_settings';
  static const actionCancel = 'action_cancel';
  static const actionLockRadar = 'action_lock_radar';
  static const actionUnlockTarget = 'action_unlock_target';
  static const actionVibrate = 'action_vibrate';
  static const actionStartGatt = 'action_start_gatt';
  static const actionStopGatt = 'action_stop_gatt';

  static const tooltipToggleHapticsOn = 'tooltip_toggle_haptics_on';
  static const tooltipToggleHapticsOff = 'tooltip_toggle_haptics_off';
  static const tooltipTips = 'tooltip_tips';
  static const tooltipLanguage = 'tooltip_language';

  static const languageSpanish = 'language_spanish';
  static const languageEnglish = 'language_english';
  static const languagePortuguese = 'language_portuguese';

  static const bannerBluetoothOff = 'banner_bluetooth_off';
  static const bannerPermissionDenied = 'banner_permission_denied';
  static const bannerPermissionPermanent = 'banner_permission_permanent';

  static const radarHintOverview = 'radar_hint_overview';
  static const radarHintLocked = 'radar_hint_locked';

  static const zoneImmediateLabel = 'zone_immediate_label';
  static const zoneImmediateHint = 'zone_immediate_hint';
  static const zoneNearLabel = 'zone_near_label';
  static const zoneNearHint = 'zone_near_hint';
  static const zoneMediumLabel = 'zone_medium_label';
  static const zoneMediumHint = 'zone_medium_hint';
  static const zoneFarLabel = 'zone_far_label';
  static const zoneFarHint = 'zone_far_hint';
  static const zoneVeryFarLabel = 'zone_very_far_label';
  static const zoneVeryFarHint = 'zone_very_far_hint';
  static const zoneLostLabel = 'zone_lost_label';
  static const zoneLostHint = 'zone_lost_hint';

  static const trendApproaching = 'trend_approaching';
  static const trendReceding = 'trend_receding';
  static const trendStable = 'trend_stable';

  static const matchName = 'match_name';
  static const matchHuami = 'match_huami';
  static const matchXiaomi = 'match_xiaomi';
  static const matchService = 'match_service';
  static const matchBonded = 'match_bonded';
  static const matchManualMac = 'match_manual_mac';

  static const unnamedBleDevice = 'unnamed_ble_device';
  static const manualBandDefaultLabel = 'manual_band_default_label';

  static const hudMetricRssi = 'hud_metric_rssi';
  static const hudMetricDistance = 'hud_metric_distance';
  static const hudMetricBestSignal = 'hud_metric_best_signal';
  static const hudMetricLastPacket = 'hud_metric_last_packet';
  static const hudLastSeenSeconds = 'hud_last_seen_seconds';
  static const hudPending = 'hud_pending';
  static const sparklineWaiting = 'sparkline_waiting';

  static const filterXiaomiOnly = 'filter_xiaomi_only';
  static const filterAllBle = 'filter_all_ble';
  static const filterManualMac = 'filter_manual_mac';
  static const searchHint = 'search_hint';

  static const emptyXiaomiOnly = 'empty_xiaomi_only';
  static const emptyAllDevices = 'empty_all_devices';

  static const tagXiaomi = 'tag_xiaomi';
  static const tagConnected = 'tag_connected';
  static const tagBonded = 'tag_bonded';
  static const tileNoRssi = 'tile_no_rssi';
  static const tileTapToTrack = 'tile_tap_to_track';
  static const tileDistanceAndAge = 'tile_distance_and_age';

  static const dialogMacTitle = 'dialog_mac_title';
  static const dialogMacHelper = 'dialog_mac_helper';
  static const dialogMacFieldLabel = 'dialog_mac_field_label';
  static const dialogMacError = 'dialog_mac_error';
  static const dialogMacAliasLabel = 'dialog_mac_alias_label';

  static const tipsTitle = 'tips_title';
  static const tip1Title = 'tip_1_title';
  static const tip1Body = 'tip_1_body';
  static const tip2Title = 'tip_2_title';
  static const tip2Body = 'tip_2_body';
  static const tip3Title = 'tip_3_title';
  static const tip3Body = 'tip_3_body';
  static const tip4Title = 'tip_4_title';
  static const tip4Body = 'tip_4_body';
  static const privacyNote = 'privacy_note';

  static const msgBleUnsupported = 'msg_ble_unsupported';
  static const msgPermPermanent = 'msg_perm_permanent';
  static const msgPermRequired = 'msg_perm_required';
  static const msgLocationRequired = 'msg_location_required';
  static const msgEnableBluetooth = 'msg_enable_bluetooth';
  static const msgScanFailed = 'msg_scan_failed';
  static const msgBluetoothTurnOnFailed = 'msg_bluetooth_turn_on_failed';
  static const msgInvalidMac = 'msg_invalid_mac';
  static const msgRadarLockedMac = 'msg_radar_locked_mac';
  static const msgGattConnecting = 'msg_gatt_connecting';
  static const msgGattActive = 'msg_gatt_active';
  static const msgGattFailed = 'msg_gatt_failed';
  static const msgVibratingTry = 'msg_vibrating_try';
  static const msgVibrationSent = 'msg_vibration_sent';
  static const msgAlertNotificationSent = 'msg_alert_notification_sent';
  static const msgVibrationUnsupported = 'msg_vibration_unsupported';
  static const msgVibrationFailed = 'msg_vibration_failed';
}
