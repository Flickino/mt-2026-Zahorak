import 'package:flutter/material.dart';

import '../../model/parking.dart';
import '../../util/format.dart';
import 'ticking_builder.dart';

/// Karta „Auto“ – kde a ako dlho auto parkuje.
class CarCard extends StatelessWidget {
  const CarCard({
    super.key,
    required this.parking,
    required this.busy,
    required this.onPark,
    required this.onEnd,
    required this.onShowMap,
    this.now = DateTime.now,
  });

  final Parking? parking;
  final bool busy;
  final VoidCallback onPark;
  final VoidCallback onEnd;
  final VoidCallback onShowMap;
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = parking;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.directions_car, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text('Auto', style: theme.textTheme.titleLarge),
                const Spacer(),
                _StatusChip(parked: p != null),
              ],
            ),
            const SizedBox(height: 20),
            if (p == null) ..._notParked(theme) else ..._parked(theme, p),
          ],
        ),
      ),
    );
  }

  List<Widget> _notParked(ThemeData theme) => [
    Icon(
      Icons.local_parking,
      size: 64,
      color: theme.colorScheme.outlineVariant,
    ),
    const SizedBox(height: 8),
    Text(
      'Auto nie je zaparkované.\n'
      'Keď zaparkuješ, ulož si aktuálnu polohu.',
      textAlign: TextAlign.center,
      style: theme.textTheme.bodyLarge,
    ),
    const SizedBox(height: 20),
    FilledButton.icon(
      key: const Key('park'),
      onPressed: busy ? null : onPark,
      icon: const Icon(Icons.pin_drop),
      label: const Text('Zaparkoval som tu'),
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
    ),
  ];

  List<Widget> _parked(ThemeData theme, Parking p) => [
    Text('Parkuješ už', style: theme.textTheme.titleSmall),
    TickingBuilder(
      period: const Duration(seconds: 1),
      builder: (_) => Text(
        formatElapsed(p.elapsed(now())),
        key: const Key('elapsed'),
        style: theme.textTheme.displayMedium?.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
          color: theme.colorScheme.primary,
        ),
      ),
    ),
    const SizedBox(height: 4),
    Text(
      'od ${formatSince(p.startedAt, now())}',
      style: theme.textTheme.bodyLarge,
    ),
    const SizedBox(height: 16),
    ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.place),
      title: SelectableText(formatCoordinates(p.latitude, p.longitude)),
      subtitle: Text('presnosť ±${p.accuracy.round()} m'),
    ),
    const SizedBox(height: 12),
    FilledButton.icon(
      key: const Key('show-map'),
      onPressed: busy ? null : onShowMap,
      icon: const Icon(Icons.map),
      label: const Text('Nájsť auto na mape'),
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
    ),
    const SizedBox(height: 12),
    Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            key: const Key('end'),
            onPressed: busy ? null : onEnd,
            icon: const Icon(Icons.stop_circle_outlined),
            label: const Text('Ukončiť'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton.tonalIcon(
            key: const Key('park'),
            onPressed: busy ? null : onPark,
            icon: const Icon(Icons.pin_drop),
            label: const Text('Nové parkovanie'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ),
      ],
    ),
  ];
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.parked});

  final bool parked;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Chip(
      avatar: Icon(
        parked ? Icons.timer : Icons.timer_off,
        size: 18,
        color: parked ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
      ),
      label: Text(parked ? 'Parkuje' : 'Neparkuje'),
      backgroundColor: parked
          ? scheme.primaryContainer
          : scheme.surfaceContainerHighest,
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
    );
  }
}
