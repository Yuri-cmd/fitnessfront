import 'package:flutter/material.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/theme/app_radii.dart';
import 'package:fit_tracker_app/features/wiki/presentation/screens/exercise_detail_screen.dart';
import 'package:fit_tracker_app/features/workout/data/models/exercise_model.dart';
import 'package:get/get.dart';

class ExerciseCard extends StatelessWidget {
  final Exercise exercise;

  const ExerciseCard({super.key, required this.exercise});

  @override
  Widget build(BuildContext context) {
    final muscle = exercise.muscleGroup;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg)),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => Get.to(() => ExerciseDetailScreen(exercise: exercise)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.fitness_center,
              color: AppColors.brandText(context), size: 20),
        ),
        title: Text(
          exercise.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: muscle != null && muscle.isNotEmpty
            ? Text(
                [muscle, exercise.equipmentLabel].whereType<String>().join(' · '),
                style: TextStyle(
                  color: AppColors.brandText(context),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              )
            : null,
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
      ),
    );
  }
}
