/// Počasie jedného mesta tak, ako ho vráti Open-Meteo (`timezone=auto`).
///
/// Časy v odpovedi sú **miestny čas mesta** bez zóny. Ukladajú sa ako UTC
/// „nástenné hodiny“ a porovnávajú sa s [cityNow], ktoré je v tom istom
/// tvare – vďaka tomu detail Tokia ukáže tokijské hodiny, nie naše.
class Weather {
  final CurrentWeather current;
  final List<HourlyForecast> hourly;
  final List<DailyForecast> daily;
  final int utcOffsetSeconds;

  const Weather({
    required this.current,
    required this.hourly,
    required this.daily,
    required this.utcOffsetSeconds,
  });

  /// Aktuálny čas v meste (v rovnakom tvare ako časy z API).
  DateTime get cityNow =>
      DateTime.now().toUtc().add(Duration(seconds: utcOffsetSeconds));

  /// Hodiny od tej aktuálnej ďalej – aj keď sú dáta staré (offline), nezačína
  /// sa hodinou spred niekoľkých hodín.
  List<HourlyForecast> upcomingHours(int count) {
    final now = cityNow;
    final hourStart = DateTime.utc(now.year, now.month, now.day, now.hour);
    return hourly
        .where((hour) => !hour.time.isBefore(hourStart))
        .take(count)
        .toList();
  }

  /// Dni od dnešného ďalej.
  List<DailyForecast> get upcomingDays {
    final now = cityNow;
    final today = DateTime.utc(now.year, now.month, now.day);
    return daily.where((day) => !day.date.isBefore(today)).toList();
  }

  DailyForecast? get today {
    final days = upcomingDays;
    return days.isEmpty ? null : days.first;
  }

  factory Weather.fromJson(Map<String, dynamic> json) {
    final current = json['current'] as Map<String, dynamic>;
    final hourly = json['hourly'] as Map<String, dynamic>;
    final daily = json['daily'] as Map<String, dynamic>;

    final hourlyTimes = hourly['time'] as List<dynamic>;
    final hourlyTemps = hourly['temperature_2m'] as List<dynamic>;
    final hourlyCodes = hourly['weather_code'] as List<dynamic>;
    final hourlyRain = hourly['precipitation_probability'] as List<dynamic>?;
    final hourlyIsDay = hourly['is_day'] as List<dynamic>?;

    final dailyTimes = daily['time'] as List<dynamic>;
    final dailyCodes = daily['weather_code'] as List<dynamic>;
    final dailyMax = daily['temperature_2m_max'] as List<dynamic>;
    final dailyMin = daily['temperature_2m_min'] as List<dynamic>;
    final dailyRain = daily['precipitation_probability_max'] as List<dynamic>?;

    return Weather(
      utcOffsetSeconds: (json['utc_offset_seconds'] as num?)?.toInt() ?? 0,
      current: CurrentWeather(
        time: parseCityTime(current['time'] as String),
        temperature: (current['temperature_2m'] as num).toDouble(),
        apparentTemperature:
            (current['apparent_temperature'] as num?)?.toDouble(),
        humidity: (current['relative_humidity_2m'] as num?)?.toInt(),
        windSpeed: (current['wind_speed_10m'] as num?)?.toDouble(),
        weatherCode: (current['weather_code'] as num?)?.toInt() ?? 0,
        isDay: (current['is_day'] as num?) != 0,
      ),
      hourly: [
        for (var i = 0; i < hourlyTimes.length; i++)
          // Open-Meteo občas vráti v poli `null` – takú hodinu vynecháme.
          if (hourlyTemps[i] != null)
            HourlyForecast(
              time: parseCityTime(hourlyTimes[i] as String),
              temperature: (hourlyTemps[i] as num).toDouble(),
              weatherCode: (hourlyCodes[i] as num?)?.toInt() ?? 0,
              precipitationProbability:
                  (hourlyRain?[i] as num?)?.toInt(),
              isDay: (hourlyIsDay?[i] as num?) != 0,
            ),
      ],
      daily: [
        for (var i = 0; i < dailyTimes.length; i++)
          if (dailyMax[i] != null && dailyMin[i] != null)
            DailyForecast(
              date: parseCityTime(dailyTimes[i] as String),
              weatherCode: (dailyCodes[i] as num?)?.toInt() ?? 0,
              max: (dailyMax[i] as num).toDouble(),
              min: (dailyMin[i] as num).toDouble(),
              precipitationProbability: (dailyRain?[i] as num?)?.toInt(),
            ),
      ],
    );
  }
}

class CurrentWeather {
  final DateTime time;
  final double temperature;
  final double? apparentTemperature;
  final int? humidity;
  final double? windSpeed;
  final int weatherCode;
  final bool isDay;

  const CurrentWeather({
    required this.time,
    required this.temperature,
    required this.weatherCode,
    required this.isDay,
    this.apparentTemperature,
    this.humidity,
    this.windSpeed,
  });
}

class HourlyForecast {
  final DateTime time;
  final double temperature;
  final int weatherCode;
  final int? precipitationProbability;
  final bool isDay;

  const HourlyForecast({
    required this.time,
    required this.temperature,
    required this.weatherCode,
    this.precipitationProbability,
    this.isDay = true,
  });
}

class DailyForecast {
  final DateTime date;
  final int weatherCode;
  final double max;
  final double min;
  final int? precipitationProbability;

  const DailyForecast({
    required this.date,
    required this.weatherCode,
    required this.max,
    required this.min,
    this.precipitationProbability,
  });
}

/// `2026-12-01T13:15` alebo `2026-12-01` → miestny čas mesta uložený ako UTC.
DateTime parseCityTime(String value) =>
    DateTime.parse(value.length == 10 ? '${value}T00:00:00Z' : '${value}Z');
