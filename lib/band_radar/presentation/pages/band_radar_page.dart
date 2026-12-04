import 'dart:math' as math;

// GetX 4.7.3 binds MaterialApp/Theme via flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../bluetooth/domain/ble_models.dart';
import '../../../localization/translation_keys.dart';
import '../../../manual_target/presentation/manual_mac_dialog.dart';
import '../../../search_tips/presentation/search_tips_sheet.dart';
import '../../domain/band_signal.dart';
import '../../state/band_radar_controller.dart';
import '../widgets/discovered_device_tile.dart';
import '../widgets/locked_target_hud.dart';
import '../widgets/radar_scope_view.dart';
import '../widgets/radar_status_banners.dart';

class BandRadarPage extends GetView<BandRadarController> {
  const BandRadarPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _BandRadarPageContent(controller: controller);
  }
}

class _BandRadarPageContent extends StatefulWidget {
  final BandRadarController controller;

  const _BandRadarPageContent({required this.controller});

  @override
  State<_BandRadarPageContent> createState() => _BandRadarPageContentState();
}

class _BandRadarPageContentState extends State<_BandRadarPageContent> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF08131E),
        surfaceTintColor: Colors.transparent,
        title: Obx(
          () {
            ctrl.currentLocale.value;
            return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                TranslationKeys.appTitle.tr,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
              Text(
                ctrl.isScanning.value
                    ? TranslationKeys.subtitleScanning.tr
                    : TranslationKeys.subtitlePaused.tr,
                style: TextStyle(
                  fontSize: 11.5,
                  color:
                      ctrl.isScanning.value
                          ? const Color(0xFF00FFB2)
                          : Colors.white60,
                ),
              ),
            ],
          );
          },
        ),
        actions: [
          Obx(
            () => IconButton(
              tooltip:
                  ctrl.hapticsEnabled.value
                      ? TranslationKeys.tooltipToggleHapticsOn.tr
                      : TranslationKeys.tooltipToggleHapticsOff.tr,
              onPressed:
                  () => ctrl.setHapticsEnabled(!ctrl.hapticsEnabled.value),
              icon: Icon(
                ctrl.hapticsEnabled.value ? Icons.vibration : Icons.mobile_off,
                color:
                    ctrl.hapticsEnabled.value
                        ? const Color(0xFF00FFB2)
                        : Colors.white54,
              ),
            ),
          ),
          PopupMenuButton<Locale>(
            tooltip: TranslationKeys.tooltipLanguage.tr,
            icon: const Icon(Icons.translate),
            color: const Color(0xFF0E1B28),
            onSelected: ctrl.changeLocale,
            itemBuilder:
                (_) => [
                  PopupMenuItem(
                    value: const Locale('es', 'ES'),
                    child: Text(TranslationKeys.languageSpanish.tr),
                  ),
                  PopupMenuItem(
                    value: const Locale('en', 'US'),
                    child: Text(TranslationKeys.languageEnglish.tr),
                  ),
                  PopupMenuItem(
                    value: const Locale('pt', 'BR'),
                    child: Text(TranslationKeys.languagePortuguese.tr),
                  ),
                ],
          ),
          IconButton(
            tooltip: TranslationKeys.tooltipTips.tr,
            onPressed: () => showSearchTipsSheet(context),
            icon: const Icon(Icons.help_outline),
          ),
          Obx(
            () => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilledButton.icon(
                onPressed: ctrl.toggleScan,
                style: FilledButton.styleFrom(
                  backgroundColor:
                      ctrl.isScanning.value
                          ? const Color(0xFF1A2F42)
                          : const Color(0xFF00FFB2),
                  foregroundColor:
                      ctrl.isScanning.value
                          ? Colors.white
                          : const Color(0xFF041016),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                icon: Icon(
                  ctrl.isScanning.value ? Icons.pause : Icons.play_arrow,
                  size: 18,
                ),
                label: Text(
                  ctrl.isScanning.value
                      ? TranslationKeys.actionPause.tr
                      : TranslationKeys.actionScan.tr,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Obx(() {
        ctrl.currentLocale.value;
        final devices = ctrl.filteredDevices;
        final selected = ctrl.selectedDevice;
        final now = ctrl.currentTime.value;

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (ctrl.adapterStatus.value == BleAdapterStatus.off)
                      RadarActionBanner(
                        icon: Icons.bluetooth_disabled,
                        color: const Color(0xFFFFB800),
                        message: TranslationKeys.bannerBluetoothOff.tr,
                        actionLabel: TranslationKeys.actionEnableBluetooth.tr,
                        onAction: ctrl.turnOnBluetooth,
                      ),
                    if (ctrl.permissionState.value ==
                            BlePermissionState.denied ||
                        ctrl.permissionState.value ==
                            BlePermissionState.permanentlyDenied)
                      RadarActionBanner(
                        icon: Icons.security,
                        color: const Color(0xFFFF6B35),
                        message:
                            ctrl.permissionState.value ==
                                    BlePermissionState.permanentlyDenied
                                ? TranslationKeys.bannerPermissionPermanent.tr
                                : TranslationKeys.bannerPermissionDenied.tr,
                        actionLabel:
                            ctrl.permissionState.value ==
                                    BlePermissionState.permanentlyDenied
                                ? TranslationKeys.actionOpenSettings.tr
                                : TranslationKeys.actionGrantPermission.tr,
                        onAction:
                            ctrl.permissionState.value ==
                                    BlePermissionState.permanentlyDenied
                                ? ctrl.openAppSettingsPage
                                : ctrl.startScan,
                      ),
                    if (ctrl.errorMessage.value != null)
                      RadarMessageBanner(
                        message: ctrl.errorMessage.value!,
                        isError: true,
                        onDismiss: ctrl.clearMessages,
                      )
                    else if (ctrl.statusMessage.value != null)
                      RadarMessageBanner(
                        message: ctrl.statusMessage.value!,
                        isError: false,
                        onDismiss: ctrl.clearMessages,
                      ),
                    _RadarPanel(
                      devices: devices,
                      selectedDevice: selected,
                      isScanning: ctrl.isScanning.value,
                      now: now,
                      onSelectDevice: (d) => ctrl.selectDevice(d.id),
                    ),
                    if (selected != null) ...[
                      const SizedBox(height: 12),
                      LockedTargetHud(
                        device: selected,
                        now: now,
                        directGattTracking: ctrl.directGattTracking.value,
                        isBusyAction: ctrl.isBusyAction.value,
                        onUnlock: () => ctrl.selectDevice(null),
                        onVibrate: ctrl.triggerBandVibration,
                        onToggleGatt: ctrl.toggleDirectGattTracking,
                      ),
                    ],
                    const SizedBox(height: 14),
                    _ScannerControlsBar(
                      onlyXiaomi: ctrl.onlyXiaomi.value,
                      xiaomiCount: ctrl.xiaomiDetectedCount,
                      totalCount: ctrl.totalDiscoveredCount,
                      searchController: _searchController,
                      onOnlyXiaomiChanged: ctrl.setOnlyXiaomi,
                      onSearchChanged: ctrl.setSearchQuery,
                      onManualMacPressed:
                          () => showManualMacDialog(
                            context: context,
                            onSubmit:
                                (mac, label) => ctrl.addManualMac(
                                  mac,
                                  customName: label,
                                ),
                          ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
            if (devices.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 28,
                  ),
                  child: Column(
                    children: [
                      Icon(
                        ctrl.onlyXiaomi.value
                            ? Icons.watch_off_outlined
                            : Icons.bluetooth_searching,
                        size: 40,
                        color: Colors.white38,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        ctrl.onlyXiaomi.value
                            ? TranslationKeys.emptyXiaomiOnly.tr
                            : TranslationKeys.emptyAllDevices.tr,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                sliver: SliverList.separated(
                  itemCount: devices.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final device = devices[index];
                    return DiscoveredDeviceTile(
                      device: device,
                      now: now,
                      isSelected: device.id == selected?.id,
                      onTap: () => ctrl.selectDevice(device.id),
                    );
                  },
                ),
              ),
          ],
        );
      }),
    );
  }
}

class _RadarPanel extends StatelessWidget {
  final List<BandSignal> devices;
  final BandSignal? selectedDevice;
  final bool isScanning;
  final DateTime now;
  final ValueChanged<BandSignal> onSelectDevice;

  const _RadarPanel({
    required this.devices,
    required this.selectedDevice,
    required this.isScanning,
    required this.now,
    required this.onSelectDevice,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final radarSize = math.min(
      screenWidth - 48,
      selectedDevice != null ? 250.0 : 285.0,
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF08131E),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF173247)),
      ),
      child: Column(
        children: [
          SizedBox(
            height: radarSize,
            child: RadarScopeView(
              devices: devices,
              selectedDevice: selectedDevice,
              isScanning: isScanning,
              now: now,
              onSelectDevice: onSelectDevice,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            selectedDevice == null
                ? TranslationKeys.radarHintOverview.tr
                : TranslationKeys.radarHintLocked.tr,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              color: Colors.white.withValues(alpha: 0.62),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerControlsBar extends StatelessWidget {
  final bool onlyXiaomi;
  final int xiaomiCount;
  final int totalCount;
  final TextEditingController searchController;
  final ValueChanged<bool> onOnlyXiaomiChanged;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onManualMacPressed;

  const _ScannerControlsBar({
    required this.onlyXiaomi,
    required this.xiaomiCount,
    required this.totalCount,
    required this.searchController,
    required this.onOnlyXiaomiChanged,
    required this.onSearchChanged,
    required this.onManualMacPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ChoiceChip(
              label: Text(
                TranslationKeys.filterXiaomiOnly.trParams({
                  'count': '$xiaomiCount',
                }),
              ),
              selected: onlyXiaomi,
              onSelected: (_) => onOnlyXiaomiChanged(true),
            ),
            ChoiceChip(
              label: Text(
                TranslationKeys.filterAllBle.trParams({'count': '$totalCount'}),
              ),
              selected: !onlyXiaomi,
              onSelected: (_) => onOnlyXiaomiChanged(false),
            ),
            ActionChip(
              avatar: const Icon(Icons.add, size: 16),
              label: Text(TranslationKeys.filterManualMac.tr),
              onPressed: onManualMacPressed,
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: searchController,
          onChanged: onSearchChanged,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: const Color(0xFF0A1722),
            prefixIcon: const Icon(Icons.search, size: 19),
            suffixIcon:
                searchController.text.isNotEmpty
                    ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        searchController.clear();
                        onSearchChanged('');
                      },
                    )
                    : null,
            hintText: TranslationKeys.searchHint.tr,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF1A3347)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF1A3347)),
            ),
          ),
        ),
      ],
    );
  }
}
