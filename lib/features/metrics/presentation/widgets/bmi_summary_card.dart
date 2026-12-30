import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/theme/app_radii.dart';
import 'package:fit_tracker_app/features/metrics/presentation/controllers/fitness_controller.dart';

class BmiSummaryCard extends StatelessWidget {
  const BmiSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<FitnessController>();
    return Obx(() => Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppRadii.lg),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _MetricItem('Peso actual',
                  c.weight.value != null ? '${c.weight.value} kg' : '?'),
              _MetricItem(
                  'IMC', c.bmi.value?.toStringAsFixed(1) ?? '--'),
              _MetricItem(
                  c.goalWeight.value != null ? 'Para tu meta' : 'Meta',
                  _goalText(c)),
            ],
          ),
        ));
  }
}

/// Distancia al peso objetivo del perfil; sin objetivo, invita a definirlo.
String _goalText(FitnessController c) {
  final goal = c.goalWeight.value;
  final weight = c.weight.value;
  if (goal == null || weight == null) return 'Sin definir';
  final diff = weight - goal;
  if (diff.abs() < 0.1) return '¡Logrado!';
  return '${diff > 0 ? '-' : '+'}${diff.abs().toStringAsFixed(1)} kg';
}

class _MetricItem extends StatelessWidget {
  final String label;
  final String value;
  const _MetricItem(this.label, this.value);

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.brandText(context)
                      : AppColors.primaryStrong)),
        ],
      );
}
