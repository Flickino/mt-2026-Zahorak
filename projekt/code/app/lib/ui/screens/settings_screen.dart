import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../models/app_settings.dart';
import '../app_scope.dart';
import '../widgets/daily_goal_settings.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Nastavenia')),
      body: ListenableBuilder(
        listenable: scope.settings,
        builder: (context, _) {
          final s = scope.settings.value;
          void update(AppSettings v) => scope.settings.update(v);

          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              ListTile(
                title: const Text('Predvolený počet klikov'),
                subtitle: Text('${s.defaultTarget}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: s.defaultTarget > AppSettings.minTarget
                          ? () => update(
                              s.copyWith(defaultTarget: s.defaultTarget - 1),
                            )
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    IconButton(
                      onPressed: s.defaultTarget < AppSettings.maxTarget
                          ? () => update(
                              s.copyWith(defaultTarget: s.defaultTarget + 1),
                            )
                          : null,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ),
              const Divider(),
              const DailyGoalSettings(),
              const Divider(),
              SwitchListTile(
                title: const Text('Počítať nahlas'),
                value: s.countAloud,
                onChanged: (v) => update(s.copyWith(countAloud: v)),
              ),
              SwitchListTile(
                title: const Text('Upozorňovať na chyby formy'),
                value: s.formCues,
                onChanged: (v) => update(s.copyWith(formCues: v)),
              ),
              ListTile(
                title: const Text('Rýchlosť reči'),
                subtitle: Slider(
                  min: 0.3,
                  max: 0.7,
                  divisions: 4,
                  value: s.speechRate,
                  label: s.speechRate.toStringAsFixed(1),
                  onChanged: (v) => update(s.copyWith(speechRate: v)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: OutlinedButton.icon(
                  onPressed: () =>
                      scope.coach.say('Sedem. Zdvihni boky, telo drž rovno.'),
                  icon: const Icon(Icons.play_circle_outline),
                  label: const Text('Vyskúšať hlas'),
                ),
              ),
              if (scope.coach.languageMissing)
                ListTile(
                  leading: Icon(
                    Icons.record_voice_over,
                    color: theme.colorScheme.error,
                  ),
                  title: const Text('Slovenský hlas nie je v telefóne'),
                  subtitle: const Text(
                    'Tréner hovorí jazykom telefónu. Stiahni slovenčinu '
                    'v nastaveniach prevodu textu na reč.',
                  ),
                ),
              const Divider(height: 32),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('STC – Smart Training Coach'),
                subtitle: Text(
                  'Hlas: ${AppConfig.ttsLanguage} · simulácia '
                  '${AppConfig.simulation ? 'zapnutá' : 'vypnutá'}',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
