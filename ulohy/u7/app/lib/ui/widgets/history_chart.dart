import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../model/measurement.dart';
import '../../model/temperature_unit.dart';
import '../../util/format.dart';

/// Jednoduchý čiarový graf vlastných meraní (bez ďalšieho balíka).
class HistoryChart extends StatelessWidget {
  const HistoryChart({
    super.key,
    required this.measurements,
    required this.unit,
  });

  final List<Measurement> measurements;
  final TemperatureUnit unit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final first = measurements.first.time;
    final last = measurements.last.time;
    final labelStyle = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Column(
      children: [
        SizedBox(
          height: 140,
          child: CustomPaint(
            size: Size.infinite,
            painter: _ChartPainter(
              values: [
                for (final m in measurements) unit.fromCelsius(m.temperature),
              ],
              times: [for (final m in measurements) m.time],
              line: theme.colorScheme.primary,
              grid: theme.colorScheme.outlineVariant,
              labelStyle: labelStyle ?? const TextStyle(fontSize: 11),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(_label(first), style: labelStyle),
            Text(_label(last), style: labelStyle),
          ],
        ),
      ],
    );
  }

  String _label(DateTime t) => '${t.day}. ${t.month}. ${formatClock(t)}';
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.values,
    required this.times,
    required this.line,
    required this.grid,
    required this.labelStyle,
  });

  final List<double> values;
  final List<DateTime> times;
  final Color line;
  final Color grid;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    const labelWidth = 36.0;
    final chart = Rect.fromLTRB(labelWidth, 8, size.width, size.height - 8);

    var minV = values.reduce(math.min);
    var maxV = values.reduce(math.max);
    if (maxV - minV < 2) {
      // Pri takmer rovnakých hodnotách by čiara skákala po celej výške.
      final mid = (maxV + minV) / 2;
      minV = mid - 1;
      maxV = mid + 1;
    }

    final start = times.first.millisecondsSinceEpoch.toDouble();
    final span = math.max(
      1.0,
      times.last.millisecondsSinceEpoch.toDouble() - start,
    );

    Offset point(int i) => Offset(
      chart.left +
          (times[i].millisecondsSinceEpoch - start) / span * chart.width,
      chart.bottom - (values[i] - minV) / (maxV - minV) * chart.height,
    );

    // Vodorovné čiary pre max a min s popisom.
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final (y, value) in [(chart.top, maxV), (chart.bottom, minV)]) {
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), gridPaint);
      final text = TextPainter(
        text: TextSpan(text: '${value.round()}°', style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: labelWidth - 4);
      text.paint(canvas, Offset(0, y - text.height / 2));
    }

    final path = Path()..moveTo(point(0).dx, point(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(point(i).dx, point(i).dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );

    final dot = Paint()..color = line;
    for (var i = 0; i < values.length; i++) {
      canvas.drawCircle(point(i), 3, dot);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.values != values || old.line != line || old.grid != grid;
}
