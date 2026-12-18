import 'package:flutter/widgets.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/wanderer_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const mapboxToken = String.fromEnvironment('ACCESS_TOKEN');
  MapboxOptions.setAccessToken(mapboxToken);
  final preferences = await SharedPreferences.getInstance();
  runApp(WandererApp(preferences: preferences));
}
