import 'package:flutter/material.dart';

import '../data/measurement_repository.dart';
import '../model/app_settings.dart';
import '../model/temperature_unit.dart';
import '../state/settings_controller.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.settings, this.history});

  final SettingsController settings;
  final MeasurementRepository? history;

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
              if (history != null) ...[
                const SizedBox(height: 28),
                const _SectionTitle('Moja história'),
                _HistoryStorage(history: history!),
              ],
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

/// Koľko vlastných meraní je uložených a ich zmazanie.
class _HistoryStorage extends StatefulWidget {
  const _HistoryStorage({required this.history});

  final MeasurementRepository history;

  @override
  State<_HistoryStorage> createState() => _HistoryStorageState();
}

class _HistoryStorageState extends State<_HistoryStorage> {
  late Future<int> _count = widget.history.countAll();

  Future<void> _deleteAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Vymazať celú históriu?'),
        content: const Text('Zmažú sa zapísané merania všetkých miest.'),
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
    await widget.history.deleteAll();
    if (!mounted) return;
    setState(() => _count = widget.history.countAll());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FutureBuilder<int>(
      future: _count,
      builder: (context, snapshot) {
        final count = snapshot.data;
        return Row(
          children: [
            Expanded(
              child: Text(
                count == null
                    ? 'Počítam merania…'
                    : 'Uložených meraní: $count (najviac '
                          '${MeasurementRepository.retention.inDays} dní dozadu)',
                style: theme.textTheme.bodyMedium,
              ),
            ),
            TextButton(
              onPressed: count == null || count == 0 ? null : _deleteAll,
              child: const Text('Vymazať'),
            ),
          ],
        );
      },
    );
  }
}
