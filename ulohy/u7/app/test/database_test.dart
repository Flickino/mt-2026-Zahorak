import 'package:flutter_test/flutter_test.dart';
import 'package:pocasie/data/app_database.dart';
import 'package:pocasie/data/measurement_repository.dart';
import 'package:pocasie/data/sqlite_city_repository.dart';
import 'package:pocasie/model/city.dart';
import 'package:pocasie/model/weather.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

City city(int id, String name) =>
    City(id: id, name: name, latitude: 48, longitude: 17);

CurrentWeather current(String time, double temperature) => CurrentWeather(
  time: parseCityTime(time),
  temperature: temperature,
  weatherCode: 0,
  isDay: true,
);

void main() {
  sqfliteFfiInit();

  group('aktuálna schéma', () {
    late Database db;

    setUp(() async {
      db = await AppDatabase.open(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
    });

    tearDown(() => db.close());

    test('mestá: poradie, duplicita, odstránenie', () async {
      final repo = SqliteCityRepository(db);
      await repo.add(city(1, 'Trnava'));
      await repo.add(city(2, 'Bratislava'));
      await repo.add(city(3, 'Nitra'));
      await repo.add(city(1, 'Trnava')); // druhýkrát sa nepridá

      await repo.saveOrder([3, 1, 2]);
      await repo.remove(1);
      await repo.add(city(4, 'Žilina')); // ide na koniec

      final names = (await repo.getAll()).map((c) => c.name);
      expect(names, ['Nitra', 'Bratislava', 'Žilina']);
    });

    test('história: rovnaké meranie sa uloží iba raz', () async {
      final history = MeasurementRepository(db);
      await history.record(1, current('2026-12-01T13:00', -1));
      await history.record(1, current('2026-12-01T13:00', -1));
      await history.record(1, current('2026-12-01T13:15', -0.5));
      await history.record(2, current('2026-12-01T13:15', 3));

      final trnava = await history.forCity(1);
      expect(trnava.map((m) => m.temperature), [-1, -0.5]);
      expect(await history.countAll(), 3);

      await history.deleteForCity(1);
      expect(await history.countAll(), 1);
    });
  });

  test('migrácia z verzie 1 zachová mestá a pridá históriu', () async {
    final old = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) => db.execute('''
          CREATE TABLE cities (id INTEGER PRIMARY KEY, name TEXT NOT NULL,
            admin1 TEXT, country TEXT, latitude REAL NOT NULL,
            longitude REAL NOT NULL, position INTEGER NOT NULL)
        '''),
      ),
    );
    await SqliteCityRepository(old).add(city(1, 'Trnava'));

    await AppDatabase.onUpgrade(old, 1, 2);

    expect((await SqliteCityRepository(old).getAll()).single.name, 'Trnava');
    await MeasurementRepository(old).record(1, current('2026-12-01T13:00', -1));
    expect(await MeasurementRepository(old).countAll(), 1);
    await old.close();
  });
}
