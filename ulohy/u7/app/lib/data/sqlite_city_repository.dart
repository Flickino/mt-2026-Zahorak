import 'package:sqflite/sqflite.dart';

import '../model/city.dart';
import 'city_repository.dart';

/// Mestá v SQLite – prežijú reštart appky.
class SqliteCityRepository implements CityRepository {
  SqliteCityRepository(this._db);

  final Database _db;

  static const _table = 'cities';

  @override
  Future<List<City>> getAll() async {
    final rows = await _db.query(_table, orderBy: 'position');
    return rows.map(_fromRow).toList();
  }

  @override
  Future<void> add(City city) async {
    // Nové mesto ide na koniec zoznamu.
    final result = await _db.rawQuery(
      'SELECT COALESCE(MAX(position) + 1, 0) AS next FROM $_table',
    );
    final position = result.first['next'] as int;
    await _db.insert(
      _table,
      _toRow(city, position),
      // To isté mesto druhýkrát nepridá (rovnaké `id`).
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  @override
  Future<void> remove(int cityId) =>
      _db.delete(_table, where: 'id = ?', whereArgs: [cityId]);

  @override
  Future<void> saveOrder(List<int> cityIds) async {
    // Všetky zmeny naraz v jednej transakcii – buď sa uloží celé poradie,
    // alebo nič.
    await _db.transaction((txn) async {
      final batch = txn.batch();
      for (var i = 0; i < cityIds.length; i++) {
        batch.update(
          _table,
          {'position': i},
          where: 'id = ?',
          whereArgs: [cityIds[i]],
        );
      }
      await batch.commit(noResult: true);
    });
  }

  static Map<String, Object?> _toRow(City city, int position) => {
        'id': city.id,
        'name': city.name,
        'admin1': city.admin1,
        'country': city.country,
        'latitude': city.latitude,
        'longitude': city.longitude,
        'position': position,
      };

  static City _fromRow(Map<String, Object?> row) => City(
        id: row['id'] as int,
        name: row['name'] as String,
        admin1: row['admin1'] as String?,
        country: row['country'] as String?,
        latitude: (row['latitude'] as num).toDouble(),
        longitude: (row['longitude'] as num).toDouble(),
      );
}
