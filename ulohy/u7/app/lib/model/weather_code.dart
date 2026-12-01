import 'package:flutter/material.dart';

/// Kódy počasia WMO, ktoré Open-Meteo vracia v poli `weather_code`.
String weatherDescription(int code) => switch (code) {
      0 => 'Jasno',
      1 => 'Prevažne jasno',
      2 => 'Polojasno',
      3 => 'Zamračené',
      45 || 48 => 'Hmla',
      51 || 53 || 55 => 'Mrholenie',
      56 || 57 => 'Mrznúce mrholenie',
      61 => 'Slabý dážď',
      63 => 'Dážď',
      65 => 'Silný dážď',
      66 || 67 => 'Mrznúci dážď',
      71 => 'Slabé sneženie',
      73 => 'Sneženie',
      75 => 'Silné sneženie',
      77 => 'Snehové zrná',
      80 || 81 => 'Prehánky',
      82 => 'Silné prehánky',
      85 || 86 => 'Snehové prehánky',
      95 => 'Búrka',
      96 || 99 => 'Búrka s krupobitím',
      _ => 'Neznáme počasie',
    };

IconData weatherIcon(int code, {bool isDay = true}) => switch (code) {
      0 => isDay ? Icons.wb_sunny : Icons.nightlight_round,
      1 || 2 => isDay ? Icons.wb_cloudy : Icons.nights_stay,
      3 => Icons.cloud,
      45 || 48 => Icons.foggy,
      51 || 53 || 55 || 56 || 57 => Icons.grain,
      61 || 63 || 65 || 66 || 67 || 80 || 81 || 82 => Icons.water_drop,
      71 || 73 || 75 || 77 || 85 || 86 => Icons.ac_unit,
      95 || 96 || 99 => Icons.thunderstorm,
      _ => Icons.help_outline,
    };
