import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// Parkovisko sledované senzormi mesta Trnava (open data, live obsadenosť).
class CityLot {
  const CityLot({
    required this.id,
    required this.name,
    required this.position,
    required this.total,
    required this.free,
    required this.paid,
  });

  factory CityLot.fromJson(Map<String, dynamic> j) {
    final overall =
        ((j['occupancy'] as Map?)?['overall'] as Map?) ??
        const <String, Object?>{};
    return CityLot(
      id: j['id'] as String,
      name: (j['name'] as String?)?.trim() ?? 'Parkovisko',
      position: LatLng(
        (j['lat'] as num).toDouble(),
        (j['lng'] as num).toDouble(),
      ),
      total:
          (overall['total'] as num?)?.toInt() ??
          ((j['capacity'] as Map?)?['total'] as num?)?.toInt(),
      free: (overall['free'] as num?)?.toInt(),
      paid: j['paid'] == true,
    );
  }

  final String id;
  final String name;
  final LatLng position;
  final int? total;
  final int? free;
  final bool paid;
}

/// Klient otvorených dát mesta Trnava (opendata.trnava.sk, CC BY 4.0).
///
/// Lístok samotný sa kupuje v aplikácii DataMesta – tá verejné API nemá,
/// preto ju appka len otvára ([dataMestaUrl]).
class TrnavaParking {
  TrnavaParking({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static final listUrl = Uri.parse(
    'https://opendata.trnava.sk/api/datasets/v1/city-dashboard/parking/list',
  );
  static final dataMestaUrl = Uri.parse('https://datamesta.trnava.sk/#/uvod');
  static const attribution =
      'Zdroj: Mesto Trnava, opendata.trnava.sk (CC BY 4.0)';

  /// Stred Trnavy – dáta mesta ukazujeme len keď auto stojí v okolí.
  static const center = LatLng(48.3774, 17.5872);
  static const radiusMeters = 8000.0;

  static bool isNearTrnava(LatLng p) =>
      const Distance().as(LengthUnit.Meter, center, p) <= radiusMeters;

  Future<List<CityLot>> fetch() async {
    final res = await _client
        .post(
          listUrl,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'expand': true, 'limit': 500}),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      throw http.ClientException('HTTP ${res.statusCode}', listUrl);
    }
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    final list = data is List ? data : (data as Map)['items'] as List;
    return [
      for (final e in list)
        if (e is Map<String, dynamic> && e['lat'] is num && e['lng'] is num)
          CityLot.fromJson(e),
    ];
  }

  /// Sledované parkoviská zoradené od najbližšieho k [p].
  static List<(CityLot, double)> byDistance(List<CityLot> lots, LatLng p) {
    const d = Distance();
    return [for (final l in lots) (l, d.as(LengthUnit.Meter, p, l.position))]
      ..sort((a, b) => a.$2.compareTo(b.$2));
  }
}
