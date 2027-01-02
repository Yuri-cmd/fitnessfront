import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';
import 'package:fit_tracker_app/features/nutrition/data/models/nutrition_models.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/controllers/nutrition_controller.dart';

/// Revisión quincenal de calorías. En «Hoy» solo aparece cuando hay algo que
/// decidir ([compact]); en «Mi dieta» siempre, con su estado.
class AdjustmentCard extends StatelessWidget {
  final bool compact;

  const AdjustmentCard({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<NutritionController>();
    return Obx(() {
      final a = c.adjustment.value;
      if (a == null) return const SizedBox.shrink();
      if (compact && (!a.needsAttention || c.adjustmentDismissed.value)) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: _Body(adjustment: a, compact: compact),
      );
    });
  }
}

class _Body extends StatelessWidget {
  final CalorieAdjustment adjustment;
  final bool compact;

  const _Body({required this.adjustment, required this.compact});

  (IconData, Color) _style(BuildContext context) => switch (adjustment.status) {
        'adjust' => (
            adjustment.delta > 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
            AppColors.brandText(context)
          ),
        'on_track' => (Icons.check_circle_outline_rounded, AppColors.brandText(context)),
        'adherence' || 'limit' => (Icons.info_outline_rounded, AppColors.warning),
        _ => (Icons.schedule_rounded, AppColors.secondary),
      };

  Future<void> _apply(BuildContext context) async {
    final c = Get.find<NutritionController>();
    final error = await c.applyAdjustment();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(error ??
          'Listo: tu nueva meta es ${c.plan.value?.targets.calories ?? adjustment.newTargets?.calories} kcal al día.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.6);
    final (icon, color) = _style(context);
    final a = adjustment;
    final t = a.newTargets;
    final c = Get.find<NutritionController>();

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Revisión de calorías',
                        style: theme.textTheme.labelMedium?.copyWith(color: muted)),
                    Text(a.title, style: theme.textTheme.titleMedium),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(a.message, style: theme.textTheme.bodyMedium?.copyWith(height: 1.35)),
          if (t != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(TextSpan(children: [
                    TextSpan(text: '${a.calories} kcal', style: TextStyle(color: muted)),
                    const TextSpan(text: '  →  '),
                    TextSpan(
                        text: '${t.calories} kcal',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    TextSpan(
                        text: '  (${a.delta > 0 ? '+' : '−'}${a.delta.abs()})',
                        style: TextStyle(color: color, fontWeight: FontWeight.w700)),
                  ])),
                  const SizedBox(height: 2),
                  Text(
                    'Proteína ${t.protein.round()} g · Carbohidratos ${t.carbs.round()} g · Grasas ${t.fat.round()} g',
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  ),
                ],
              ),
            ),
          ],
          if (a.status == 'adjust') ...[
            const SizedBox(height: 12),
            Obx(() {
              final busy = c.isApplying.value;
              return OverflowBar(
                alignment: compact ? MainAxisAlignment.spaceBetween : MainAxisAlignment.end,
                overflowAlignment: OverflowBarAlignment.end,
                children: [
                  if (compact)
                    TextButton(
                      onPressed: busy ? null : c.dismissAdjustment,
                      child: const Text('Ahora no'),
                    ),
                  ElevatedButton(
                    onPressed: busy ? null : () => _apply(context),
                    child: Text(busy ? 'Aplicando…' : 'Aplicar nueva meta'),
                  ),
                ],
              );
            }),
          ] else if (compact) ...[
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: c.dismissAdjustment,
                child: const Text('Entendido'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
