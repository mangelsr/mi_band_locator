// GetX 4.7.3 binds MaterialApp/Theme via flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'app/mi_band_radar_app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MiBandRadarApp());
}
