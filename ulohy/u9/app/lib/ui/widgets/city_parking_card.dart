import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../data/trnava_parking.dart';
import '../../util/format.dart';

/// Najbližšie parkovisko so senzormi mesta Trnava a jeho voľné miesta (live).
class CityParkingCard extends StatefulWidget {
  const CityParkingCard({super.key, required this.car, required this.source});

  final LatLng car;
  final TrnavaParking source;

  @override
  State<CityParkingCard> createState() => _CityParkingCardState();
}

class _CityParkingCardState extends State<CityParkingCard> {
  late Future<List<CityLot>> _lots = widget.source.fetch();
  DateTime _loadedAt = DateTime.now();

  void _reload() => setState(() {
    _lots = widget.source.fetch();
    _loadedAt = DateTime.now();
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: const Key('city-parking'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: FutureBuilder(
          future: _lots,
          builder: (context, snap) {
            final Widget body;
            if (snap.connectionState != ConnectionState.done) {
              body = const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: LinearProgressIndicator(),
              );
            } else if (snap.hasError) {
              body = Text(
                'Dáta mesta teraz nie sú dostupné.',
                style: theme.textTheme.bodyMedium,
              );
            } else {
              final near = TrnavaParking.byDistance(snap.data!, widget.car);
              if (near.isEmpty) {
                body = const Text(
                  'Mesto teraz nezverejňuje žiadne parkovisko.',
                );
              } else {
                final (lot, meters) = near.first;
                final free = lot.free;
                final total = lot.total;
                body = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(lot.name, style: theme.textTheme.bodyLarge),
                    const SizedBox(height: 2),
                    Text(
                      '${formatDistance(meters)} od auta · '
                      '${lot.paid ? 'platené' : 'bezplatné'}'
                      '${near.length > 1 ? ' · sledovaných ${near.length}' : ''}',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      free == null
                          ? 'obsadenosť neznáma'
                          : 'voľné $free${total == null ? '' : ' z $total'} '
                                '(o ${formatClock(_loadedAt)})',
                      key: const Key('city-free'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: free == 0
                            ? theme.colorScheme.error
                            : theme.colorScheme.primary,
                      ),
                    ),
                  ],
                );
              }
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.sensors, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Parkoviská Trnava – live',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Obnoviť',
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
                body,
                const SizedBox(height: 6),
                Text(
                  TrnavaParking.attribution,
                  style: theme.textTheme.labelSmall,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
