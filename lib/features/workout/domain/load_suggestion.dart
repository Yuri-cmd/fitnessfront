import 'package:fit_tracker_app/features/workout/data/models/exercise_model.dart';

/// Una serie efectiva registrada en una sesión anterior.
class LoggedSet {
  final int setNumber;
  final int reps;
  final double weight;

  /// false en series guardadas por versiones antiguas de la app, que enviaban
  /// el objetivo de la rutina en vez de las reps hechas.
  final bool repsTracked;

  /// Repeticiones en reserva (3 = 3 o más). Nulo si no se anotó.
  final int? rir;

  const LoggedSet({
    required this.setNumber,
    required this.reps,
    required this.weight,
    required this.repsTracked,
    this.rir,
  });

  factory LoggedSet.fromJson(Map<String, dynamic> json) => LoggedSet(
        setNumber: (json['set_number'] as num).toInt(),
        reps: (json['reps'] as num).toInt(),
        weight: (json['weight_kg'] as num).toDouble(),
        repsTracked: json['reps_tracked'] == true,
        rir: (json['rir'] as num?)?.toInt(),
      );
}

/// Las series efectivas de la última vez que se hizo un ejercicio.
class LastSession {
  final DateTime? date;
  final List<LoggedSet> sets;

  const LastSession({this.date, required this.sets});

  factory LastSession.fromJson(Map<String, dynamic> json) => LastSession(
        date: json['date'] != null
            ? DateTime.tryParse(json['date'] as String)?.toLocal()
            : null,
        sets: (json['sets'] as List<dynamic>)
            .map((s) => LoggedSet.fromJson(s as Map<String, dynamic>))
            .toList(),
      );

  /// Reps de la serie [setNumber] (1 = primera efectiva), si se registraron.
  int? repsForSet(int setNumber) {
    for (final s in sets) {
      if (s.setNumber == setNumber && s.repsTracked) return s.reps;
    }
    return null;
  }
}

enum LoadAction { increase, repeat, decrease, deload }

class LoadSuggestion {
  final LoadAction action;
  final double weight;
  final String title;

  /// Resumen de la última sesión, p. ej. "60 kg × 12 · 12 · 11".
  final String lastSummary;

  const LoadSuggestion({
    required this.action,
    required this.weight,
    required this.title,
    required this.lastSummary,
  });
}

const _lowerBody = [
  'pierna', 'cuádr', 'cuadr', 'isquio', 'femoral', 'glúte', 'glute',
];

/// Cuánto subir según el peso y el grupo muscular: los ejercicios de pierna
/// toleran saltos mayores y las mancuernas ligeras, menores.
double loadIncrement(double weight, String? muscleGroup) {
  final group = (muscleGroup ?? '').toLowerCase();
  final isLower = _lowerBody.any(group.contains);
  if (weight <= 12) return 1;
  if (isLower && weight >= 40) return 5;
  return 2.5;
}

double _roundTo(double value, double step) =>
    (value / step).round() * step;

String formatKg(double kg) {
  final s = kg == kg.roundToDouble()
      ? kg.toStringAsFixed(0)
      : kg.toStringAsFixed(kg * 2 == (kg * 2).roundToDouble() ? 1 : 2);
  return s.replaceAll('.', ',');
}

/// Doble progresión: con el mismo peso se suben reps hasta el tope del rango
/// en todas las series; entonces se sube el peso y se vuelve al mínimo.
/// Las reps en reserva (RIR) afinan la decisión y [deload] aligera la carga.
LoadSuggestion? suggestLoad({
  required ExercisePivot pivot,
  required LastSession? last,
  String? muscleGroup,
  bool deload = false,
}) {
  if (last == null) return null;
  final weighted = last.sets.where((s) => s.weight > 0).toList();
  if (weighted.isEmpty) return null;

  final top = weighted.map((s) => s.weight).reduce((a, b) => a > b ? a : b);
  final atTop = weighted.where((s) => s.weight == top).toList();
  final minReps = pivot.reps;
  final maxReps = pivot.repsMax ?? pivot.reps;

  final tracked = atTop.every((s) => s.repsTracked);
  final summary = tracked
      ? '${formatKg(top)} kg × ${atTop.map((s) => s.reps).join(' · ')}'
      : '${formatKg(top)} kg';

  if (deload) {
    final light = _roundTo(top * 0.85, top > 20 ? 2.5 : 0.5);
    return LoadSuggestion(
      action: LoadAction.deload,
      weight: light,
      title: 'Descarga: usa ${formatKg(light)} kg y termina con facilidad',
      lastSummary: summary,
    );
  }

  if (!tracked) {
    return LoadSuggestion(
      action: LoadAction.repeat,
      weight: top,
      title: 'Empieza con ${formatKg(top)} kg y registra tus reps',
      lastSummary: summary,
    );
  }

  final allAtTop = atTop.length >= pivot.sets &&
      atTop.every((s) => s.reps >= maxReps);
  // Todas las series en rango y con 3 o más reps en reserva: el peso quedó corto.
  final tooEasy = atTop.length >= pivot.sets &&
      atTop.every((s) => s.reps >= minReps && (s.rir ?? 0) >= 3);
  if (allAtTop || tooEasy) {
    final next = _roundTo(top + loadIncrement(top, muscleGroup), 0.5);
    return LoadSuggestion(
      action: LoadAction.increase,
      weight: next,
      title: 'Sube a ${formatKg(next)} kg',
      lastSummary: summary,
    );
  }

  // Muy por debajo del rango en la primera serie: el peso es demasiado.
  if (atTop.first.reps < minReps - 2 && top > 5) {
    final step = loadIncrement(top, muscleGroup);
    final lower = _roundTo(top * 0.9, step >= 2.5 ? 2.5 : 0.5);
    if (lower < top) {
      return LoadSuggestion(
        action: LoadAction.decrease,
        weight: lower,
        title: 'Baja a ${formatKg(lower)} kg para hacer $minReps reps',
        lastSummary: summary,
      );
    }
  }

  final toFailure = atTop.every((s) => s.rir == 0);
  return LoadSuggestion(
    action: LoadAction.repeat,
    weight: top,
    title: toFailure
        ? 'Repite ${formatKg(top)} kg: la última vez fuiste al límite'
        : 'Mantén ${formatKg(top)} kg y suma 1 rep',
    lastSummary: summary,
  );
}
