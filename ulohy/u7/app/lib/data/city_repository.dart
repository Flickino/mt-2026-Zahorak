import '../model/city.dart';

/// Rozhranie, cez ktoré appka pracuje so zoznamom miest.
///
/// Zvyšok appky nevie, kde sú mestá uložené – implementáciu je možné vymeniť
/// bez zmeny UI aj controllera.
abstract interface class CityRepository {
  /// Všetky mestá v poradí, ktoré si nastavil používateľ.
  Future<List<City>> getAll();

  /// Pridá mesto na koniec zoznamu.
  Future<void> add(City city);

  Future<void> remove(int cityId);

  /// Uloží nové poradie – [cityIds] sú všetky mestá v požadovanom poradí.
  Future<void> saveOrder(List<int> cityIds);
}

/// Mestá iba v pamäti – po reštarte appky zmiznú. Appka ich používala
/// v časti 1, teraz slúžia v testoch namiesto databázy.
class InMemoryCityRepository implements CityRepository {
  final List<City> _cities = [];

  @override
  Future<List<City>> getAll() async => List.of(_cities);

  @override
  Future<void> add(City city) async {
    if (!_cities.contains(city)) _cities.add(city);
  }

  @override
  Future<void> remove(int cityId) async =>
      _cities.removeWhere((city) => city.id == cityId);

  @override
  Future<void> saveOrder(List<int> cityIds) async {
    _cities.sort((a, b) => cityIds.indexOf(a.id) - cityIds.indexOf(b.id));
  }
}
