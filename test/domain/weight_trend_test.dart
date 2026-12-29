import 'package:flutter_test/flutter_test.dart';
import 'package:fit_tracker_app/features/metrics/data/models/weight_log_model.dart';
import 'package:fit_tracker_app/features/metrics/domain/weight_trend.dart';

void main() {
  final start = DateTime(2026, 11, 1, 8);
  List<WeightLog> daily(List<double> ws) => [
        for (final (i, w) in ws.indexed) WeightLog(weight: w, createdAt: start.add(Duration(days: i))),
      ];

  test('sin registros no hay tendencia', () {
    expect(computeWeightTrend([]), isNull);
  });

  test('pocos datos: hay media pero no ritmo', () {
    final t = computeWeightTrend(daily([80, 79]), goal: 75)!;
    expect(t.current, closeTo(79.5, 0.001));
    expect(t.weeklyRate, isNull);
    expect(t.direction, TrendDirection.stable);
  });

  test('bajando 0,1 kg/día con ruido: ~−0,7 kg/semana hacia la meta', () {
    final ws = [for (var i = 0; i < 28; i++) 80 - i * 0.1 + (i.isEven ? 0.6 : -0.6)];
    final t = computeWeightTrend(daily(ws), goal: 75, now: start.add(const Duration(days: 27)))!;
    expect(t.weeklyRate!, closeTo(-0.7, 0.1));
    expect(t.direction, TrendDirection.towardGoal);
    expect(t.eta, isNotNull);
    expect(t.eta!.isAfter(start.add(const Duration(days: 27))), isTrue);
  });

  test('sube cuando la meta es bajar', () {
    final ws = [for (var i = 0; i < 14; i++) 80 + i * 0.1];
    expect(computeWeightTrend(daily(ws), goal: 75)!.direction, TrendDirection.awayFromGoal);
  });

  test('varios registros el mismo día cuentan una vez (el último)', () {
    final logs = [
      WeightLog(weight: 81, createdAt: start),
      WeightLog(weight: 80, createdAt: start.add(const Duration(hours: 3))),
    ];
    final t = computeWeightTrend(logs)!;
    expect(t.points.length, 1);
    expect(t.points.single.weight, 80);
  });
}
