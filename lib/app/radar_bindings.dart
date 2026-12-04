import 'package:get/get.dart';

import '../band_radar/state/band_radar_controller.dart';
import '../bluetooth/domain/ble_gateway.dart';
import '../bluetooth/infrastructure/flutter_blue_plus_gateway.dart';

/// Dependency injection bindings for the Mi Band Radar application.
class RadarBindings extends Bindings {
  final BleGateway? gatewayOverride;
  final DateTime Function()? clockOverride;

  RadarBindings({this.gatewayOverride, this.clockOverride});

  @override
  void dependencies() {
    Get.lazyPut<BleGateway>(
      () => gatewayOverride ?? FlutterBluePlusGateway(),
    );
    Get.put<BandRadarController>(
      BandRadarController(
        gateway: Get.find<BleGateway>(),
        clock: clockOverride,
      ),
    );
  }
}
