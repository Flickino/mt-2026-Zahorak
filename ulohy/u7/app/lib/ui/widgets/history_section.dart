import 'package:flutter/material.dart';

import '../../data/measurement_repository.dart';
import '../../model/measurement.dart';
import '../../model/temperature_unit.dart';
import '../../util/format.dart';
import 'history_chart.dart';

/// Časť 5 – „Moja história“: teploty, ktoré si appka zapísala pri obnovách.
class HistorySection extends StatefulWidget {
  const HistorySection({
    super.key,
    required this.repository,
    required this.cityId,
    required this.unit,
    required this.updatedAt,
  });

  final MeasurementRepository repository;
  final int cityId;
  final TemperatureUnit unit;

  /// Čas posledných dát – keď sa zmení, pribudlo meranie a história sa
  /// načíta znova.
  final DateTime updatedAt;

  @override
  State<HistorySection> createState() => _HistorySectionState();
}

class _HistorySectionState extends State<HistorySection> {
  late Future<List<Measurement>> _measurements;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(HistorySection old) {
    super.didUpdateWidget(old);
    if (old.updatedAt != widget.updatedAt || old.cityId != widget.cityId) {
      _load();
    }
  }

  void _load() {
    _measurements = widget.repository.forCity(widget.cityId);
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Vymazať históriu?'),
        content: const Text('Všetky zapísané merania tohto mesta sa zmažú.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Zrušiť'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Vymazať'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.repository.deleteForCity(widget.cityId);
    if (!mounted) return;
    setState(_load);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: FutureBuilder<List<Measurement>>(
          future: _measurements,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const SizedBox(
                height: 60,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final items = snapshot.data!;
            if (items.length < 2) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Appka si pri každej obnove zapíše aktuálnu teplotu. '
                  'Graf sa ukáže, keď budú aspoň 2 merania '
                  '(zatiaľ ${items.length}).',
                  style: theme.textTheme.bodyMedium,
                ),
              );
            }

            final coldest = items.reduce(
              (a, b) => a.temperature <= b.temperature ? a : b,
            );
            final warmest = items.reduce(
              (a, b) => a.temperature >= b.temperature ? a : b,
            );
            final unit = widget.unit;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                HistoryChart(measurements: items, unit: unit),
                const SizedBox(height: 12),
                Text(
                  '${formatMeasurementCount(items.length)} za posledných 7 dní',
                  style: theme.textTheme.bodyMedium,
                ),
                Text(
                  'Najnižšia ${formatTemperaturePrecise(coldest.temperature, unit)}'
                  ' (${coldest.time.day}. ${coldest.time.month}. '
                  '${formatClock(coldest.time)}), '
                  'najvyššia ${formatTemperaturePrecise(warmest.temperature, unit)}'
                  ' (${warmest.time.day}. ${warmest.time.month}. '
                  '${formatClock(warmest.time)})',
                  style: theme.textTheme.bodySmall,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _delete,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Vymazať históriu'),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
