import 'dart:math' as math;

import 'package:fit_tracker_app/features/metrics/data/models/weight_log_model.dart';

/// Un día con su peso registrado y la media de los 7 días previos.
class TrendPoint {
  final DateTime day;
  final double weight;
  final double average;

  const TrendPoint(this.day, this.weight, this.average);
}

enum TrendDirection { towardGoal, awayFromGoal, stable, noGoal }

class WeightTrend {
  /// Un punto por día, del más antiguo al más reciente.
  final List<TrendPoint> points;

  /// Media de 7 días al día más reciente.
  final double current;

  /// kg por semana (negativo = bajando); null si faltan datos.
  final double? weeklyRate;
  final double? goal;
  final TrendDirection direction;

  /// Fecha estimada para llegar a la meta al ritmo actual.
  final DateTime? eta;

  const WeightTrend({
    required this.points,
    required this.current,
    required this.weeklyRate,
    required this.goal,
    required this.direction,
    required this.eta,
  });

  /// Ritmo como % del peso por semana (para avisar si es demasiado rápido).
  double? get weeklyPercent =>
      weeklyRate == null ? null : weeklyRate! / current * 100;

  bool get reachedGoal => goal != null && (current - goal!).abs() < 0.5;
}

DateTime _day(DateTime d) {
  final l = d.toLocal();
  return DateTime(l.year, l.month, l.day);
}

/// Calcula la tendencia: media móvil de 7 días (el peso diario varía 1–2 kg
/// por agua y sal) y ritmo semanal por regresión lineal de las últimas 4
/// semanas de medias.
WeightTrend? computeWeightTrend(List<WeightLog> logs, {double? goal, DateTime? now}) {
  if (logs.isEmpty) return null;

  // Último registro de cada día.
  final byDay = <DateTime, WeightLog>{};
  for (final log in [...logs]..sort((a, b) => a.createdAt.compareTo(b.createdAt))) {
    byDay[_day(log.createdAt)] = log;
  }
  final days = byDay.keys.toList()..sort();

  final points = <TrendPoint>[];
  for (final day in days) {
    final window = days
        .where((d) => !d.isAfter(day) && day.difference(d).inDays < 7)
        .map((d) => byDay[d]!.weight)
        .toList();
    final avg = window.reduce((a, b) => a + b) / window.length;
    points.add(TrendPoint(day, byDay[day]!.weight, avg));
  }

  final current = points.last.average;
  final last = points.last.day;
  final recent = points.where((p) => last.difference(p.day).inDays <= 28).toList();

  double? rate;
  final span = recent.isEmpty ? 0 : last.difference(recent.first.day).inDays;
  if (recent.length >= 3 && span >= 7) {
    final xs = recent.map((p) => p.day.difference(recent.first.day).inDays.toDouble()).toList();
    final ys = recent.map((p) => p.average).toList();
    final mx = xs.reduce((a, b) => a + b) / xs.length;
    final my = ys.reduce((a, b) => a + b) / ys.length;
    double num = 0, den = 0;
    for (var i = 0; i < xs.length; i++) {
      num += (xs[i] - mx) * (ys[i] - my);
      den += math.pow(xs[i] - mx, 2);
    }
    if (den > 0) rate = num / den * 7;
  }

  var direction = TrendDirection.noGoal;
  DateTime? eta;
  if (goal != null && goal > 0) {
    final remaining = goal - current;
    if (rate == null || rate.abs() < 0.05 || remaining.abs() < 0.5) {
      direction = TrendDirection.stable;
    } else if (remaining.sign == rate.sign) {
      direction = TrendDirection.towardGoal;
      final weeks = remaining / rate;
      if (weeks <= 104) {
        eta = (now ?? DateTime.now()).add(Duration(days: (weeks * 7).round()));
      }
    } else {
      direction = TrendDirection.awayFromGoal;
    }
  }

  return WeightTrend(
    points: points,
    current: current,
    weeklyRate: rate,
    goal: goal,
    direction: direction,
    eta: eta,
  );
}
