import 'package:sqflite/sqflite.dart';

import '../model/measurement.dart';
import '../model/weather.dart';

/// Vlastná história teplôt (časť 5) v SQLite.
///
/// Je to časový rad, nad ktorým treba dotazy „posledných 7 dní pre mesto X“
/// a počty – preto databáza, nie súbor ani `shared_preferences`.
class MeasurementRepository {
  MeasurementRepository(this._db);

  final Database _db;

  static const _table = 'measurements';

  /// Dlhšie ako mesiac sa história nedrží, aby databáza nerástla donekonečna.
  static const retention = Duration(days: 30);

  /// Zapíše aktuálne počasie ako meranie. To isté meranie (rovnaký čas zo
  /// servera) sa druhýkrát nezapíše.
  Future<void> record(int cityId, CurrentWeather current) async {
    final now = DateTime.now();
    await _db.insert(_table, {
      'city_id': cityId,
      'time': current.time.toIso8601String(),
      'temperature': current.temperature,
      'weather_code': current.weatherCode,
      'recorded_at': now.millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    await _db.delete(
      _table,
      where: 'recorded_at < ?',
      whereArgs: [now.subtract(retention).millisecondsSinceEpoch],
    );
  }

  /// Merania mesta za posledných [days] dní, od najstaršieho.
  Future<List<Measurement>> forCity(int cityId, {int days = 7}) async {
    final since = DateTime.now().subtract(Duration(days: days));
    final rows = await _db.query(
      _table,
      where: 'city_id = ? AND recorded_at >= ?',
      whereArgs: [cityId, since.millisecondsSinceEpoch],
      orderBy: 'time',
    );
    return rows
        .map(
          (row) => Measurement(
            time: DateTime.parse(row['time'] as String),
            temperature: (row['temperature'] as num).toDouble(),
            weatherCode: row['weather_code'] as int,
          ),
        )
        .toList();
  }

  Future<int> countAll() async {
    final result = await _db.rawQuery('SELECT COUNT(*) AS n FROM $_table');
    return result.first['n'] as int;
  }

  Future<void> deleteForCity(int cityId) =>
      _db.delete(_table, where: 'city_id = ?', whereArgs: [cityId]);

  Future<void> deleteAll() => _db.delete(_table);
}
