import 'package:flutter/material.dart';

import 'api/open_meteo_api.dart';
import 'data/city_repository.dart';
import 'state/weather_controller.dart';
import 'ui/cities_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = WeatherController(
    api: OpenMeteoApi(),
    cities: InMemoryCityRepository(),
  )..start();
  runApp(PocasieApp(controller: controller));
}

class PocasieApp extends StatelessWidget {
  const PocasieApp({super.key, required this.controller});

  final WeatherController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Počasie',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.blue),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.blue,
        brightness: Brightness.dark,
      ),
      home: CitiesScreen(controller: controller),
    );
  }
}
