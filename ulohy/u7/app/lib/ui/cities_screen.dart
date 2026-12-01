import 'package:flutter/material.dart';

import '../model/city.dart';
import '../model/temperature_unit.dart';
import '../model/weather_code.dart';
import '../state/settings_controller.dart';
import '../state/weather_controller.dart';
import '../util/format.dart';
import 'detail_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';
import 'widgets/status_bar.dart';

/// Hlavná obrazovka – moje mestá s počasím.
class CitiesScreen extends StatelessWidget {
  const CitiesScreen({
    super.key,
    required this.controller,
    required this.settings,
  });

  final WeatherController controller;
  final SettingsController settings;

  Future<void> _addCity(BuildContext context) async {
    final city = await Navigator.push<City>(
      context,
      MaterialPageRoute(
        builder: (_) => SearchScreen(
          api: controller.api,
          addedIds: controller.cities.map((c) => c.id).toSet(),
        ),
      ),
    );
    if (city == null) return;
    final added = await controller.addCity(city);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(added ? 'Pridané: ${city.name}' : '${city.name} už máš'),
      ),
    );
  }

  Future<void> _removeCity(BuildContext context, City city) async {
    final messenger = ScaffoldMessenger.of(context);
    final removed = await controller.removeCity(city);
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('Odstránené: ${city.name}'),
          action: SnackBarAction(
            label: 'Späť',
            onPressed: () => controller.undoRemove(removed),
          ),
        ),
      );
  }

  void _openDetail(BuildContext context, City city) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetailScreen(
          controller: controller,
          settings: settings,
          city: city,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([controller, settings]),
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Počasie'),
          actions: [
            IconButton(
              tooltip: 'Obnoviť',
              icon: const Icon(Icons.refresh),
              onPressed: controller.isRefreshing || controller.cities.isEmpty
                  ? null
                  : controller.refresh,
            ),
            IconButton(
              tooltip: 'Nastavenia',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SettingsScreen(
                    settings: settings,
                    history: controller.history,
                  ),
                ),
              ),
            ),
          ],
        ),
        floatingActionButton: controller.cities.isEmpty
            ? null
            : FloatingActionButton.extended(
                onPressed: () => _addCity(context),
                icon: const Icon(Icons.add_location_alt_outlined),
                label: const Text('Pridať mesto'),
              ),
        body: controller.isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  StatusBar(controller: controller),
                  Expanded(child: _buildList(context)),
                ],
              ),
      ),
    );
  }

  Widget _buildList(BuildContext context) {
    final cities = controller.cities;

    if (cities.isEmpty) {
      return _EmptyState(onAdd: () => _addCity(context));
    }

    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ReorderableListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
        buildDefaultDragHandles: false,
        itemCount: cities.length,
        onReorderItem: controller.reorder,
        itemBuilder: (context, index) {
          final city = cities[index];
          return Dismissible(
            key: ValueKey(city.id),
            direction: DismissDirection.endToStart,
            background: const _DeleteBackground(),
            onDismissed: (_) => _removeCity(context, city),
            child: _CityTile(
              city: city,
              data: controller.weatherFor(city.id),
              loading: controller.isLoadingCity(city.id),
              unit: settings.unit,
              index: index,
              onTap: () => _openDetail(context, city),
            ),
          );
        },
      ),
    );
  }
}

class _CityTile extends StatelessWidget {
  const _CityTile({
    required this.city,
    required this.data,
    required this.loading,
    required this.unit,
    required this.index,
    required this.onTap,
  });

  final City city;
  final CityWeather? data;
  final bool loading;
  final TemperatureUnit unit;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final weather = data?.weather;
    final today = weather?.today;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
          child: Row(
            children: [
              SizedBox(
                width: 40,
                child: weather == null
                    ? Center(
                        child: loading
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(
                                Icons.cloud_off,
                                color: theme.colorScheme.outline,
                              ),
                      )
                    : Icon(
                        weatherIcon(
                          weather.current.weatherCode,
                          isDay: weather.current.isDay,
                        ),
                        size: 32,
                        color: theme.colorScheme.primary,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(city.name, style: theme.textTheme.titleMedium),
                    Text(
                      weather != null
                          ? weatherDescription(weather.current.weatherCode)
                          : loading
                          ? city.subtitle
                          : 'Počasie zatiaľ nie je k dispozícii',
                      style: theme.textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (weather != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatTemperature(weather.current.temperature, unit),
                      style: theme.textTheme.headlineMedium,
                    ),
                    if (today != null)
                      Text(
                        '${formatTemperature(today.max, unit)} / '
                        '${formatTemperature(today.min, unit)}',
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Icon(Icons.drag_handle),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 24),
      child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.location_city,
              size: 64,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Zatiaľ nemáš žiadne mesto',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Vyhľadaj a pridaj si mestá, ktorých počasie chceš sledovať.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Pridať mesto'),
            ),
          ],
        ),
      ),
    );
  }
}
