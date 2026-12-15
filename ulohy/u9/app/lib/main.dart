import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/parking_store.dart';
import 'location/location_service.dart';
import 'location/simulated_location_service.dart';
import 'state/parking_controller.dart';
import 'ui/home_screen.dart';

/// `flutter run --dart-define=SIMULACIA=true` – mapa ide po simulovanej trase.
const simulation = bool.fromEnvironment('SIMULACIA');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  late final ParkingController controller;
  const real = GeolocatorLocationService();
  final location = simulation
      ? SimulatedLocationService(
          real,
          target: () {
            final p = controller.parking;
            return p == null ? null : LatLng(p.latitude, p.longitude);
          },
        )
      : real;
  controller = ParkingController(
    store: ParkingStore(prefs),
    location: location,
  );
  // Nečakáme – kým sa načíta uložené parkovanie, ukáže sa indikátor.
  controller.init();
  runApp(ZaparkovalApp(controller: controller));
}

class ZaparkovalApp extends StatelessWidget {
  const ZaparkovalApp({super.key, required this.controller});

  final ParkingController controller;

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness b) => ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.indigo,
        brightness: b,
      ),
    );
    return MaterialApp(
      title: 'Zaparkoval som tu',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      home: HomeScreen(controller: controller, simulated: simulation),
    );
  }
}
