import 'package:flutter_test/flutter_test.dart';
import 'package:fit_tracker_app/features/workout/data/models/exercise_model.dart';
import 'package:fit_tracker_app/features/workout/domain/load_suggestion.dart';

LastSession session(double kg, List<int> reps, {bool tracked = true, int? rir}) => LastSession(sets: [
      for (final (i, r) in reps.indexed)
        LoggedSet(setNumber: i + 1, reps: r, weight: kg, repsTracked: tracked, rir: rir),
    ]);

void main() {
  const range = ExercisePivot(sets: 3, reps: 8, repsMax: 12);

  test('sin historial no sugiere nada', () {
    expect(suggestLoad(pivot: range, last: null), isNull);
    expect(suggestLoad(pivot: range, last: session(0, [10, 10, 10])), isNull);
  });

  test('tope del rango en todas las series: sube 2,5 kg', () {
    final s = suggestLoad(pivot: range, last: session(60, [12, 12, 12]), muscleGroup: 'Pecho')!;
    expect(s.action, LoadAction.increase);
    expect(s.weight, 62.5);
    expect(s.lastSummary, '60 kg × 12 · 12 · 12');
  });

  test('pierna pesada sube 5 kg y mancuerna ligera 1 kg', () {
    expect(suggestLoad(pivot: range, last: session(100, [12, 12, 12]), muscleGroup: 'Piernas')!.weight, 105);
    expect(suggestLoad(pivot: range, last: session(10, [12, 12, 12]), muscleGroup: 'Hombros')!.weight, 11);
  });

  test('dentro del rango: mantiene el peso', () {
    final s = suggestLoad(pivot: range, last: session(60, [12, 11, 10]))!;
    expect(s.action, LoadAction.repeat);
    expect(s.weight, 60);
  });

  test('menos series que las de la rutina no cuenta como completado', () {
    expect(suggestLoad(pivot: range, last: session(60, [12, 12]))!.action, LoadAction.repeat);
  });

  test('muy por debajo del mínimo: baja ~10 %', () {
    final s = suggestLoad(pivot: range, last: session(60, [5, 4, 4]))!;
    expect(s.action, LoadAction.decrease);
    expect(s.weight, 55);
  });

  test('datos de la app antigua: repite el peso sin inventar reps', () {
    final s = suggestLoad(pivot: range, last: session(60, [8, 8, 8], tracked: false))!;
    expect(s.action, LoadAction.repeat);
    expect(s.weight, 60);
    expect(s.lastSummary, '60 kg');
  });

  test('reps fijas sin rango', () {
    const fixed = ExercisePivot(sets: 3, reps: 5);
    expect(suggestLoad(pivot: fixed, last: session(80, [5, 5, 5]))!.weight, 82.5);
  });

  test('formatKg usa coma decimal', () {
    expect(formatKg(62.5), '62,5');
    expect(formatKg(60), '60');
  });

  test('en rango pero con 3 reps o más en reserva: sube', () {
    final s = suggestLoad(pivot: range, last: session(60, [9, 9, 9], rir: 3))!;
    expect(s.action, LoadAction.increase);
    expect(s.weight, 62.5);
  });

  test('en rango y al límite: repite el peso', () {
    final s = suggestLoad(pivot: range, last: session(60, [9, 8, 8], rir: 0))!;
    expect(s.action, LoadAction.repeat);
    expect(s.title, contains('fuiste al límite'));
  });

  test('semana de descarga: 15 % menos aunque tocara subir', () {
    final s = suggestLoad(pivot: range, last: session(60, [12, 12, 12]), deload: true)!;
    expect(s.action, LoadAction.deload);
    expect(s.weight, 50);
  });
}
