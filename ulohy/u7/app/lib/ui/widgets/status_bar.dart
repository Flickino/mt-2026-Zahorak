import 'package:flutter/material.dart';

import '../../state/weather_controller.dart';
import '../../util/format.dart';
import 'ticking_builder.dart';

/// Pás nad zoznamom: offline / chyba obnovy a „Aktualizované pred …“.
///
/// Chyba ani výpadok siete **nevymažú** dáta – pás sa iba zobrazí nad nimi
/// a čas aktualizácie ukáže, aké staré sú.
class StatusBar extends StatelessWidget {
  const StatusBar({super.key, required this.controller});

  final WeatherController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final error = controller.error;
    final updated = controller.lastUpdated;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (error != null || controller.isOffline)
          Material(
            color: controller.isOffline
                ? scheme.secondaryContainer
                : scheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
              child: Row(
                children: [
                  Icon(
                    controller.isOffline
                        ? Icons.cloud_off
                        : Icons.error_outline,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      controller.isOffline
                          ? (updated != null
                                ? 'Offline – zobrazujem uložené dáta'
                                : 'Bez pripojenia – počasie sa načíta, keď '
                                      'bude sieť')
                          : error!,
                    ),
                  ),
                  TextButton(
                    onPressed: controller.isRefreshing
                        ? null
                        : controller.refresh,
                    child: const Text('Znova'),
                  ),
                ],
              ),
            ),
          ),
        if (updated != null || controller.isRefreshing)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                if (controller.isRefreshing) ...[
                  const SizedBox.square(
                    dimension: 12,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: TickingBuilder(
                    builder: (context) => Text(
                      controller.isRefreshing
                          ? 'Aktualizujem…'
                          : 'Aktualizované ${formatAge(updated!)}',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
