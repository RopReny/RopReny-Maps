import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' show MapboxOptions;
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/providers.dart';
import 'features/peta/map/mesin_peta.dart';
import 'features/peta/map/migrasi_peta_lama.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Peta Satelit 3D (Mapbox): token publik dari --dart-define-from-file=mapbox.env.json.
  if (mapboxTersedia && !kIsWeb) MapboxOptions.setAccessToken(tokenMapbox);
  final prefs = await SharedPreferences.getInstance();
  // Sekali saja: buang paket & cache peta lama (MapLibre/OpenStreetMap) yang sudah diganti Mapbox.
  if (mapboxTersedia) await hapusPetaLama(prefs);
  runApp(ProviderScope(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)], child: const RopRenyMapsApp()));
}
