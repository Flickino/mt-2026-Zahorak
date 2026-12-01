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
  static const _version = 1;

  static Future<Database> open() async {
    // Bez web workera – Chrome na Androide nepodporuje SharedWorker.
    final factory = kIsWeb ? databaseFactoryFfiWebNoWebWorker : databaseFactory;
    final path = kIsWeb
        ? _fileName
        : p.join(await factory.getDatabasesPath(), _fileName);

    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _version,
        onCreate: _onCreate,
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
  }
}
