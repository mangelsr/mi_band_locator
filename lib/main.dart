import 'package:material_ui/material_ui.dart';

import 'screens/radar_home_screen.dart';
import 'services/ble_radar_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MiBandRadarApp());
}

class MiBandRadarApp extends StatefulWidget {
  final BleRadarController? controller;

  const MiBandRadarApp({super.key, this.controller});

  @override
  State<MiBandRadarApp> createState() => _MiBandRadarAppState();
}

class _MiBandRadarAppState extends State<MiBandRadarApp> {
  late final BleRadarController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? BleRadarController();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF00FFB2),
      brightness: Brightness.dark,
    );

    return MaterialApp(
      title: 'Mi Band Radar',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: baseScheme.copyWith(
          primary: const Color(0xFF00FFB2),
          surface: const Color(0xFF08131E),
        ),
        scaffoldBackgroundColor: const Color(0xFF050B11),
      ),
      home: RadarHomeScreen(controller: _controller),
    );
  }
}
