import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// SQLite databáza appky – na telefóne súbor, vo webovom náhľade IndexedDB.
class AppDatabase {
  static const _fileName = 'stc.db';
  static const _version = 1;

  /// [factory] a [path] sa zadávajú iba v testoch (databáza v pamäti).
  static Future<Database> open({DatabaseFactory? factory, String? path}) async {
    factory ??= kIsWeb ? databaseFactoryFfiWebNoWebWorker : databaseFactory;
    path ??= kIsWeb
        ? _fileName
        : p.join(await factory.getDatabasesPath(), _fileName);
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(version: _version, onCreate: _onCreate),
    );
  }

  static Future<void> _onCreate(Database db, int version) async {
    // Chyby formy sú JSON mapa {chyba: počet} – vždy sa čítajú spolu
    // s tréningom, samostatnú tabuľku zatiaľ netreba.
    await db.execute('''
      CREATE TABLE workouts (
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        started_at     INTEGER NOT NULL,
        duration_ms    INTEGER NOT NULL,
        target_reps    INTEGER NOT NULL,
        completed_reps INTEGER NOT NULL,
        issues         TEXT    NOT NULL
      )
    ''');
  }
}
