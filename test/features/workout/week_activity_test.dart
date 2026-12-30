import 'package:flutter_test/flutter_test.dart';
import 'package:fit_tracker_app/features/workout/data/models/workout_log_model.dart';
import 'package:fit_tracker_app/features/workout/domain/week_activity.dart';

/// Días marcados, de lunes a domingo, con los entrenamientos en [days] de junio de 2026.
/// El lunes 1 empieza la semana.
String _week(DateTime now, List<DateTime> days) =>
    trainedDaysThisWeek([for (final d in days) WorkoutLog(completedAt: d)], now)
        .map((trained) => trained ? '1' : '0')
        .join();

void main() {
  test('hoy cuenta aunque la sesión no se haya guardado', () {
    expect(_week(DateTime(2026, 6, 1, 9), []), '1000000');
    expect(_week(DateTime(2026, 6, 7, 23, 59), []), '0000001');
  });

  test('marca cada día entrenado una vez', () {
    final days = [DateTime(2026, 6, 1, 7), DateTime(2026, 6, 1, 20), DateTime(2026, 6, 3, 23, 59)];
    expect(_week(DateTime(2026, 6, 5, 10), days), '1010100');
  });

  test('no mezcla otras semanas, ni al cambiar de mes', () {
    expect(_week(DateTime(2026, 6, 1, 9), [DateTime(2026, 5, 31, 22), DateTime(2026, 5, 25)]), '1000000');
    expect(_week(DateTime(2026, 7, 1, 9), [DateTime(2026, 6, 28), DateTime(2026, 6, 29)]), '1010000');
  });
}
