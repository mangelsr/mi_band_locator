import 'dart:async';

import 'package:flutter_blue_plus_platform_interface/flutter_blue_plus_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler_platform_interface/permission_handler_platform_interface.dart';

import 'package:mi_band_locator/bluetooth/domain/ble_models.dart';
import 'package:mi_band_locator/bluetooth/infrastructure/flutter_blue_plus_gateway.dart';

final class FakeFlutterBluePlusPlatform extends FlutterBluePlusPlatform {
  final adapterStateController =
      StreamController<BmBluetoothAdapterState>.broadcast();
  final scanResponseController = StreamController<BmScanResponse>.broadcast();
  final connectionStateController =
      StreamController<BmConnectionStateResponse>.broadcast();
  final discoveredServicesController =
      StreamController<BmDiscoverServicesResult>.broadcast();
  final readRssiController = StreamController<BmReadRssiResult>.broadcast();
  final charWrittenController =
      StreamController<BmCharacteristicData>.broadcast();
  final turnOnController = StreamController<BmTurnOnResponse>.broadcast();

  bool supported = true;
  bool turnOnCalled = false;
  bool startScanCalled = false;
  bool stopScanCalled = false;
  bool bondedThrows = false;
  bool systemThrows = false;
  List<BmBluetoothDevice> bondedDevices = [];
  List<BmBluetoothDevice> systemDevices = [];
  List<BmBluetoothService> servicesToDiscover = [];
  int rssiToReturn = -61;
  List<BmScanAdvertisement> scanAds = [];
  final List<List<int>> writtenPayloads = [];

  void reset() {
    supported = true;
    turnOnCalled = false;
    startScanCalled = false;
    stopScanCalled = false;
    bondedThrows = false;
    systemThrows = false;
    bondedDevices = [];
    systemDevices = [];
    servicesToDiscover = [];
    rssiToReturn = -61;
    scanAds = [];
    writtenPayloads.clear();
  }

  @override
  Stream<BmBluetoothAdapterState> get onAdapterStateChanged =>
      adapterStateController.stream;

  @override
  Stream<BmScanResponse> get onScanResponse => scanResponseController.stream;

  @override
  Stream<BmConnectionStateResponse> get onConnectionStateChanged =>
      connectionStateController.stream;

  @override
  Stream<BmDiscoverServicesResult> get onDiscoveredServices =>
      discoveredServicesController.stream;

  @override
  Stream<BmReadRssiResult> get onReadRssi => readRssiController.stream;

  @override
  Stream<BmCharacteristicData> get onCharacteristicWritten =>
      charWrittenController.stream;

  @override
  Stream<BmTurnOnResponse> get onTurnOnResponse => turnOnController.stream;

  @override
  Future<bool> setLogLevel(BmSetLogLevelRequest request) async => true;

  @override
  Future<bool> isSupported(BmIsSupportedRequest request) async => supported;

  @override
  Future<BmBluetoothAdapterState> getAdapterState(
    BmBluetoothAdapterStateRequest request,
  ) async {
    return BmBluetoothAdapterState(adapterState: BmAdapterStateEnum.unknown);
  }

  @override
  Future<bool> turnOn(BmTurnOnRequest request) async {
    turnOnCalled = true;
    Future.microtask(() {
      turnOnController.add(BmTurnOnResponse(userAccepted: true));
      adapterStateController.add(
        BmBluetoothAdapterState(adapterState: BmAdapterStateEnum.on),
      );
    });
    return true;
  }

  @override
  Future<BmDevicesList> getBondedDevices(BmBondedDevicesRequest request) async {
    if (bondedThrows) throw Exception('No BLUETOOTH_CONNECT');
    return BmDevicesList(devices: bondedDevices);
  }

  @override
  Future<BmDevicesList> getSystemDevices(BmSystemDevicesRequest request) async {
    if (systemThrows) throw Exception('System error');
    return BmDevicesList(devices: systemDevices);
  }

  @override
  Future<bool> startScan(BmScanSettings request) async {
    startScanCalled = true;
    if (scanAds.isNotEmpty) {
      Future.microtask(() {
        scanResponseController.add(
          BmScanResponse(
            advertisements: scanAds,
            success: true,
            errorCode: 0,
            errorString: '',
          ),
        );
      });
    }
    return true;
  }

  @override
  Future<bool> stopScan(BmStopScanRequest request) async {
    stopScanCalled = true;
    return true;
  }

  @override
  Future<bool> connect(BmConnectRequest request) async {
    Future.microtask(() {
      connectionStateController.add(
        BmConnectionStateResponse(
          remoteId: request.remoteId,
          connectionState: BmConnectionStateEnum.connected,
          disconnectReasonCode: null,
          disconnectReasonString: null,
        ),
      );
    });
    return true;
  }

  @override
  Future<bool> disconnect(BmDisconnectRequest request) async {
    Future.microtask(() {
      connectionStateController.add(
        BmConnectionStateResponse(
          remoteId: request.remoteId,
          connectionState: BmConnectionStateEnum.disconnected,
          disconnectReasonCode: null,
          disconnectReasonString: null,
        ),
      );
    });
    return true;
  }

  @override
  Future<bool> discoverServices(BmDiscoverServicesRequest request) async {
    Future.microtask(() {
      discoveredServicesController.add(
        BmDiscoverServicesResult(
          remoteId: request.remoteId,
          services: servicesToDiscover,
          success: true,
          errorCode: 0,
          errorString: '',
        ),
      );
    });
    return true;
  }

  @override
  Future<bool> readRssi(BmReadRssiRequest request) async {
    Future.microtask(() {
      readRssiController.add(
        BmReadRssiResult(
          remoteId: request.remoteId,
          rssi: rssiToReturn,
          success: true,
          errorCode: 0,
          errorString: '',
        ),
      );
    });
    return true;
  }

  @override
  Future<bool> writeCharacteristic(BmWriteCharacteristicRequest request) async {
    writtenPayloads.add(request.value);
    Future.microtask(() {
      charWrittenController.add(
        BmCharacteristicData(
          remoteId: request.remoteId,
          primaryServiceUuid: request.primaryServiceUuid,
          serviceUuid: request.serviceUuid,
          characteristicUuid: request.characteristicUuid,
          instanceId: request.instanceId,
          value: request.value,
          success: true,
          errorCode: 0,
          errorString: '',
        ),
      );
    });
    return true;
  }

  Future<void> dispose() async {
    await adapterStateController.close();
    await scanResponseController.close();
    await connectionStateController.close();
    await discoveredServicesController.close();
    await readRssiController.close();
    await charWrittenController.close();
    await turnOnController.close();
  }
}

class FakePermissionHandlerPlatform extends PermissionHandlerPlatform {
  Map<Permission, PermissionStatus> statusResponses = {};
  Map<Permission, PermissionStatus> requestResponses = {};
  bool openSettingsCalled = false;

  @override
  Future<PermissionStatus> checkPermissionStatus(Permission permission) async {
    return statusResponses[permission] ?? PermissionStatus.granted;
  }

  @override
  Future<Map<Permission, PermissionStatus>> requestPermissions(
    List<Permission> permissions,
  ) async {
    return {
      for (final p in permissions)
        p: requestResponses[p] ?? PermissionStatus.granted,
    };
  }

  @override
  Future<bool> openAppSettings() async {
    openSettingsCalled = true;
    return true;
  }
}

BmBluetoothService _makeService({
  required DeviceIdentifier remoteId,
  required String serviceUuid,
  required String charUuid,
  bool writeWithoutResponse = false,
}) {
  return BmBluetoothService(
    remoteId: remoteId,
    primaryServiceUuid: null,
    serviceUuid: Guid(serviceUuid),
    characteristics: [
      BmBluetoothCharacteristic(
        remoteId: remoteId,
        primaryServiceUuid: null,
        serviceUuid: Guid(serviceUuid),
        characteristicUuid: Guid(charUuid),
        instanceId: 0,
        descriptors: const [],
        properties: BmCharacteristicProperties(
          broadcast: false,
          read: false,
          writeWithoutResponse: writeWithoutResponse,
          write: !writeWithoutResponse,
          notify: false,
          indicate: false,
          authenticatedSignedWrites: false,
          extendedProperties: false,
          notifyEncryptionRequired: false,
          indicateEncryptionRequired: false,
        ),
      ),
    ],
  );
}

void main() {
  late FakeFlutterBluePlusPlatform fbpPlatform;
  late FakePermissionHandlerPlatform permPlatform;

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    fbpPlatform = FakeFlutterBluePlusPlatform();
    FlutterBluePlusPlatform.instance = fbpPlatform;
  });

  setUp(() {
    fbpPlatform.reset();
    permPlatform = FakePermissionHandlerPlatform();
    PermissionHandlerPlatform.instance = permPlatform;
  });

  tearDownAll(() async {
    await fbpPlatform.dispose();
  });

  test('streams map adapter states, scanning state, and scan packets', () async {
    final gateway = FlutterBluePlusGateway(
      isAndroidOverride: () => true,
      isLinuxOverride: () => false,
    );

    final adapterFuture = gateway.adapterStatusStream.take(6).toList();
    await Future<void>.delayed(Duration.zero);
    fbpPlatform.adapterStateController.add(
      BmBluetoothAdapterState(adapterState: BmAdapterStateEnum.on),
    );
    fbpPlatform.adapterStateController.add(
      BmBluetoothAdapterState(adapterState: BmAdapterStateEnum.off),
    );
    fbpPlatform.adapterStateController.add(
      BmBluetoothAdapterState(adapterState: BmAdapterStateEnum.turningOn),
    );
    fbpPlatform.adapterStateController.add(
      BmBluetoothAdapterState(adapterState: BmAdapterStateEnum.unauthorized),
    );
    fbpPlatform.adapterStateController.add(
      BmBluetoothAdapterState(adapterState: BmAdapterStateEnum.unavailable),
    );

    final adapterStates = await adapterFuture;
    expect(adapterStates, [
      BleAdapterStatus.unknown,
      BleAdapterStatus.on,
      BleAdapterStatus.off,
      BleAdapterStatus.off,
      BleAdapterStatus.unauthorized,
      BleAdapterStatus.unsupported,
    ]);

    expect(await gateway.isSupported(), isTrue);
    expect(gateway.isScanningStream, emits(false));

    fbpPlatform.scanAds = [
      BmScanAdvertisement(
        remoteId: const DeviceIdentifier('c4:7c:8d:11:22:33'),
        platformName: 'Platform Band',
        advName: 'Xiaomi Smart Band 8',
        connectable: true,
        txPowerLevel: -59,
        appearance: null,
        manufacturerData: const {
          0x0157: [1, 2],
        },
        serviceData: const {},
        serviceUuids: [Guid('fee0')],
        rssi: -54,
      ),
      BmScanAdvertisement(
        remoteId: const DeviceIdentifier('aa:bb:cc:dd:ee:ff'),
        platformName: 'Fallback Name',
        advName: '',
        connectable: false,
        txPowerLevel: null,
        appearance: null,
        manufacturerData: const {},
        serviceData: const {},
        serviceUuids: const [],
        rssi: -77,
      ),
    ];

    final packetsFuture =
        gateway.scanPacketsStream.firstWhere((list) => list.isNotEmpty);
    await gateway.startScan();
    expect(fbpPlatform.startScanCalled, isTrue);

    final packets = await packetsFuture;
    expect(packets.length, 2);
    expect(packets[0].id, 'C4:7C:8D:11:22:33');
    expect(packets[0].name, 'Xiaomi Smart Band 8');
    expect(packets[0].manufacturerIds, [0x0157]);
    expect(packets[1].name, 'Fallback Name');

    await gateway.stopScan();
    expect(fbpPlatform.stopScanCalled, isTrue);

    await gateway.turnOnBluetooth();
    expect(fbpPlatform.turnOnCalled, isTrue);
  });

  test('ensurePermissions covers non-Android, granted, denied, permanentlyDenied, and location', () async {
    final desktopGateway = FlutterBluePlusGateway(
      isAndroidOverride: () => false,
      isLinuxOverride: () => true,
    );
    expect(
      await desktopGateway.ensurePermissions(),
      BlePermissionState.granted,
    );

    final androidGateway = FlutterBluePlusGateway(
      isAndroidOverride: () => true,
      isLinuxOverride: () => false,
    );

    // 1. Permanently denied scan
    permPlatform.requestResponses = {
      Permission.bluetoothScan: PermissionStatus.permanentlyDenied,
      Permission.bluetoothConnect: PermissionStatus.granted,
    };
    expect(
      await androidGateway.ensurePermissions(),
      BlePermissionState.permanentlyDenied,
    );

    // 2. Denied connect
    permPlatform.requestResponses = {
      Permission.bluetoothScan: PermissionStatus.granted,
      Permission.bluetoothConnect: PermissionStatus.denied,
    };
    expect(await androidGateway.ensurePermissions(), BlePermissionState.denied);

    // 3. Location permanently denied on request
    permPlatform.requestResponses = {
      Permission.bluetoothScan: PermissionStatus.granted,
      Permission.bluetoothConnect: PermissionStatus.granted,
      Permission.locationWhenInUse: PermissionStatus.permanentlyDenied,
    };
    permPlatform.statusResponses = {
      Permission.locationWhenInUse: PermissionStatus.denied,
    };
    expect(
      await androidGateway.ensurePermissions(),
      BlePermissionState.permanentlyDenied,
    );

    // 4. All granted
    permPlatform.statusResponses = {
      Permission.locationWhenInUse: PermissionStatus.granted,
    };
    expect(
      await androidGateway.ensurePermissions(),
      BlePermissionState.granted,
    );

    await androidGateway.openSettings();
    expect(permPlatform.openSettingsCalled, isTrue);
  });

  test('getKnownDevices merges bonded & system devices and tolerates platform errors', () async {
    final gateway = FlutterBluePlusGateway(
      isAndroidOverride: () => false,
      isLinuxOverride: () => true,
    );

    fbpPlatform.bondedDevices = [
      BmBluetoothDevice(
        remoteId: const DeviceIdentifier('aa:11:22:33:44:55'),
        platformName: 'Mi Band 6',
      ),
    ];
    fbpPlatform.systemDevices = [
      BmBluetoothDevice(
        remoteId: const DeviceIdentifier('aa:11:22:33:44:55'),
        platformName: '',
      ),
      BmBluetoothDevice(
        remoteId: const DeviceIdentifier('bb:11:22:33:44:66'),
        platformName: 'System Watch',
      ),
    ];

    final known = await gateway.getKnownDevices();
    expect(known.length, 2);
    expect(known[0].id, 'AA:11:22:33:44:55');
    expect(known[0].name, 'Mi Band 6');
    expect(known[0].isBonded, isTrue);
    expect(known[0].isConnected, isTrue);
    expect(known[1].id, 'BB:11:22:33:44:66');
    expect(known[1].isBonded, isFalse);

    // Errors are swallowed gracefully
    fbpPlatform.bondedThrows = true;
    fbpPlatform.systemThrows = true;
    expect(await gateway.getKnownDevices(), isEmpty);
  });

  test('connect, readRssi, disconnect, and triggerVibrationAlert cover 1802, 1811, and unsupported', () async {
    final gateway = FlutterBluePlusGateway(
      isAndroidOverride: () => false,
      isLinuxOverride: () => true,
    );

    const id1 = '00:11:22:33:44:01';
    const remote1 = DeviceIdentifier(id1);

    // Not connected -> readRssi returns null
    expect(await gateway.readRssi(id1), isNull);

    await gateway.connect(id1);
    expect(await gateway.readRssi(id1), -61);
    await gateway.disconnect(id1);

    // 1. Immediate Alert Service (0x1802 -> 0x2A06)
    fbpPlatform.servicesToDiscover = [
      _makeService(
        remoteId: remote1,
        serviceUuid: '1802',
        charUuid: '2a06',
        writeWithoutResponse: true,
      ),
    ];
    expect(
      await gateway.triggerVibrationAlert(id1),
      BleVibrationOutcome.immediateAlertSent,
    );
    expect(fbpPlatform.writtenPayloads.last, const [0x02]);
    await gateway.disconnect(id1);

    // 2. Alert Notification Service (0x1811 -> 0x2A46)
    const id2 = '00:11:22:33:44:02';
    fbpPlatform.servicesToDiscover = [
      _makeService(
        remoteId: const DeviceIdentifier(id2),
        serviceUuid: '00001811-0000-1000-8000-00805f9b34fb',
        charUuid: '00002a46-0000-1000-8000-00805f9b34fb',
      ),
    ];
    expect(
      await gateway.triggerVibrationAlert(id2),
      BleVibrationOutcome.alertNotificationSent,
    );
    await gateway.disconnect(id2);

    // 3. Unsupported band (no 1802/1811)
    const id3 = '00:11:22:33:44:03';
    fbpPlatform.servicesToDiscover = [
      _makeService(
        remoteId: const DeviceIdentifier(id3),
        serviceUuid: '180a',
        charUuid: '2a29',
      ),
    ];
    expect(
      await gateway.triggerVibrationAlert(id3),
      BleVibrationOutcome.unsupportedByBand,
    );
    await gateway.disconnect(id3);
  });
}
