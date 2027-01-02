import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/features/workout/data/models/goal_model.dart';

class GoalCard extends StatelessWidget {
  final Goal goal;
  final ValueChanged<int> onDelete;

  const GoalCard({
    super.key,
    required this.goal,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isWeekly = goal.type == 'workouts_weekly';
    final typeLabel = isWeekly ? 'Entrenamientos por semana' : 'Peso objetivo';
    final target = goal.targetValue;
    final current = goal.currentValue;
    final number = NumberFormat('0.#', 'es_ES');
    final progress = isWeekly
        ? (current / target).clamp(0.0, 1.0)
        : 0.5;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(typeLabel, style: Theme.of(context).textTheme.titleSmall)),
                IconButton(
                  tooltip: 'Eliminar meta',
                  icon: Icon(Icons.delete_outline,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      size: 20),
                  onPressed: () => onDelete(goal.id),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              isWeekly
                  ? '${target.round()} ${target.round() == 1 ? 'sesión' : 'sesiones'}'
                  : '${number.format(target)} kg',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.grey.shade200,
              color: AppColors.primary,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Actual: ${number.format(current)}',
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 13),
                ),
                Text(
                  '${(progress * 100).toInt()}%',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.brandText(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
