import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocasie/api/open_meteo_api.dart';
import 'package:pocasie/model/city.dart';

void main() {
  const city = City(id: 1, name: 'Trnava', latitude: 48.4, longitude: 17.6);

  test('server, ktorý neodpovedá, skončí ako offline po časovom limite', () {
    final api = OpenMeteoApi(
      timeout: const Duration(milliseconds: 50),
      client: MockClient((_) async {
        await Future<void>.delayed(const Duration(seconds: 1));
        return http.Response('{}', 200);
      }),
    );

    expect(
      api.fetchForecastJson([city]),
      throwsA(
        isA<ApiException>().having((e) => e.isNetwork, 'isNetwork', true),
      ),
    );
  });

  test('viac miest ide jednou požiadavkou so zoznamom súradníc', () async {
    late Uri url;
    final api = OpenMeteoApi(
      client: MockClient((request) async {
        url = request.url;
        return http.Response('[{"a":1},{"a":2}]', 200);
      }),
    );
    final result = await api.fetchForecastJson([
      city,
      const City(
        id: 2,
        name: 'Bratislava',
        latitude: 48.1486,
        longitude: 17.1077,
      ),
    ]);

    expect(result, hasLength(2));
    expect(url.queryParameters['latitude'], '48.4000,48.1486');
  });

  test('vyhľadávanie bez výsledkov vráti prázdny zoznam', () async {
    final api = OpenMeteoApi(
      client: MockClient(
        (_) async => http.Response('{"generationtime_ms":0.1}', 200),
      ),
    );
    expect(await api.searchCities('xyzxyz'), isEmpty);
  });
}
