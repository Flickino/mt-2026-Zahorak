import 'package:flutter/material.dart';

/// Ako umiestniť telefón, aby detektor postoja videl celé telo.
class PlacementGuideScreen extends StatelessWidget {
  const PlacementGuideScreen({super.key});

  static const _steps = [
    (
      Icons.straighten,
      'Polož telefón na zem 1,5 – 2 m od seba, bokom.',
      'Kamera má vidieť telo z profilu – tak sa najlepšie meria uhol v lakťoch aj rovina tela.',
    ),
    (
      Icons.screen_rotation,
      'Otoč telefón na šírku a opri ho.',
      'Na šírku sa zmestíš do záberu celý – od hlavy po päty.',
    ),
    (
      Icons.accessibility_new,
      'Skontroluj, že vidíš celé telo.',
      'Ramená, lakte, zápästia, boky aj členky musia byť v zábere.',
    ),
    (
      Icons.light_mode_outlined,
      'Dostatok svetla, svetlo nie za tebou.',
      'V tme alebo proti oknu detektor body tela neurčí presne.',
    ),
    (
      Icons.volume_up_outlined,
      'Zapni zvuk.',
      'Tréner počíta a upozorňuje hlasom – na displej sa počas klikov nepozeráš.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Ako postaviť telefón')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _steps.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, i) {
          final (icon, title, text) = _steps[i];
          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(12),
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Icon(icon, color: theme.colorScheme.onPrimaryContainer),
              ),
              title: Text('${i + 1}. $title'),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(text),
              ),
            ),
          );
        },
      ),
    );
  }
}
