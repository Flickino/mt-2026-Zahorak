import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocasie/model/measurement.dart';
import 'package:pocasie/model/temperature_unit.dart';
import 'package:pocasie/ui/widgets/history_chart.dart';

void main() {
  testWidgets('graf histórie sa vykreslí aj pre rovnaké hodnoty', (
    tester,
  ) async {
    final measurements = [
      for (var i = 0; i < 5; i++)
        Measurement(
          time: DateTime.utc(2026, 12, 1, 8 + i),
          temperature: 2,
          weatherCode: 0,
        ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HistoryChart(
            measurements: measurements,
            unit: TemperatureUnit.fahrenheit,
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('1. 12. 08:00'), findsOneWidget);
    expect(find.text('1. 12. 12:00'), findsOneWidget);
  });
}
