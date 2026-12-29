class ProgramExercise {
  final String name;
  final int sets;
  final int reps;
  final int repsMax;

  const ProgramExercise(
      {required this.name, required this.sets, required this.reps, required this.repsMax});

  factory ProgramExercise.fromJson(Map<String, dynamic> json) => ProgramExercise(
        name: json['name'] as String,
        sets: (json['sets'] as num).toInt(),
        reps: (json['reps'] as num).toInt(),
        repsMax: (json['reps_max'] as num).toInt(),
      );
}

/// Programa listo para empezar: un conjunto de rutinas ya armadas.
class TrainingProgram {
  final String key;
  final String name;
  final String level;
  final String schedule;
  final String description;
  final int daysPerWeek;
  final List<({String name, List<ProgramExercise> exercises})> routines;

  const TrainingProgram({
    required this.key,
    required this.name,
    required this.level,
    required this.schedule,
    required this.description,
    required this.daysPerWeek,
    required this.routines,
  });

  factory TrainingProgram.fromJson(Map<String, dynamic> json) => TrainingProgram(
        key: json['key'] as String,
        name: json['name'] as String,
        level: json['level'] as String,
        schedule: json['schedule'] as String,
        description: json['description'] as String,
        daysPerWeek: (json['days_per_week'] as num).toInt(),
        routines: [
          for (final r in json['routines'] as List<dynamic>)
            (
              name: (r as Map<String, dynamic>)['name'] as String,
              exercises: (r['exercises'] as List<dynamic>)
                  .map((e) => ProgramExercise.fromJson(e as Map<String, dynamic>))
                  .toList(),
            ),
        ],
      );
}

/// Estancamientos y semana de descarga.
class TrainingStatus {
  final DateTime? deloadUntil;
  final bool suggestDeload;
  final String? message;

  /// Nombres de los ejercicios que no progresan.
  final List<String> stalled;

  const TrainingStatus({
    this.deloadUntil,
    this.suggestDeload = false,
    this.message,
    this.stalled = const [],
  });

  factory TrainingStatus.fromJson(Map<String, dynamic> json) => TrainingStatus(
        deloadUntil: DateTime.tryParse(json['deload_until'] as String? ?? ''),
        suggestDeload: json['suggest_deload'] == true,
        message: json['message'] as String?,
        stalled: [
          for (final s in json['stalled'] as List<dynamic>? ?? [])
            (s as Map<String, dynamic>)['name'] as String,
        ],
      );

  bool get isDeloading => deloadUntil != null;

  /// Identifica la propuesta para no repetirla si se descarta.
  String get signature => stalled.join('|');
}
