import 'package:flutter/material.dart';

import '../../model/parking.dart';
import '../../util/format.dart';
import 'ticking_builder.dart';

/// Parkovací lístok: do kedy je zaplatené, odpočet a rýchle predĺženie.
///
/// Lístok sa kupuje v DataMesta (Trnava) alebo inej appke; tu si používateľ
/// zapíše platnosť a appka mu pripomenie koniec notifikáciou.
class TicketCard extends StatelessWidget {
  const TicketCard({
    super.key,
    required this.parking,
    required this.now,
    required this.onExtend,
    required this.onPickUntil,
    required this.onClear,
    required this.onBuy,
    this.remindersExact = true,
    this.onAllowExact,
  });

  /// Pripomienky môžu chodiť presne – inak ukážeme upozornenie.
  final bool remindersExact;
  final VoidCallback? onAllowExact;

  final Parking parking;
  final DateTime Function() now;
  final ValueChanged<Duration> onExtend;
  final VoidCallback onPickUntil;
  final VoidCallback onClear;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final until = parking.paidUntil;
    return Card(
      key: const Key('ticket-card'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.local_parking, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Parkovací lístok',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (until != null)
                  IconButton(
                    key: const Key('ticket-clear'),
                    tooltip: 'Zrušiť lístok',
                    onPressed: onClear,
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            if (until == null)
              Text(
                'Bez lístka. Zapíš si, do kedy máš zaplatené – pripomeniem '
                'ti koniec 10 min vopred.',
                style: theme.textTheme.bodyMedium,
              )
            else
              TickingBuilder(
                period: const Duration(seconds: 1),
                builder: (context) => _Countdown(until: until, now: now()),
              ),
            if (until != null && !remindersExact) ...[
              const SizedBox(height: 6),
              Text(
                'Android môže pripomienku oneskoriť až o hodinu.',
                key: const Key('ticket-inexact'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
              if (onAllowExact != null)
                TextButton(
                  key: const Key('ticket-allow-exact'),
                  onPressed: onAllowExact,
                  child: const Text('Povoliť presné pripomienky'),
                ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final (label, d) in const [
                  ('+30 min', Duration(minutes: 30)),
                  ('+1 h', Duration(hours: 1)),
                  ('+2 h', Duration(hours: 2)),
                ])
                  ActionChip(
                    key: Key('ticket-$label'),
                    label: Text(label),
                    onPressed: () => onExtend(d),
                  ),
                ActionChip(
                  key: const Key('ticket-until'),
                  avatar: const Icon(Icons.schedule, size: 18),
                  label: const Text('Do…'),
                  onPressed: onPickUntil,
                ),
              ],
            ),
            const SizedBox(height: 4),
            TextButton.icon(
              key: const Key('ticket-buy'),
              onPressed: onBuy,
              icon: const Icon(Icons.open_in_new),
              label: const Text('Kúpiť lístok v DataMesta Trnava'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Countdown extends StatelessWidget {
  const _Countdown({required this.until, required this.now});

  final DateTime until;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final left = until.difference(now);
    final expired = left.isNegative;
    final soon = !expired && left < const Duration(minutes: 10);
    final color = expired
        ? theme.colorScheme.error
        : soon
        ? Colors.orange.shade800
        : theme.colorScheme.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          expired
              ? 'Lístok vypršal pred ${formatElapsedShort(-left)}'
              : 'Zaplatené do ${formatClock(until)}',
          key: const Key('ticket-status'),
          style: theme.textTheme.bodyLarge?.copyWith(
            color: expired ? color : null,
            fontWeight: expired ? FontWeight.w600 : null,
          ),
        ),
        if (!expired)
          Text(
            'zostáva ${formatElapsed(left)}',
            key: const Key('ticket-left'),
            style: theme.textTheme.headlineSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
      ],
    );
  }
}
