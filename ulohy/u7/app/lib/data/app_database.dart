import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Otvorenie SQLite databázy a jej schéma.
///
/// Na mobile ide o súbor v priečinku appky (plugin `sqflite`). Vo webovom
/// náhľade beží SQLite ako WebAssembly a dáta sú v IndexedDB prehliadača –
/// zvyšok kódu je rovnaký.
class AppDatabase {
  static const _fileName = 'pocasie.db';

  /// 1 – mestá (časť 3), 2 – história meraní (časť 5).
  static const _version = 2;

  /// [factory] a [path] sa zadávajú iba v testoch (databáza v pamäti).
  static Future<Database> open({DatabaseFactory? factory, String? path}) async {
    // Bez web workera – Chrome na Androide nepodporuje SharedWorker.
    factory ??= kIsWeb ? databaseFactoryFfiWebNoWebWorker : databaseFactory;
    path ??= kIsWeb
        ? _fileName
        : p.join(await factory.getDatabasesPath(), _fileName);

    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _version,
        onCreate: _onCreate,
        onUpgrade: onUpgrade,
      ),
    );
  }

  static Future<void> _onCreate(Database db, int version) async {
    // `id` je identifikátor mesta z geocoding API → to isté mesto sa nedá
    // pridať dvakrát. `position` drží poradie, ktoré si nastavil používateľ.
    await db.execute('''
      CREATE TABLE cities (
        id        INTEGER PRIMARY KEY,
        name      TEXT    NOT NULL,
        admin1    TEXT,
        country   TEXT,
        latitude  REAL    NOT NULL,
        longitude REAL    NOT NULL,
        position  INTEGER NOT NULL
      )
    ''');
    await _createMeasurements(db);
  }

  /// Kto mal appku z časti 3, má databázu verzie 1 – jeho mestá ostanú
  /// a pribudne iba nová tabuľka.
  @visibleForTesting
  static Future<void> onUpgrade(Database db, int from, int to) async {
    if (from < 2) await _createMeasurements(db);
  }

  static Future<void> _createMeasurements(Database db) async {
    // Bez cudzieho kľúča s ON DELETE CASCADE: história mesta ostane, aj keď
    // ho používateľ odstráni (a vráti sa, keď si ho pridá znova). Zmazať sa
    // dá ručne v detaile mesta alebo v nastaveniach.
    //
    // Primárny kľúč (mesto, čas) – Open-Meteo mení dáta raz za 15 min, takže
    // viac obnov v tom istom intervale uloží iba jedno meranie.
    await db.execute('''
      CREATE TABLE measurements (
        city_id      INTEGER NOT NULL,
        time         TEXT    NOT NULL,
        temperature  REAL    NOT NULL,
        weather_code INTEGER NOT NULL,
        recorded_at  INTEGER NOT NULL,
        PRIMARY KEY (city_id, time)
      )
    ''');
  }
}
