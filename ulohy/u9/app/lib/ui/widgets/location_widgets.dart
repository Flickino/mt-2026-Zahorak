import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../state/parking_controller.dart';

/// Kým sa zisťuje poloha, používateľ presne vidí, na čo sa čaká.
class LocatingBanner extends StatelessWidget {
  const LocatingBanner({super.key, required this.phase, required this.timeout});

  final LocatePhase phase;
  final Duration timeout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (title, text) = switch (phase) {
      LocatePhase.checking => (
        'Overujem polohu…',
        'Kontrolujem, či je zapnutá poloha a povolený prístup.',
      ),
      LocatePhase.waitingForPermission => (
        'Čakám na povolenie',
        'Potvrď v dialógu prístup k polohe.',
      ),
      LocatePhase.locating => (
        'Zisťujem polohu auta…',
        'Čakám na GPS, môže to trvať až ${timeout.inSeconds} s.',
      ),
      LocatePhase.idle => ('', ''),
    };
    return Card(
      key: const Key('locating'),
      color: theme.colorScheme.secondaryContainer,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const LinearProgressIndicator(),
          ListTile(
            leading: const Icon(Icons.my_location),
            title: Text(title),
            subtitle: Text(text),
          ),
        ],
      ),
    );
  }
}

/// Akcia, ktorú [ProblemCard] ponúkne.
class ProblemAction {
  const ProblemAction(this.label, this.icon, this.onPressed);
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
}

/// Prečo sa poloha nepodarila a čo s tým urobiť.
class ProblemCard extends StatelessWidget {
  const ProblemCard({
    super.key,
    required this.problem,
    required this.keptOldParking,
    required this.timeout,
    required this.onRetry,
    required this.onOpenAppSettings,
    required this.onOpenLocationSettings,
    required this.onDismiss,
    this.errorDetail,
  });

  final LocationProblem problem;
  final bool keptOldParking;
  final Duration timeout;
  final String? errorDetail;
  final VoidCallback onRetry;
  final VoidCallback onOpenAppSettings;
  final VoidCallback onOpenLocationSettings;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final retry = ProblemAction('Skúsiť znova', Icons.refresh, onRetry);
    final appSettings = ProblemAction(
      'Otvoriť nastavenia',
      Icons.settings,
      onOpenAppSettings,
    );

    final (
      IconData icon,
      String title,
      String text,
      List<ProblemAction> acts,
    ) = switch (problem) {
      LocationProblem.serviceDisabled => (
        Icons.location_disabled,
        'Poloha v telefóne je vypnutá',
        'Zapni polohu (GPS), inak nevieme zistiť, kde stojí auto.',
        [
          ProblemAction(
            'Zapnúť polohu',
            Icons.location_on,
            onOpenLocationSettings,
          ),
          retry,
        ],
      ),
      LocationProblem.denied => (
        Icons.location_off,
        'Prístup k polohe bol zamietnutý',
        'Bez polohy nevieme uložiť miesto parkovania. '
            'Pri ďalšom pokuse sa ťa telefón opýta znova.',
        [retry],
      ),
      LocationProblem.deniedForever => (
        Icons.block,
        'Prístup k polohe je zablokovaný',
        'Telefón sa už nebude pýtať. Povoľ polohu ručne: '
            'Nastavenia → Aplikácie → Zaparkoval som tu → Povolenia → Poloha '
            '→ „Povoliť len pri používaní aplikácie“.',
        [appSettings],
      ),
      LocationProblem.unableToDetermine => (
        Icons.help_outline,
        'Stav povolenia sa nedá zistiť',
        'Zariadenie nevie povedať, či je prístup k polohe povolený. '
            'Skontroluj povolenia v nastaveniach a skús to znova.',
        [retry, appSettings],
      ),
      LocationProblem.timeout => (
        Icons.gps_not_fixed,
        'Polohu sa nepodarilo zistiť',
        'GPS nenašlo signál do ${timeout.inSeconds} s. '
            'Skús to vonku alebo bližšie k oknu.',
        [retry],
      ),
      LocationProblem.error => (
        Icons.error_outline,
        'Pri zisťovaní polohy nastala chyba',
        errorDetail ?? 'Neznáma chyba.',
        [retry],
      ),
    };

    final onColor = theme.colorScheme.onErrorContainer;
    return Card(
      key: Key('problem-${problem.name}'),
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: onColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: onColor,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Zavrieť',
                  onPressed: onDismiss,
                  icon: Icon(Icons.close, color: onColor),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 36, right: 8),
              child: Text(
                keptOldParking
                    ? '$text\nPôvodné parkovanie zostalo uložené.'
                    : text,
                style: TextStyle(color: onColor),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 28),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final a in acts)
                    TextButton.icon(
                      onPressed: a.onPressed,
                      icon: Icon(a.icon),
                      label: Text(a.label),
                      style: TextButton.styleFrom(foregroundColor: onColor),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Aktuálny stav povolenia – všetkých päť stavov geolocatora aj vypnutá GPS.
class PermissionTile extends StatelessWidget {
  const PermissionTile({
    super.key,
    required this.permission,
    required this.serviceEnabled,
    required this.onOpenAppSettings,
  });

  final LocationPermission? permission;
  final bool? serviceEnabled;
  final VoidCallback onOpenAppSettings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (IconData icon, Color color, String text) = switch (permission) {
      null => (Icons.hourglass_empty, scheme.outline, 'Zisťujem…'),
      LocationPermission.denied => (
        Icons.location_off,
        scheme.tertiary,
        'Zatiaľ nepovolené – opýtame sa pri parkovaní',
      ),
      LocationPermission.deniedForever => (
        Icons.block,
        scheme.error,
        'Zablokované – povoľ v nastaveniach',
      ),
      LocationPermission.whileInUse => (
        Icons.check_circle,
        Colors.green.shade700,
        'Povolené pri používaní aplikácie',
      ),
      LocationPermission.always => (
        Icons.verified,
        Colors.green.shade700,
        'Povolené vždy',
      ),
      LocationPermission.unableToDetermine => (
        Icons.help_outline,
        scheme.outline,
        'Stav sa nedá zistiť',
      ),
    };

    return Card(
      child: Column(
        children: [
          ListTile(
            key: const Key('permission'),
            leading: Icon(icon, color: color),
            title: const Text('Prístup k polohe'),
            subtitle: Text(text),
            trailing:
                permission == LocationPermission.deniedForever ||
                    permission == LocationPermission.unableToDetermine
                ? IconButton(
                    tooltip: 'Otvoriť nastavenia',
                    onPressed: onOpenAppSettings,
                    icon: const Icon(Icons.settings),
                  )
                : null,
          ),
          if (serviceEnabled == false)
            ListTile(
              leading: Icon(Icons.location_disabled, color: scheme.error),
              title: const Text('Poloha v telefóne'),
              subtitle: const Text('Vypnutá'),
            ),
        ],
      ),
    );
  }
}
