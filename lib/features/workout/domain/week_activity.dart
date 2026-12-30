import 'package:flutter/material.dart' show DateUtils;
import 'package:fit_tracker_app/features/workout/data/models/workout_log_model.dart';

/// Días entrenados de la semana de [now], de lunes a domingo. Hoy siempre cuenta: se usa al
/// terminar una sesión que todavía se está guardando.
List<bool> trainedDaysThisWeek(List<WorkoutLog> logs, DateTime now) {
  final trained = {
    for (final log in logs) DateUtils.dateOnly(log.completedAt),
    DateUtils.dateOnly(now),
  };
  return [
    for (var weekday = 1; weekday <= 7; weekday++)
      trained.contains(DateTime(now.year, now.month, now.day - now.weekday + weekday)),
  ];
}
