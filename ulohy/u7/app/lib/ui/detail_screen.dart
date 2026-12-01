import 'package:flutter/material.dart';

import '../model/city.dart';
import '../model/temperature_unit.dart';
import '../model/weather.dart';
import '../model/weather_code.dart';
import '../state/settings_controller.dart';
import '../state/weather_controller.dart';
import '../util/format.dart';
import 'widgets/history_section.dart';
import 'widgets/status_bar.dart';

/// Detail mesta: aktuálne počasie, hodinová a 7-dňová predpoveď.
class DetailScreen extends StatelessWidget {
  const DetailScreen({
    super.key,
    required this.controller,
    required this.settings,
    required this.city,
  });

  final WeatherController controller;
  final SettingsController settings;
  final City city;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([controller, settings]),
      builder: (context, _) {
        final data = controller.weatherFor(city.id);
        return Scaffold(
          appBar: AppBar(title: Text(city.name)),
          body: Column(
            children: [
              StatusBar(controller: controller),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: controller.refresh,
                  child: data == null
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 120),
                            Center(
                              child: controller.isRefreshing
                                  ? const CircularProgressIndicator()
                                  : const Text(
                                      'Počasie zatiaľ nie je načítané.',
                                    ),
                            ),
                          ],
                        )
                      : _buildContent(context, data),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, CityWeather data) {
    final theme = Theme.of(context);
    final weather = data.weather;
    final history = controller.history;
    final unit = settings.unit;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        if (city.subtitle.isNotEmpty)
          Text(city.subtitle, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 8),
        _CurrentCard(weather: weather, unit: unit),
        const SizedBox(height: 24),
        Text('Nasledujúce hodiny', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        _HourlyStrip(hours: weather.upcomingHours(24), unit: unit),
        const SizedBox(height: 24),
        Text('Najbližšie dni', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        _DailyList(
          days: weather.upcomingDays,
          today: weather.cityNow,
          unit: unit,
        ),
        if (history != null) ...[
          const SizedBox(height: 24),
          Text('Moja história', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          HistorySection(
            repository: history,
            cityId: city.id,
            unit: unit,
            updatedAt: data.fetchedAt,
          ),
        ],
      ],
    );
  }
}

class _CurrentCard extends StatelessWidget {
  const _CurrentCard({required this.weather, required this.unit});

  final Weather weather;
  final TemperatureUnit unit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final current = weather.current;
    final today = weather.today;

    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  weatherIcon(current.weatherCode, isDay: current.isDay),
                  size: 64,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatTemperatureWithUnit(current.temperature, unit),
                        style: theme.textTheme.displaySmall,
                      ),
                      Text(
                        weatherDescription(current.weatherCode),
                        style: theme.textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (current.apparentTemperature != null)
                  _Stat(
                    icon: Icons.thermostat,
                    text:
                        'Pocitovo '
                        '${formatTemperature(current.apparentTemperature!, unit)}',
                  ),
                if (today != null)
                  _Stat(
                    icon: Icons.swap_vert,
                    text:
                        '${formatTemperature(today.max, unit)} / '
                        '${formatTemperature(today.min, unit)}',
                  ),
                if (current.humidity != null)
                  _Stat(
                    icon: Icons.water_drop_outlined,
                    text: '${current.humidity} %',
                  ),
                if (current.windSpeed != null)
                  _Stat(
                    icon: Icons.air,
                    text: '${current.windSpeed!.round()} km/h',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 18),
      label: Text(text),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _HourlyStrip extends StatelessWidget {
  const _HourlyStrip({required this.hours, required this.unit});

  final List<HourlyForecast> hours;
  final TemperatureUnit unit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: hours.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final hour = hours[index];
          final rain = hour.precipitationProbability;
          return Container(
            width: 64,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Text(
                  index == 0 ? 'Teraz' : '${hour.time.hour}:00',
                  style: theme.textTheme.labelMedium,
                ),
                Icon(
                  weatherIcon(hour.weatherCode, isDay: hour.isDay),
                  size: 24,
                ),
                Text(
                  formatTemperature(hour.temperature, unit),
                  style: theme.textTheme.titleSmall,
                ),
                Text(
                  rain != null && rain > 0 ? '$rain %' : '',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DailyList extends StatelessWidget {
  const _DailyList({
    required this.days,
    required this.today,
    required this.unit,
  });

  final List<DailyForecast> days;
  final DateTime today;
  final TemperatureUnit unit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Column(
        children: [
          for (final day in days)
            ListTile(
              leading: Icon(weatherIcon(day.weatherCode)),
              title: Text(formatDay(day.date, today)),
              subtitle: Text(weatherDescription(day.weatherCode)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if ((day.precipitationProbability ?? 0) > 0)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(
                        '${day.precipitationProbability} %',
                        style: TextStyle(color: theme.colorScheme.primary),
                      ),
                    ),
                  Text(
                    '${formatTemperature(day.max, unit)} / '
                    '${formatTemperature(day.min, unit)}',
                    style: theme.textTheme.titleSmall,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
