import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/theme/app_radii.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';
import 'package:fit_tracker_app/features/nutrition/data/models/nutrition_models.dart';
import 'package:fit_tracker_app/features/nutrition/data/services/nutrition_service.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/controllers/nutrition_controller.dart';

const mealTypeLabels = {
  'breakfast': 'Desayuno',
  'lunch': 'Almuerzo',
  'dinner': 'Cena',
  'snack': 'Snack',
};

({String label, Color color}) _verdict(String verdict) => switch (verdict) {
      'good' => (label: 'Vas bien', color: const Color(0xFF4E9A2E)),
      'improve' => (label: 'A mejorar', color: AppColors.error),
      _ => (label: 'Regular', color: AppColors.warning),
    };

class MealCard extends StatelessWidget {
  final Meal meal;

  const MealCard({super.key, required this.meal});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final verdict = _verdict(meal.verdict);
    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => _MealDetail(meal: meal),
      ),
      child: Row(
        children: [
          _MealImage(meal: meal, size: 60),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(meal.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(
                  '${mealTypeLabels[meal.type]} · ${meal.macros.calories} kcal',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  '● ${verdict.label} · ${meal.score}/10',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: verdict.color, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}

class _MealImage extends StatelessWidget {
  final Meal meal;
  final double size;

  const _MealImage({required this.meal, required this.size});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: size,
      color: AppColors.primary.withValues(alpha: 0.16),
      child: const Icon(Icons.restaurant_rounded),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.sm),
      child: meal.hasPhoto
          ? Image.network(
              NutritionService.photoUrl(meal.id),
              headers: Get.find<NutritionController>().photoHeaders,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => placeholder,
            )
          : placeholder,
    );
  }
}

class _MealDetail extends StatelessWidget {
  final Meal meal;

  const _MealDetail({required this.meal});

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('¿Eliminar comida?'),
        content: Text('Se quitará "${meal.name}" de tu registro de hoy.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancelar')),
          TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Eliminar', style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    final error = await Get.find<NutritionController>().deleteMeal(meal.id);
    if (error != null) messenger.showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final verdict = _verdict(meal.verdict);
    final m = meal.macros;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (meal.hasPhoto) ...[
            Center(child: _MealImage(meal: meal, size: 220)),
            const SizedBox(height: 16),
          ],
          Row(
            children: [
              Expanded(child: Text(meal.name, style: theme.textTheme.headlineSmall)),
              _FavoriteButton(meal: meal),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${m.calories} kcal · P ${m.protein.round()} g · C ${m.carbs.round()} g · G ${m.fat.round()} g',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: verdict.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${verdict.label} · ${meal.score}/10',
                    style: theme.textTheme.titleSmall?.copyWith(color: verdict.color)),
                if (meal.feedback.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(meal.feedback, style: theme.textTheme.bodyMedium),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (final item in meal.items)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(item.name),
              subtitle: Text(item.portion),
              trailing: Text('${item.calories} kcal'),
            ),
          Text('Valores estimados por IA a partir de tu foto o descripción.',
              style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: () => _delete(context),
            icon: const Icon(Icons.delete_outline, color: AppColors.error),
            label: const Text('Eliminar', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}

class _FavoriteButton extends StatefulWidget {
  final Meal meal;
  const _FavoriteButton({required this.meal});

  @override
  State<_FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<_FavoriteButton> {
  final c = Get.find<NutritionController>();
  bool _busy = false;
  String? _error;

  Future<void> _toggle() async {
    setState(() => _busy = true);
    final error = await c.toggleFavorite(widget.meal);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final saved = c.favoriteNamed(widget.meal.name) != null;
      return IconButton(
        // La hoja tapa los avisos de la pantalla: el error se muestra en el botón.
        tooltip: _error ?? (saved ? 'Quitar de favoritas' : 'Guardar en favoritas'),
        onPressed: _busy ? null : _toggle,
        icon: Icon(
          _error != null
              ? Icons.sync_problem_rounded
              : saved
                  ? Icons.star_rounded
                  : Icons.star_outline_rounded,
          color: _error != null
              ? AppColors.error
              : saved
                  ? AppColors.gold
                  : null,
          size: 28,
        ),
      );
    });
  }
}
