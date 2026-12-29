import 'package:flutter/material.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/features/nutrition/data/models/nutrition_models.dart';

/// Anillo de calorías y barras de macros. Sin metas solo muestra lo consumido.
class MacroSummary extends StatelessWidget {
  final Macros totals;
  final Macros? targets;

  const MacroSummary({super.key, required this.totals, this.targets});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final goal = targets?.calories ?? 0;
    final remaining = goal - totals.calories;
    final over = goal > 0 && remaining < 0;

    return Row(
      children: [
        SizedBox(
          width: 112,
          height: 112,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CircularProgressIndicator(
                value: goal > 0 ? (totals.calories / goal).clamp(0.0, 1.0) : 0,
                strokeWidth: 10,
                strokeCap: StrokeCap.round,
                color: over ? AppColors.warning : AppColors.primary,
                backgroundColor: theme.colorScheme.onSurface.withValues(alpha: 0.08),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${goal > 0 ? remaining.abs() : totals.calories}',
                    style: theme.textTheme.headlineMedium,
                  ),
                  Text(
                    goal == 0 ? 'kcal' : (over ? 'kcal de más' : 'kcal libres'),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            children: [
              _MacroBar('Proteína', totals.protein, targets?.protein, AppColors.protein),
              const SizedBox(height: 10),
              _MacroBar('Carbohidratos', totals.carbs, targets?.carbs, AppColors.carbs),
              const SizedBox(height: 10),
              _MacroBar('Grasas', totals.fat, targets?.fat, AppColors.fat),
            ],
          ),
        ),
      ],
    );
  }
}

class _MacroBar extends StatelessWidget {
  final String label;
  final double value;
  final double? target;
  final Color color;

  const _MacroBar(this.label, this.value, this.target, this.color);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final goal = target ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label,
                  overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
            ),
            Text(
              goal > 0 ? '${value.round()} / ${goal.round()} g' : '${value.round()} g',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        LinearProgressIndicator(
          value: goal > 0 ? (value / goal).clamp(0.0, 1.0) : 0,
          minHeight: 6,
          borderRadius: BorderRadius.circular(6),
          color: color,
          backgroundColor: color.withValues(alpha: 0.14),
        ),
      ],
    );
  }
}
