import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';
import 'package:fit_tracker_app/core/widgets/empty_state_view.dart';
import 'package:fit_tracker_app/features/home/presentation/widgets/profile_sheet.dart';
import 'package:fit_tracker_app/features/nutrition/data/models/nutrition_models.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/controllers/nutrition_controller.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/screens/plan_form_screen.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/screens/recipe_screen.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/widgets/add_meal_sheet.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/widgets/adjustment_card.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/widgets/macro_summary.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/widgets/meal_card.dart';
import 'package:fit_tracker_app/features/tour/app_tour.dart';

/// Abre el formulario de dieta, pidiendo antes los datos de perfil que falten.
Future<void> openPlanForm(BuildContext context) async {
  final c = Get.find<NutritionController>();
  if (c.missingProfile.isNotEmpty) {
    await showProfileSheet(context);
    await c.load();
    if (c.missingProfile.isNotEmpty) return;
  }
  if (!context.mounted || !await ensureAiConsent(context)) return;
  await Get.to(() => const PlanFormScreen());
}

class NutritionScreen extends StatelessWidget {
  const NutritionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Nutrición'),
          bottom: const TabBar(tabs: [Tab(text: 'Hoy'), Tab(text: 'Mi dieta')]),
        ),
        floatingActionButton: FloatingActionButton.extended(
          key: TourTargets.addMeal,
          heroTag: 'fab_meal',
          onPressed: () => showAddMealSheet(context),
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          icon: const Icon(Icons.photo_camera_rounded),
          label: const Text('Registrar comida'),
        ),
        body: const TabBarView(children: [_TodayTab(), _PlanTab()]),
      ),
    );
  }
}

/// Estados de carga y error compartidos por ambas pestañas.
class _Loader extends StatelessWidget {
  final Widget Function(NutritionDay day) builder;

  const _Loader({required this.builder});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<NutritionController>();
    return Obx(() {
      final day = c.day.value;
      if (day == null) {
        if (c.isLoading.value) return const Center(child: CircularProgressIndicator());
        return EmptyStateView(
          icon: Icons.cloud_off_rounded,
          title: 'No pudimos cargar tus datos',
          subtitle: 'Revisa tu conexión.',
          action: TextButton(onPressed: c.load, child: const Text('Reintentar')),
        );
      }
      return RefreshIndicator(onRefresh: c.load, child: builder(day));
    });
  }
}

class _TodayTab extends StatelessWidget {
  const _TodayTab();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _Loader(
      builder: (day) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
        children: [
          AppCard(
            padding: const EdgeInsets.all(18),
            child: MacroSummary(totals: day.totals, targets: day.targets),
          ),
          const SizedBox(height: 12),
          const AdjustmentCard(compact: true),
          if (day.targets == null) ...[
            AppCard(
              onTap: () => openPlanForm(context),
              child: const Row(
                children: [
                  Icon(Icons.auto_awesome_rounded),
                  SizedBox(width: 12),
                  Expanded(
                      child: Text('Crea tu dieta para saber cuánto deberías comer al día.')),
                  Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
          ],
          if (day.targets == null) const SizedBox(height: 12),
          const _CoachCard(),
          const SizedBox(height: 20),
          Text('Comidas de hoy', style: theme.textTheme.titleMedium),
          const SizedBox(height: 10),
          if (day.meals.isEmpty)
            AppCard(
              child: Text(
                'Todavía no registras nada. Toma una foto de tu plato y te digo cómo vas.',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          for (final meal in day.meals) ...[
            MealCard(meal: meal),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 14),
          Text('Últimos 7 días', style: theme.textTheme.titleMedium),
          const SizedBox(height: 10),
          _WeekBars(week: day.week, target: day.targets?.calories),
        ],
      ),
    );
  }
}

class _WeekBars extends StatelessWidget {
  final List<DayCalories> week;
  final int? target;

  const _WeekBars({required this.week, this.target});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final max = week.fold(target ?? 1, (int m, d) => d.calories > m ? d.calories : m);
    return AppCard(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 130),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final d in week)
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(d.calories > 0 ? '${d.calories}' : '–',
                        style: theme.textTheme.labelSmall),
                    const SizedBox(height: 4),
                    Container(
                      width: 18,
                      height: 4 + 80 * d.calories / max,
                      decoration: BoxDecoration(
                        color: target != null && d.calories > target! * 1.1
                            ? AppColors.warning
                            : AppColors.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(DateFormat.E('es_ES').format(d.date),
                        style: theme.textTheme.labelSmall),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CoachCard extends StatefulWidget {
  const _CoachCard();

  @override
  State<_CoachCard> createState() => _CoachCardState();
}

class _CoachCardState extends State<_CoachCard> {
  final _question = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  Future<void> _ask([String? question]) async {
    if (!await ensureAiConsent(context) || !mounted) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    final error = await Get.find<NutritionController>().ask(question);
    if (!mounted) return;
    setState(() => _error = error);
    if (error == null) _question.clear();
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<NutritionController>();
    final theme = Theme.of(context);
    return AppCard(
      child: Obx(() {
        final answer = c.coach.value;
        final busy = c.isAsking.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Tu coach', style: theme.textTheme.titleMedium),
            if (answer != null) ...[
              const SizedBox(height: 8),
              Text(answer.answer, style: theme.textTheme.bodyMedium),
              for (final tip in answer.tips)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('• $tip', style: theme.textTheme.bodyMedium),
                ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: _question,
              enabled: !busy,
              maxLength: 500,
              textInputAction: TextInputAction.send,
              onSubmitted: (v) {
                if (v.trim().isNotEmpty) _ask(v.trim());
              },
              decoration: InputDecoration(
                counterText: '',
                hintText: 'Pregunta algo. Ej: ¿qué ceno hoy?',
                suffixIcon: IconButton(
                  tooltip: 'Enviar',
                  icon: const Icon(Icons.send_rounded),
                  onPressed: busy
                      ? null
                      : () {
                          final v = _question.text.trim();
                          if (v.isNotEmpty) _ask(v);
                        },
                ),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!, style: const TextStyle(color: AppColors.error)),
              ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: busy ? null : _ask,
              child: Text(busy ? 'Pensando…' : '¿Voy bien?'),
            ),
          ],
        );
      }),
    );
  }
}

class _PlanTab extends StatelessWidget {
  const _PlanTab();

  @override
  Widget build(BuildContext context) {
    final c = Get.find<NutritionController>();
    final theme = Theme.of(context);
    return _Loader(
      builder: (_) => Obx(() {
        final plan = c.plan.value;
        if (plan == null) {
          return EmptyStateView(
            icon: Icons.restaurant_menu_rounded,
            title: 'Aún no tienes dieta',
            subtitle: 'Se calcula con tu perfil y tu objetivo.',
            action: TextButton(
                onPressed: () => openPlanForm(context),
                child: const Text('Crear mi dieta')),
          );
        }
        final todayIndex = DateTime.now().weekday - 1;
        final t = plan.targets;
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${goalLabels[plan.goal]} · ${t.calories} kcal al día',
                      style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                      'Proteína ${t.protein.round()} g · Carbohidratos ${t.carbs.round()} g · Grasas ${t.fat.round()} g',
                      style: theme.textTheme.bodySmall),
                  if (plan.baseCalories != null && plan.baseCalories != t.calories) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Ajustada según tu progreso (empezó en ${plan.baseCalories} kcal)',
                      style: theme.textTheme.bodySmall?.copyWith(color: AppColors.brandText(context)),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Text(plan.summary, style: theme.textTheme.bodyMedium),
                  if (plan.adjustedAt != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Tu menú se armó antes del último ajuste: ajusta un poco las porciones o genera otra dieta.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            const AdjustmentCard(),
            for (final (i, day) in plan.days.indexed) ...[
              AppCard(
                padding: EdgeInsets.zero,
                child: ExpansionTile(
                  initiallyExpanded: i == todayIndex,
                  shape: const Border(),
                  title: Text(i == todayIndex ? '${day.day} · hoy' : day.day,
                      style: theme.textTheme.titleSmall),
                  children: [
                    for (final (j, meal) in day.meals.indexed)
                      ListTile(
                        onTap: () => openRecipe(context, plan, i, j),
                        title: Text('${meal.meal}: ${meal.title}'),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${meal.detail}\n${meal.calories} kcal · ${meal.protein} g proteína'),
                            const SizedBox(height: 6),
                            Text(
                              'Ver receta',
                              style: theme.textTheme.titleSmall
                                  ?.copyWith(color: AppColors.brandText(context)),
                            ),
                          ],
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (plan.tips.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Consejos', style: theme.textTheme.titleMedium),
              for (final tip in plan.tips)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('• $tip', style: theme.textTheme.bodyMedium),
                ),
            ],
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => openPlanForm(context),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Generar otra dieta'),
            ),
          ],
        );
      }),
    );
  }
}
