import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/parking_store.dart';
import 'location/location_service.dart';
import 'state/parking_controller.dart';
import 'ui/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final controller = ParkingController(
    store: ParkingStore(prefs),
    location: const GeolocatorLocationService(),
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
      home: HomeScreen(controller: controller),
    );
  }
}
