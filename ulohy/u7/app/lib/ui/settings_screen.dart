import 'package:flutter/material.dart';

import '../model/app_settings.dart';
import '../model/temperature_unit.dart';
import '../state/settings_controller.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.settings});

  final SettingsController settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final noteStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Nastavenia')),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          final value = settings.value;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const _SectionTitle('Jednotka teploty'),
              SegmentedButton<TemperatureUnit>(
                segments: const [
                  ButtonSegment(
                    value: TemperatureUnit.celsius,
                    label: Text('°C'),
                  ),
                  ButtonSegment(
                    value: TemperatureUnit.fahrenheit,
                    label: Text('°F'),
                  ),
                ],
                selected: {value.unit},
                onSelectionChanged: (selection) =>
                    settings.setUnit(selection.single),
              ),
              const SizedBox(height: 28),
              const _SectionTitle('Automatická obnova'),
              SegmentedButton<Duration>(
                showSelectedIcon: false,
                segments: [
                  for (final interval in AppSettings.refreshIntervals)
                    ButtonSegment(
                      value: interval,
                      label: Text(
                        interval.inMinutes == 60
                            ? '1 h'
                            : '${interval.inMinutes} min',
                      ),
                    ),
                ],
                selected: {value.refreshInterval},
                onSelectionChanged: (selection) =>
                    settings.setRefreshInterval(selection.single),
              ),
              const SizedBox(height: 8),
              Text(
                'Open-Meteo aktualizuje aktuálne počasie každých 15 minút, '
                'preto častejšia obnova nemá zmysel. Obnova beží iba vtedy, '
                'keď je appka otvorená – po návrate do appky sa staré dáta '
                'obnovia hneď.',
                style: noteStyle,
              ),
              const SizedBox(height: 28),
              const _SectionTitle('Vzhľad'),
              SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text('Systém'),
                    icon: Icon(Icons.brightness_auto),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text('Svetlý'),
                    icon: Icon(Icons.light_mode),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text('Tmavý'),
                    icon: Icon(Icons.dark_mode),
                  ),
                ],
                showSelectedIcon: false,
                selected: {value.themeMode},
                onSelectionChanged: (selection) =>
                    settings.setThemeMode(selection.single),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}
