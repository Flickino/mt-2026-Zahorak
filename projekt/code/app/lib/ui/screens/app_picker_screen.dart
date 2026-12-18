import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../widgets/state_views.dart';

/// Výber aplikácií, ktoré sa zamknú do splnenia denného cieľa.
class AppPickerScreen extends StatefulWidget {
  const AppPickerScreen({super.key});

  @override
  State<AppPickerScreen> createState() => _AppPickerScreenState();
}

class _AppPickerScreenState extends State<AppPickerScreen> {
  late Future<Map<String, String>> _apps;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => _apps = AppScope.read(context).daily.lock.installedApps();

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    return Scaffold(
      appBar: AppBar(title: const Text('Zamknuté aplikácie')),
      body: FutureBuilder<Map<String, String>>(
        future: _apps,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return MessageView(
              icon: Icons.error_outline,
              title: 'Zoznam aplikácií sa nepodarilo načítať',
              text: '${snapshot.error}',
              action: FilledButton.tonal(
                onPressed: () => setState(_load),
                child: const Text('Skúsiť znova'),
              ),
            );
          }
          final apps = snapshot.data!;
          if (apps.isEmpty) {
            return const MessageView(
              icon: Icons.apps,
              title: 'Žiadne aplikácie',
              text: 'Zámok aplikácií funguje len na Androide.',
            );
          }
          return ListenableBuilder(
            listenable: settings,
            builder: (context, _) {
              final s = settings.value;
              return ListView(
                children: [
                  for (final MapEntry(key: pkg, value: label) in apps.entries)
                    CheckboxListTile(
                      title: Text(label),
                      subtitle: Text(pkg),
                      value: s.lockedApps.contains(pkg),
                      onChanged: (on) => settings.update(
                        s.copyWith(
                          lockedApps: on == true
                              ? [...s.lockedApps, pkg]
                              : s.lockedApps.where((p) => p != pkg).toList(),
                        ),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
