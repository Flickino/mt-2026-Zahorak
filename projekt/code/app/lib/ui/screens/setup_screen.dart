import 'package:flutter/material.dart';

import '../../models/app_settings.dart';
import '../app_scope.dart';
import 'placement_guide_screen.dart';
import 'workout_screen.dart';

/// Nastavenie tréningu – počet klikov a hlas.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  int? _target;

  static const _presets = [5, 10, 15, 20, 30];

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: scope.settings,
      builder: (context, _) {
        final settings = scope.settings.value;
        final target = _target ?? settings.defaultTarget;

        return Scaffold(
          appBar: AppBar(title: const Text('Nový tréning')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Koľko klikov?', style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    onPressed: target > AppSettings.minTarget
                        ? () => setState(() => _target = target - 1)
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                  SizedBox(
                    width: 120,
                    child: Text(
                      '$target',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displayMedium,
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: target < AppSettings.maxTarget
                        ? () => setState(() => _target = target + 1)
                        : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                children: [
                  for (final preset in _presets)
                    ChoiceChip(
                      label: Text('$preset'),
                      selected: target == preset,
                      onSelected: (_) => setState(() => _target = preset),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('Počítať nahlas'),
                      secondary: const Icon(Icons.record_voice_over_outlined),
                      value: settings.countAloud,
                      onChanged: (v) => scope.settings.update(
                        settings.copyWith(countAloud: v),
                      ),
                    ),
                    SwitchListTile(
                      title: const Text('Upozorňovať na chyby formy'),
                      secondary: const Icon(Icons.campaign_outlined),
                      value: settings.formCues,
                      onChanged: (v) =>
                          scope.settings.update(settings.copyWith(formCues: v)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.phone_android),
                title: const Text('Ako postaviť telefón'),
                subtitle: const Text('Aby kamera videla celé telo'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PlacementGuideScreen(),
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => WorkoutScreen(targetReps: target),
                  ),
                ),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Štart'),
              ),
            ),
          ),
        );
      },
    );
  }
}
