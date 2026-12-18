import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/parking_store.dart';
import 'data/trnava_parking.dart';
import 'device/notification_reminder.dart';
import 'location/location_service.dart';
import 'location/simulated_location_service.dart';
import 'routing/walk_graph_source.dart';
import 'state/parking_controller.dart';
import 'ui/home_screen.dart';

/// `flutter run --dart-define=SIMULACIA=true` – mapa ide po simulovanej trase.
const simulation = bool.fromEnvironment('SIMULACIA');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  late final ParkingController controller;
  final graphs = WalkGraphSource(cacheDir: getApplicationSupportDirectory);
  const real = GeolocatorLocationService();
  final location = simulation
      ? SimulatedLocationService(
          real,
          target: () {
            final p = controller.parking;
            return p == null ? null : LatLng(p.latitude, p.longitude);
          },
          planner: (from, car) async =>
              (await graphs.forCar(car)).route(from, car)?.points,
        )
      : real;
  controller = ParkingController(
    store: ParkingStore(prefs),
    location: location,
    reminder: NotificationTicketReminder(),
  );
  // Nečakáme – kým sa načíta uložené parkovanie, ukáže sa indikátor.
  // Mapu chodníkov okolo auta stiahneme hneď – na mape už bude pripravená.
  controller.init().then((_) {
    final p = controller.parking;
    if (p != null) graphs.prefetch(LatLng(p.latitude, p.longitude));
  });
  runApp(ZaparkovalApp(controller: controller, graphs: graphs));
}

class ZaparkovalApp extends StatelessWidget {
  const ZaparkovalApp({
    super.key,
    required this.controller,
    required this.graphs,
  });

  final ParkingController controller;
  final WalkGraphSource graphs;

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
      home: HomeScreen(
        controller: controller,
        simulated: simulation,
        graphs: graphs,
        city: TrnavaParking(),
      ),
    );
  }
}
