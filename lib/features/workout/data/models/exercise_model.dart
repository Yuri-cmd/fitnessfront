class ExercisePivot {
  final int sets;
  final int reps;
  final int? repsMax;
  final int warmupSets;
  final String? warmupReps;
  final int? supersetGroup;
  final int restSeconds;

  const ExercisePivot({
    required this.sets,
    required this.reps,
    this.repsMax,
    this.warmupSets = 0,
    this.warmupReps,
    this.supersetGroup,
    this.restSeconds = 90,
  });

  factory ExercisePivot.fromJson(Map<String, dynamic> json) => ExercisePivot(
        sets: (json['sets'] as num).toInt(),
        reps: (json['reps'] as num).toInt(),
        repsMax: json['reps_max'] != null ? (json['reps_max'] as num).toInt() : null,
        warmupSets: json['warmup_sets'] != null ? (json['warmup_sets'] as num).toInt() : 0,
        warmupReps: json['warmup_reps'] as String?,
        supersetGroup: json['superset_group'] != null ? (json['superset_group'] as num).toInt() : null,
        restSeconds: json['rest_seconds'] != null ? (json['rest_seconds'] as num).toInt() : 90,
      );

  Map<String, dynamic> toJson() => {
        'sets': sets,
        'reps': reps,
        'reps_max': repsMax,
        'warmup_sets': warmupSets,
        'warmup_reps': warmupReps,
        'superset_group': supersetGroup,
        'rest_seconds': restSeconds,
      };

  /// "8-12" when repsMax is set, otherwise "12".
  String get repsDisplay => repsMax != null ? '$reps-$repsMax' : '$reps';

  int get totalSets => warmupSets + sets;
}

/// Cómo hacer un ejercicio, según su patrón de movimiento.
class ExerciseTechnique {
  final String label;
  final List<String> steps;
  final List<String> mistakes;

  const ExerciseTechnique({required this.label, required this.steps, required this.mistakes});

  factory ExerciseTechnique.fromJson(Map<String, dynamic> json) => ExerciseTechnique(
        label: json['label'] as String? ?? '',
        steps: (json['steps'] as List<dynamic>? ?? []).cast<String>(),
        mistakes: (json['mistakes'] as List<dynamic>? ?? []).cast<String>(),
      );
}

class Exercise {
  final int id;
  final String name;
  final String? muscleGroup;
  final ExercisePivot? pivot;

  /// barbell, dumbbell, machine, cable o bodyweight. Solo viene en el catálogo.
  final String? equipment;
  final String? videoUrl;
  final ExerciseTechnique? technique;

  /// Ids de ejercicios que trabajan lo mismo.
  final List<int> alternatives;

  const Exercise({
    required this.id,
    required this.name,
    this.muscleGroup,
    this.pivot,
    this.equipment,
    this.videoUrl,
    this.technique,
    this.alternatives = const [],
  });

  factory Exercise.fromJson(Map<String, dynamic> json) => Exercise(
        id: json['id'] as int,
        name: json['name'] as String,
        muscleGroup: json['muscle_group'] as String?,
        pivot: json['pivot'] != null
            ? ExercisePivot.fromJson(json['pivot'] as Map<String, dynamic>)
            : null,
        equipment: json['equipment'] as String?,
        videoUrl: json['video_url'] as String?,
        technique: json['technique'] is Map<String, dynamic>
            ? ExerciseTechnique.fromJson(json['technique'] as Map<String, dynamic>)
            : null,
        alternatives: (json['alternatives'] as List<dynamic>? ?? [])
            .map((id) => (id as num).toInt())
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'muscle_group': muscleGroup,
        'pivot': pivot?.toJson(),
      };

  /// El mismo ejercicio con las series y reps de otra rutina.
  Exercise withPivot(ExercisePivot? pivot) => Exercise(
        id: id,
        name: name,
        muscleGroup: muscleGroup,
        pivot: pivot,
        equipment: equipment,
        videoUrl: videoUrl,
        technique: technique,
        alternatives: alternatives,
      );

  String? get equipmentLabel => switch (equipment) {
        'barbell' => 'Barra',
        'dumbbell' => 'Mancuernas',
        'machine' => 'Máquina',
        'cable' => 'Polea',
        'bodyweight' => 'Peso corporal',
        _ => null,
      };
}
