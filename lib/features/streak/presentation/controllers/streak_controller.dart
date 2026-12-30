import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:fit_tracker_app/features/streak/data/services/streak_service.dart';

class StreakController extends GetxController {
  final StreakService _streakService;

  StreakController(this._streakService);

  final workoutStreak = 0.obs;
  final waterStreak = 0.obs;
  final bestWorkoutStreak = 0.obs;
  final bestWaterStreak = 0.obs;
  final isLoading = false.obs;

  /// Días en que toca entrenar (1 = lunes). Vacío si el usuario no los eligió.
  final trainingDays = <int>[].obs;

  /// Último día para recuperar el entrenamiento que se saltó. Null si no le falta ninguno.
  final recoverUntil = Rxn<DateTime>();

  /// Último día entrenado (AAAA-MM-DD).
  String? _lastWorkout;

  /// Racha al terminar un entrenamiento ahora: cada día suma una sola vez.
  int get afterWorkout {
    final trainedToday = _lastWorkout == DateFormat('yyyy-MM-dd').format(DateTime.now());
    return trainedToday ? workoutStreak.value : workoutStreak.value + 1;
  }

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    try {
      final response = await _streakService.getStreaks();
      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        workoutStreak.value = (data['workout_streak'] as num).toInt();
        waterStreak.value = (data['water_streak'] as num).toInt();
        bestWorkoutStreak.value =
            (data['best_workout_streak'] as num).toInt();
        bestWaterStreak.value = (data['best_water_streak'] as num).toInt();
        trainingDays.assignAll((data['training_days'] as List<dynamic>).cast<int>());
        _lastWorkout = data['last_workout_date'] as String?;
        final until = data['recover_until'] as String?;
        recoverUntil.value = until == null ? null : DateTime.parse(until);
      }
    } catch (e, st) {
      debugPrint('StreakController.load error: $e\n$st');
    }
    isLoading.value = false;
  }
}
