import 'dart:async';
import 'dart:math' as math;

// GetX 4.7.3 binds MaterialApp/Theme via flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:mi_band_locator/app/mi_band_radar_app.dart';
import 'package:mi_band_locator/app/radar_bindings.dart';
import 'package:mi_band_locator/band_radar/presentation/widgets/radar_scope_view.dart';
import 'package:mi_band_locator/band_radar/state/band_radar_controller.dart';
import 'package:mi_band_locator/bluetooth/domain/ble_gateway.dart';
import 'package:mi_band_locator/bluetooth/domain/ble_models.dart';
import 'package:mi_band_locator/localization/radar_translations.dart';

class WidgetFakeBleGateway implements BleGateway {
  final StreamController<BleAdapterStatus> adapterController =
      StreamController<BleAdapterStatus>.broadcast();
  final StreamController<bool> scanningController =
      StreamController<bool>.broadcast();
  final StreamController<List<BleScanPacket>> packetsController =
      StreamController<List<BleScanPacket>>.broadcast();

  BlePermissionState permissionState = BlePermissionState.granted;
  List<BleKnownDevice> knownDevices = const [];
  bool openSettingsCalled = false;
  bool turnOnCalled = false;

  @override
  Stream<BleAdapterStatus> get adapterStatusStream => adapterController.stream;

  @override
  Stream<bool> get isScanningStream => scanningController.stream;

  @override
  Stream<List<BleScanPacket>> get scanPacketsStream => packetsController.stream;

  @override
  Future<bool> isSupported() async => true;

  @override
  Future<BlePermissionState> ensurePermissions() async => permissionState;

  @override
  Future<void> openSettings() async {
    openSettingsCalled = true;
  }

  @override
  Future<void> turnOnBluetooth() async {
    turnOnCalled = true;
    adapterController.add(BleAdapterStatus.on);
  }

  @override
  Future<List<BleKnownDevice>> getKnownDevices() async => knownDevices;

  @override
  Future<void> startScan() async {
    scanningController.add(true);
  }

  @override
  Future<void> stopScan() async {
    scanningController.add(false);
  }

  @override
  Future<void> connect(String deviceId) async {}

  @override
  Future<void> disconnect(String deviceId) async {}

  @override
  Future<int?> readRssi(String deviceId) async => -60;

  @override
  Future<BleVibrationOutcome> triggerVibrationAlert(String deviceId) async =>
      BleVibrationOutcome.immediateAlertSent;

  void dispose() {
    adapterController.close();
    scanningController.close();
    packetsController.close();
  }
}

void main() {
  setUp(() {
    Get.testMode = true;
    Get.reset();
    Get.addTranslations(RadarTranslations().keys);
  });

  tearDown(Get.reset);

  testWidgets('Manual MAC dialog validates, cancels, and locks radar', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final fake = WidgetFakeBleGateway();
    final now = DateTime(2026, 12, 4, 0, 10, 0);

    await tester.pumpWidget(
      MiBandRadarApp(
        initialLocale: const Locale('es', 'ES'),
        initialBinding: RadarBindings(
          gatewayOverride: fake,
          clockOverride: () => now,
        ),
      ),
    );
    await tester.pump();

    await tester.ensureVisible(find.text('MAC manual'));
    await tester.pump();
    await tester.tap(find.text('MAC manual'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Buscar por dirección MAC'), findsOneWidget);

    // Invalid MAC triggers inline validation message
    await tester.tap(find.text('Fijar radar'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Usa formato AA:BB:CC:DD:EE:FF'), findsOneWidget);

    // Cancel closes dialog
    await tester.tap(find.text('Cancelar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Buscar por dirección MAC'), findsNothing);

    // Reopen and submit valid MAC
    await tester.tap(find.text('MAC manual'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.enterText(
      find.widgetWithText(TextField, 'Dirección MAC'),
      'C4:7C:8D:1A:2B:3C',
    );
    await tester.tap(find.text('Fijar radar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Mi Xiaomi Band'), findsWidgets);
    expect(
      find.text('Radar fijado en C4:7C:8D:1A:2B:3C. Camina despacio para captar señal.'),
      findsOneWidget,
    );

    // Dismiss status message banner
    await tester.tap(find.byIcon(Icons.close).first);
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      find.text('Radar fijado en C4:7C:8D:1A:2B:3C. Camina despacio para captar señal.'),
      findsNothing,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    Get.delete<BandRadarController>();
    fake.dispose();
  });

  testWidgets('Search tips sheet opens, displays tips & privacy note, and closes', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final fake = WidgetFakeBleGateway();
    final now = DateTime(2026, 12, 4, 0, 12, 0);

    await tester.pumpWidget(
      MiBandRadarApp(
        initialLocale: const Locale('es', 'ES'),
        initialBinding: RadarBindings(
          gatewayOverride: fake,
          clockOverride: () => now,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.help_outline));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Consejos para encontrar tu Mi Band'), findsOneWidget);
    expect(
      find.text('100% privada: sin anuncios, sin cuentas y sin enviar datos fuera de tu dispositivo.'),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Consejos para encontrar tu Mi Band'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    Get.delete<BandRadarController>();
    fake.dispose();
  });

  testWidgets('Action banners handle Bluetooth OFF and permission states', (
    WidgetTester tester,
  ) async {
    final fake =
        WidgetFakeBleGateway()
          ..permissionState = BlePermissionState.denied;
    final now = DateTime(2026, 12, 4, 0, 15, 0);

    await tester.pumpWidget(
      MiBandRadarApp(
        initialLocale: const Locale('es', 'ES'),
        initialBinding: RadarBindings(
          gatewayOverride: fake,
          clockOverride: () => now,
        ),
      ),
    );
    await tester.pump();

    // Bluetooth off banner
    fake.adapterController.add(BleAdapterStatus.off);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Activar'), findsOneWidget);
    expect(find.text('Conceder'), findsOneWidget);

    await tester.tap(find.text('Activar'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(fake.turnOnCalled, isTrue);

    // Permanently denied banner -> Abrir Ajustes
    fake.permissionState = BlePermissionState.permanentlyDenied;
    await tester.tap(find.text('Conceder'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Abrir Ajustes'), findsOneWidget);

    await tester.tap(find.text('Abrir Ajustes'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(fake.openSettingsCalled, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    Get.delete<BandRadarController>();
    fake.dispose();
  });

  testWidgets('Radar controls, search bar, language menu, radar blip tap, and unlock', (
    WidgetTester tester,
  ) async {
    final fake =
        WidgetFakeBleGateway()
          ..knownDevices = const [
            BleKnownDevice(
              id: 'AA:BB:CC:DD:EE:01',
              name: 'Mi Smart Band 7',
              isBonded: true,
              isConnected: false,
            ),
          ];
    final now = DateTime(2026, 12, 4, 0, 20, 0);

    await tester.pumpWidget(
      MiBandRadarApp(
        initialLocale: const Locale('es', 'ES'),
        initialBinding: RadarBindings(
          gatewayOverride: fake,
          clockOverride: () => now,
        ),
      ),
    );
    await tester.pump();

    fake.adapterController.add(BleAdapterStatus.on);
    fake.packetsController.add([
      BleScanPacket(
        id: 'AA:BB:CC:DD:EE:01',
        name: 'Mi Smart Band 7',
        rssi: -62,
        timestamp: now,
      ),
      BleScanPacket(
        id: '11:22:33:44:55:99',
        name: 'Auriculares',
        rssi: -75,
        timestamp: now,
      ),
    ]);
    await tester.pump(const Duration(milliseconds: 50));

    // Toggle haptics icon
    await tester.tap(find.byIcon(Icons.vibration));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byIcon(Icons.mobile_off), findsOneWidget);

    // Pause and resume scan
    await tester.tap(find.text('Pausar'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Escanear'), findsOneWidget);

    // Tap radar blip directly via RadarScopeView
    final ctrl = Get.find<BandRadarController>();
    final band = ctrl.devices['AA:BB:CC:DD:EE:01']!;
    final scopeFinder = find.byType(RadarScopeView);
    final box = tester.renderObject<RenderBox>(scopeFinder);
    final size = math.min(box.size.width, box.size.height);
    final center = box.localToGlobal(Offset(box.size.width / 2, box.size.height / 2));
    final radius = band.normalizedRadarRadiusAt(now) * ((size / 2) - 18);
    final angle = band.radarAngleRadians;
    final blipGlobal = Offset(
      center.dx + math.cos(angle) * radius,
      center.dy + math.sin(angle) * radius,
    );
    await tester.tapAt(blipGlobal);
    await tester.pump(const Duration(milliseconds: 50));
    expect(ctrl.selectedDeviceId.value, 'AA:BB:CC:DD:EE:01');

    // Unlock target with Soltar
    await tester.ensureVisible(find.text('Soltar'));
    await tester.pump();
    await tester.tap(find.text('Soltar'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(ctrl.selectedDeviceId.value, isNull);

    // Filter Xiaomi only & search bar empty state + clear
    await tester.ensureVisible(find.text('Xiaomi / Mi Band (1)'));
    await tester.pump();
    await tester.tap(find.text('Xiaomi / Mi Band (1)'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Auriculares'), findsNothing);

    await tester.enterText(find.byType(TextField), 'no-existe');
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byIcon(Icons.watch_off_outlined), findsOneWidget);

    await tester.tap(find.byIcon(Icons.clear));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Mi Smart Band 7'), findsOneWidget);

    // Switch language to Portuguese via PopupMenuButton
    await tester.ensureVisible(find.byIcon(Icons.translate));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.translate));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Português'));
    await tester.pumpAndSettle();
    expect(find.text('Radar pausado • Sem anúncios'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    Get.delete<BandRadarController>();
    fake.dispose();
  });
}
