import 'package:flutter/material.dart';

import 'api/open_meteo_api.dart';
import 'data/app_database.dart';
import 'data/measurement_repository.dart';
import 'data/settings_store.dart';
import 'data/sqlite_city_repository.dart';
import 'data/weather_cache.dart';
import 'state/settings_controller.dart';
import 'state/weather_controller.dart';
import 'ui/cities_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Nastavenia sa načítajú ešte pred prvým snímkom – inak by appka na chvíľu
  // ukázala °C a svetlú tému a potom preskočila na uložené hodnoty.
  final store = SettingsStore();
  final settings = SettingsController(store, await store.load());

  final database = await AppDatabase.open();

  final weather = WeatherController(
    api: OpenMeteoApi(),
    cities: SqliteCityRepository(database),
    cache: WeatherCache(),
    history: MeasurementRepository(database),
    refreshInterval: settings.value.refreshInterval,
  );
  settings.addListener(
    () => weather.refreshInterval = settings.value.refreshInterval,
  );
  weather.start();

  runApp(PocasieApp(settings: settings, weather: weather));
}

class PocasieApp extends StatelessWidget {
  const PocasieApp({super.key, required this.settings, required this.weather});

  final SettingsController settings;
  final WeatherController weather;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => MaterialApp(
        title: 'Počasie',
        debugShowCheckedModeBanner: false,
        themeMode: settings.value.themeMode,
        theme: ThemeData(colorSchemeSeed: Colors.blue),
        darkTheme: ThemeData(
          colorSchemeSeed: Colors.blue,
          brightness: Brightness.dark,
        ),
        home: CitiesScreen(controller: weather, settings: settings),
      ),
    );
  }
}
