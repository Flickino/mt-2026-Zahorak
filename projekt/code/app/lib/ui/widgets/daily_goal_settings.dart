import 'package:flutter/material.dart';

import '../../models/app_settings.dart';
import '../app_scope.dart';
import '../screens/app_picker_screen.dart';

/// Nastavenia denného cieľa: počet, pripomienka a zámok aplikácií.
class DailyGoalSettings extends StatefulWidget {
  const DailyGoalSettings({super.key});

  @override
  State<DailyGoalSettings> createState() => _DailyGoalSettingsState();
}

class _DailyGoalSettingsState extends State<DailyGoalSettings>
    with WidgetsBindingObserver {
  /// Je služba zámku zapnutá v nastaveniach prístupnosti? null = nevieme.
  bool? _serviceOn;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkService();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Po návrate z nastavení prístupnosti sa stav služby mohol zmeniť.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkService();
  }

  Future<void> _checkService() async {
    final on = await AppScope.read(context).daily.lock.isServiceEnabled();
    if (mounted) setState(() => _serviceOn = on);
  }

  Future<void> _toggleReminder(bool on) async {
    final scope = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    if (on && !await scope.daily.reminder.requestPermission()) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Bez povolenia notifikácií pripomienka nepríde. '
            'Povolíš ich v nastaveniach telefónu.',
          ),
        ),
      );
      return;
    }
    await scope.settings.update(scope.settings.value.copyWith(reminderOn: on));
  }

  Future<void> _pickTime(AppSettings s) async {
    final scope = AppScope.read(context);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: s.reminderMinutes ~/ 60,
        minute: s.reminderMinutes % 60,
      ),
    );
    if (picked == null) return;
    await scope.settings.update(
      scope.settings.value.copyWith(
        reminderMinutes: picked.hour * 60 + picked.minute,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: scope.settings,
      builder: (context, _) => _build(context, scope),
    );
  }

  Widget _build(BuildContext context, AppScope scope) {
    final s = scope.settings.value;
    final theme = Theme.of(context);
    void update(AppSettings v) => scope.settings.update(v);
    final time = TimeOfDay(
      hour: s.reminderMinutes ~/ 60,
      minute: s.reminderMinutes % 60,
    ).format(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          key: const Key('daily-goal'),
          title: const Text('Denný cieľ'),
          subtitle: Text('${s.dailyGoal} klikov za deň'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Menej',
                onPressed: s.dailyGoal > 5
                    ? () => update(s.copyWith(dailyGoal: s.dailyGoal - 5))
                    : null,
                icon: const Icon(Icons.remove),
              ),
              IconButton(
                tooltip: 'Viac',
                onPressed: s.dailyGoal < AppSettings.maxDailyGoal
                    ? () => update(s.copyWith(dailyGoal: s.dailyGoal + 5))
                    : null,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ),
        SwitchListTile(
          key: const Key('reminder-switch'),
          title: const Text('Pripomienka tréningu'),
          subtitle: const Text('Notifikácia, kým nesplníš denný cieľ'),
          value: s.reminderOn,
          onChanged: _toggleReminder,
        ),
        if (s.reminderOn)
          ListTile(
            key: const Key('reminder-time'),
            leading: const Icon(Icons.schedule),
            title: const Text('Čas pripomienky'),
            trailing: Text(time, style: theme.textTheme.titleMedium),
            onTap: () => _pickTime(s),
          ),
        SwitchListTile(
          key: const Key('lock-switch'),
          title: const Text('Zamknúť aplikácie'),
          subtitle: const Text(
            'Vybrané aplikácie sa neotvoria, kým neodcvičíš denný cieľ',
          ),
          value: s.lockOn,
          onChanged: (v) => update(s.copyWith(lockOn: v)),
        ),
        if (s.lockOn) ...[
          ListTile(
            key: const Key('lock-apps'),
            leading: const Icon(Icons.apps),
            title: const Text('Zamknuté aplikácie'),
            subtitle: Text(
              s.lockedApps.isEmpty
                  ? 'Zatiaľ žiadna – vyber ich'
                  : 'Vybrané: ${s.lockedApps.length}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AppPickerScreen()),
            ),
          ),
          if (_serviceOn == false)
            ListTile(
              key: const Key('lock-service-off'),
              leading: Icon(
                Icons.warning_amber,
                color: theme.colorScheme.error,
              ),
              title: const Text('Zámok ešte nefunguje'),
              subtitle: const Text(
                'Zapni službu „STC – zámok aplikácií“ v nastaveniach '
                'prístupnosti. Služba vidí len, ktorá aplikácia je otvorená.',
              ),
              trailing: FilledButton.tonal(
                onPressed: scope.daily.lock.openServiceSettings,
                child: const Text('Zapnúť'),
              ),
            ),
        ],
      ],
    );
  }
}
