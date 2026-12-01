import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'weather_cache.dart';

WeatherCache createWeatherCache() => FileWeatherCache();

/// Cache v **JSON súboroch** – jeden súbor na mesto (`weather_cache/<id>.json`).
///
/// Súbor sa vždy prepíše celý a nikdy sa v ňom nehľadá, takže databáza by
/// tu nič nepridala.
class FileWeatherCache implements WeatherCache {
  Directory? _directory;

  Future<Directory> _dir() async {
    if (_directory != null) return _directory!;
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'weather_cache'));
    await dir.create(recursive: true);
    return _directory = dir;
  }

  Future<File> _file(int cityId) async =>
      File(p.join((await _dir()).path, '$cityId.json'));

  @override
  Future<CachedForecast?> read(int cityId) async {
    final file = await _file(cityId);
    if (!await file.exists()) return null;
    try {
      final json = jsonDecode(await file.readAsString());
      return CachedForecast.fromJson(json as Map<String, dynamic>);
    } catch (_) {
      // Poškodený súbor – radšej ho zahodiť, ďalšia obnova vytvorí nový.
      await file.delete();
      return null;
    }
  }

  @override
  Future<void> write(int cityId, CachedForecast forecast) async {
    final file = await _file(cityId);
    // Najprv dočasný súbor, potom premenovanie: ak appku systém zabije
    // uprostred zápisu, ostane celý starý súbor, nie polovica nového.
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(jsonEncode(forecast.toJson()), flush: true);
    await temp.rename(file.path);
  }

  @override
  Future<void> delete(int cityId) async {
    final file = await _file(cityId);
    if (await file.exists()) await file.delete();
  }
}
