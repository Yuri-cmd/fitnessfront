class MuscleSets {
  final String muscle;
  final int sets;
  final int previousSets;

  const MuscleSets({required this.muscle, required this.sets, required this.previousSets});

  factory MuscleSets.fromJson(Map<String, dynamic> json) => MuscleSets(
        muscle: json['muscle'] as String,
        sets: (json['sets'] as num).toInt(),
        previousSets: (json['previous_sets'] as num).toInt(),
      );
}

class ReportAdjustment {
  /// training, nutrition, weight o recovery.
  final String area;
  final String title;
  final String detail;

  const ReportAdjustment({required this.area, required this.title, required this.detail});

  factory ReportAdjustment.fromJson(Map<String, dynamic> json) => ReportAdjustment(
        area: json['area'] as String? ?? 'training',
        title: json['title'] as String? ?? '',
        detail: json['detail'] as String? ?? '',
      );
}

class WeeklyReport {
  final DateTime weekStart;
  final String headline;
  final String summary;
  final List<String> wins;
  final List<ReportAdjustment> adjustments;
  final int workouts;
  final int previousWorkouts;
  final int? plannedDays;
  final double volume;
  final double previousVolume;
  final List<MuscleSets> muscles;
  final double? weight;
  final double? weightChange;
  final int mealDays;
  final int? avgCalories;
  final int? targetCalories;

  const WeeklyReport({
    required this.weekStart,
    required this.headline,
    required this.summary,
    required this.wins,
    required this.adjustments,
    required this.workouts,
    required this.previousWorkouts,
    required this.plannedDays,
    required this.volume,
    required this.previousVolume,
    required this.muscles,
    required this.weight,
    required this.weightChange,
    required this.mealDays,
    required this.avgCalories,
    required this.targetCalories,
  });

  factory WeeklyReport.fromJson(Map<String, dynamic> json) {
    final a = json['analysis'] as Map<String, dynamic>;
    final s = json['stats'] as Map<String, dynamic>;
    int? integer(String key) => (s[key] as num?)?.toInt();
    double? decimal(String key) => (s[key] as num?)?.toDouble();
    return WeeklyReport(
      weekStart: DateTime.parse(json['week_start'] as String),
      headline: a['headline'] as String? ?? 'Tu semana',
      summary: a['summary'] as String? ?? '',
      wins: (a['wins'] as List<dynamic>? ?? []).cast<String>(),
      adjustments: (a['adjustments'] as List<dynamic>? ?? [])
          .map((e) => ReportAdjustment.fromJson(e as Map<String, dynamic>))
          .toList(),
      workouts: integer('workouts') ?? 0,
      previousWorkouts: integer('previous_workouts') ?? 0,
      plannedDays: integer('planned_days'),
      volume: decimal('volume_kg') ?? 0,
      previousVolume: decimal('previous_volume_kg') ?? 0,
      muscles: (s['muscles'] as List<dynamic>? ?? [])
          .map((e) => MuscleSets.fromJson(e as Map<String, dynamic>))
          .toList(),
      weight: decimal('weight'),
      weightChange: decimal('weight_change'),
      mealDays: integer('meal_days') ?? 0,
      avgCalories: integer('avg_calories'),
      targetCalories: integer('target_calories'),
    );
  }
}

/// Estado del resumen de la última semana completa.
class WeeklyReportStatus {
  final DateTime weekStart;

  /// Hay registros suficientes para generarlo.
  final bool available;
  final WeeklyReport? report;
  final List<WeeklyReport> history;

  const WeeklyReportStatus({
    required this.weekStart,
    required this.available,
    required this.report,
    required this.history,
  });

  factory WeeklyReportStatus.fromJson(Map<String, dynamic> json) => WeeklyReportStatus(
        weekStart: DateTime.parse(json['week_start'] as String),
        available: json['available'] == true,
        report: json['report'] is Map<String, dynamic>
            ? WeeklyReport.fromJson(json['report'] as Map<String, dynamic>)
            : null,
        history: (json['history'] as List<dynamic>? ?? [])
            .map((e) => WeeklyReport.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
