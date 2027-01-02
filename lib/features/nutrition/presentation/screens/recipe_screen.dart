import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';
import 'package:fit_tracker_app/core/widgets/app_pill.dart';
import 'package:fit_tracker_app/core/widgets/empty_state_view.dart';
import 'package:fit_tracker_app/features/nutrition/data/models/nutrition_models.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/controllers/nutrition_controller.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/widgets/add_meal_sheet.dart';

/// Abre la receta de un plato del menú. La primera vez la escribe la IA, con permiso.
Future<void> openRecipe(BuildContext context, DietPlan plan, int day, int meal) async {
  if (plan.days[day].meals[meal].recipe == null && !await ensureAiConsent(context)) return;
  await Get.to(() => RecipeScreen(plan: plan, day: day, meal: meal));
}

/// La receta como texto, para mandarla o llevarla al mercado.
String recipeText(PlanMeal meal, Recipe recipe, int people) => [
      '${meal.title} (${_portions(people)})',
      '',
      'Ingredientes',
      for (final i in recipe.ingredients) '• ${i.name}: ${i.amountFor(people)}',
      '',
      'Preparación',
      for (final (n, step) in recipe.steps.indexed) '${n + 1}. $step',
      '',
      'Receta de mi dieta en Power Stack',
    ].join('\n');

String _portions(int people) => people == 1 ? '1 persona' : '$people personas';

class RecipeScreen extends StatefulWidget {
  final DietPlan plan;

  /// Posición del plato en el menú.
  final int day;
  final int meal;

  const RecipeScreen({super.key, required this.plan, required this.day, required this.meal});

  @override
  State<RecipeScreen> createState() => _RecipeScreenState();
}

class _RecipeScreenState extends State<RecipeScreen> {
  static const _peopleKey = 'recipe_people';
  static const _maxPeople = 12;

  PlanMeal get _meal => widget.plan.days[widget.day].meals[widget.meal];

  /// Ingredientes que ya tiene a mano y pasos que ya hizo.
  final _ready = <int>{};
  final _done = <int>{};
  int _people = 1;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _restorePeople();
    if (_meal.recipe == null) _load();
  }

  Future<void> _restorePeople() async {
    final saved = (await SharedPreferences.getInstance()).getInt(_peopleKey);
    if (saved != null && mounted) setState(() => _people = saved);
  }

  Future<void> _changePeople(int change) async {
    HapticFeedback.selectionClick();
    setState(() => _people += change);
    await (await SharedPreferences.getInstance()).setInt(_peopleKey, _people);
  }

  Future<void> _load({bool another = false}) async {
    setState(() => _loading = true);
    final error = await Get.find<NutritionController>()
        .loadRecipe(widget.plan, widget.day, widget.meal, another: another);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = error;
      if (error == null) {
        _ready.clear();
        _done.clear();
      }
    });
  }

  Future<void> _another() async {
    if (!await ensureAiConsent(context) || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    await _load(another: true);
    if (!mounted) return;
    // La receta nueva aparece arriba; quien tocó el botón está al final de la pantalla.
    messenger.showSnackBar(SnackBar(content: Text(_error ?? 'Listo, esta es otra forma de prepararlo.')));
    if (_error == null) {
      PrimaryScrollController.of(context)
          .animateTo(0, duration: const Duration(milliseconds: 400), curve: Curves.easeOut);
    }
  }

  void _toggle(Set<int> marked, int index) {
    HapticFeedback.selectionClick();
    setState(() => marked.remove(index) || marked.add(index));
  }

  void _share(BuildContext button) {
    final box = button.findRenderObject()! as RenderBox;
    Share.share(
      recipeText(_meal, _meal.recipe!, _people),
      sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
    );
  }

  @override
  Widget build(BuildContext context) {
    final recipe = _meal.recipe;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Receta'),
        actions: [
          if (recipe != null)
            Builder(
              builder: (button) => IconButton(
                tooltip: 'Compartir receta',
                icon: const Icon(Icons.ios_share),
                onPressed: () => _share(button),
              ),
            ),
        ],
      ),
      body: recipe != null
          ? _content(context, recipe)
          : _loading
              ? _Writing(title: _meal.title)
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: EmptyStateView(
                    icon: Icons.soup_kitchen_outlined,
                    title: 'No pudimos traer la receta',
                    subtitle: _error ?? '',
                    action: TextButton(onPressed: _load, child: const Text('Reintentar')),
                  ),
                ),
    );
  }

  Widget _content(BuildContext context, Recipe recipe) {
    final theme = Theme.of(context);
    final finished = _done.length == recipe.steps.length;
    final tips = [
      if (_people > 1 && recipe.batchTip.isNotEmpty) (Icons.groups_rounded, recipe.batchTip),
      for (final tip in recipe.tips) (Icons.lightbulb_outline_rounded, tip),
    ];
    return ListView(
      primary: true,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text('${_meal.meal} · ${widget.plan.days[widget.day].day}', style: theme.textTheme.bodySmall),
        const SizedBox(height: 4),
        Text(_meal.title, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AppPill(
              icon: Icons.schedule_rounded,
              label: '${recipe.minutes} min',
              color: AppColors.secondary,
            ),
            AppPill(
              icon: Icons.signal_cellular_alt_rounded,
              label: recipe.difficulty,
              color: AppColors.supersetAccent,
            ),
            AppPill(
              icon: Icons.local_fire_department_rounded,
              label: '${_meal.calories} kcal',
              color: AppColors.warning,
            ),
            AppPill(
              icon: Icons.egg_alt_rounded,
              label: '${_meal.protein} g de proteína',
              color: AppColors.protein,
            ),
          ],
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('¿Para cuántas personas?', style: theme.textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      _people == 1 ? 'Solo tu porción' : '$_people porciones de ${_meal.calories} kcal',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _StepperButton(
                icon: Icons.remove_rounded,
                tooltip: 'Una persona menos',
                onPressed: _people > 1 ? () => _changePeople(-1) : null,
              ),
              SizedBox(
                width: 40,
                child: _Popping('$_people',
                    align: Alignment.center, style: theme.textTheme.headlineSmall),
              ),
              _StepperButton(
                icon: Icons.add_rounded,
                tooltip: 'Una persona más',
                onPressed: _people < _maxPeople ? () => _changePeople(1) : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Section(
          title: 'Ingredientes',
          hint: 'Toca los que ya tienes a mano.',
          children: [
            for (final (i, ingredient) in recipe.ingredients.indexed)
              _Tickable(
                ticked: _ready.contains(i),
                onTap: () => _toggle(_ready, i),
                text: ingredient.name,
                trailing: _Popping(ingredient.amountFor(_people),
                    align: Alignment.centerRight, style: theme.textTheme.titleSmall),
              ),
          ],
        ),
        const SizedBox(height: 12),
        _Section(
          title: 'Preparación',
          hint: 'Toca cada paso al terminarlo.',
          children: [
            for (final (i, step) in recipe.steps.indexed)
              _Tickable(
                number: i + 1,
                ticked: _done.contains(i),
                onTap: () => _toggle(_done, i),
                text: step,
              ),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              child: finished
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: Text(
                        '¡Listo, buen provecho!',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(color: AppColors.brandText(context)),
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
        if (tips.isNotEmpty) ...[
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Consejos', style: theme.textTheme.titleMedium),
                for (final (icon, text) in tips) _Tip(icon: icon, text: text),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _loading ? null : _another,
          icon: const Icon(Icons.refresh_rounded),
          label: Text(_loading ? 'Buscando otra forma…' : 'Prepararlo de otra forma'),
        ),
        const SizedBox(height: 12),
        Text(
          'Receta escrita con IA. Si tienes alergias, revisa cada ingrediente antes de cocinar.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// Mientras la IA escribe la receta.
class _Writing extends StatelessWidget {
  final String title;

  const _Writing({required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 24),
            Text(title, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('Escribiendo la receta…', style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final String hint;
  final List<Widget> children;

  const _Section({required this.title, required this.hint, required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(hint, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

/// Renglón que se marca al tocarlo: un ingrediente o, con [number], un paso.
class _Tickable extends StatelessWidget {
  final String text;
  final bool ticked;
  final VoidCallback onTap;
  final int? number;
  final Widget? trailing;

  const _Tickable({
    required this.text,
    required this.ticked,
    required this.onTap,
    this.number,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filled = ticked || number != null;
    return MergeSemantics(
      child: Semantics(
        checked: ticked,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled ? AppColors.primary : null,
                    border: filled
                        ? null
                        : Border.all(color: theme.colorScheme.onSurfaceVariant, width: 1.5),
                  ),
                  child: ticked
                      ? const Icon(Icons.check_rounded, size: 16, color: AppColors.onPrimary)
                      : number != null
                          ? Text('$number',
                              textScaler: TextScaler.noScaling,
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.onPrimary))
                          : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  // Lo de la derecha baja de renglón si no cabe junto al texto.
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    children: [
                      Text(
                        text,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontSize: 15,
                          height: 1.45,
                          letterSpacing: 0.1,
                          color: ticked ? theme.colorScheme.onSurfaceVariant : null,
                          decoration: ticked ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      ?trailing,
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const _StepperButton({required this.icon, required this.tooltip, this.onPressed});

  @override
  Widget build(BuildContext context) => IconButton.filled(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon),
        style: IconButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
        ),
      );
}

/// Texto que da un saltito al cambiar.
class _Popping extends StatelessWidget {
  final String text;
  final Alignment align;
  final TextStyle? style;

  const _Popping(this.text, {required this.align, this.style});

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOutBack,
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: animation,
          alignment: align,
          child: child,
        ),
        layoutBuilder: (current, previous) =>
            Stack(alignment: align, children: [if (current != null) current]),
        child: Text(
          text,
          key: ValueKey(text),
          textAlign: align == Alignment.center ? TextAlign.center : TextAlign.end,
          style: style,
        ),
      );
}

class _Tip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Tip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: AppColors.brandText(context)),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
          ],
        ),
      );
}
