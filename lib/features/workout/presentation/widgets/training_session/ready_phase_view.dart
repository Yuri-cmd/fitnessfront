import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:get/get.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/theme/app_radii.dart';
import 'package:fit_tracker_app/core/theme/app_shadows.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';
import 'package:fit_tracker_app/core/widgets/app_pill.dart';
import 'package:fit_tracker_app/features/workout/domain/load_suggestion.dart';
import 'package:fit_tracker_app/features/wiki/presentation/screens/exercise_detail_screen.dart';
import 'package:fit_tracker_app/features/workout/presentation/controllers/training_session_controller.dart';

class ReadyPhaseView extends GetView<TrainingSessionController> {
  const ReadyPhaseView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Obx(() {
      final ex = controller.currentEx;
      if (ex == null) return const SizedBox();

      final pivot = ex.pivot;
      if (pivot == null) return const SizedBox();
      final numWarmup = pivot.warmupSets;
      final numWorking = pivot.sets;
      final totalSets = pivot.totalSets;
      final currentExIdx = controller.currentExIdx.value;
      final currentSetIdx = controller.currentSetIdx.value;
      final isWarmup = controller.isCurrentSetWarmup;
      final isLastWorkingSet = !isWarmup && controller.isLastSet;

      final warmupNum = isWarmup ? currentSetIdx + 1 : 0;
      final workingNum = isWarmup ? 0 : currentSetIdx - numWarmup + 1;

      return Column(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(AppRadii.lg),
              boxShadow: AppShadows.card(dark: isDark),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Ejercicio ${currentExIdx + 1} de ${controller.exercises.length}',
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.brandText(context)),
                          ),
                          if (numWarmup > 0)
                            AppPill(
                              label: isWarmup
                                  ? 'Aprox. $warmupNum/$numWarmup'
                                  : 'Efectiva $workingNum/$numWorking',
                              color: isWarmup
                                  ? AppColors.warning
                                  : AppColors.primary,
                              fontSize: 11,
                            ),
                          if (controller.isInSuperset)
                            AppPill(
                              label: 'Superserie',
                              color: AppColors.supersetAccent,
                              icon: Icons.link_rounded,
                              fontSize: 11,
                            ),
                          if (isLastWorkingSet)
                            AppPill(
                              label: '¡Última!',
                              color: AppColors.warning,
                              icon: Icons.local_fire_department,
                              fontSize: 11,
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ex.name,
                        style: const TextStyle(
                            fontSize: 26, fontWeight: FontWeight.w900, height: 1.1),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (ex.muscleGroup != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(ex.muscleGroup!,
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
                        ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          ActionChip(
                            avatar: const Icon(Icons.menu_book_outlined, size: 18),
                            label: const Text('Técnica'),
                            onPressed: () => showExerciseTechnique(context, ex),
                          ),
                          if (controller.canSwapExercise)
                            ActionChip(
                              avatar: const Icon(Icons.swap_horiz_rounded, size: 18),
                              label: const Text('Máquina ocupada'),
                              onPressed: () => showExerciseAlternatives(
                                  context, ex, controller.swapExercise),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.06)),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: CurvedAnimation(
                        parent: animation, curve: Curves.easeInOutCubic),
                    child: child,
                  ),
                  child: Padding(
                  key: ValueKey('ex${currentExIdx}s$currentSetIdx'),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 20),
                  child: Column(
                    children: [
                      // Set progress dots — warmup dots are smaller/orange
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(totalSets, (i) {
                          final isWarmupDot = i < numWarmup;
                          final isCurSet = i == currentSetIdx;
                          final isDoneSet =
                              controller.sets[currentExIdx][i]['done'] == true;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            height: isWarmupDot ? 7 : 10,
                            width: isCurSet ? 28 : (isWarmupDot ? 7 : 10),
                            decoration: BoxDecoration(
                              color: isDoneSet || isCurSet
                                  ? (isWarmupDot
                                      ? AppColors.warning.withValues(alpha: 0.65)
                                      : AppColors.primary)
                                  : Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(5),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isWarmup
                            ? 'Aproximación $warmupNum de $numWarmup'
                            : isLastWorkingSet
                                ? '¡Última serie!'
                                : 'Serie $workingNum de $numWorking',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isWarmup
                                ? AppColors.accentText(context, AppColors.warning)
                                : isLastWorkingSet
                                    ? AppColors.accentText(context, AppColors.warning)
                                    : Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 16),
                      // Reps display
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            isWarmup
                                ? (pivot.warmupReps ?? '10-15')
                                : pivot.repsDisplay,
                            style: const TextStyle(
                                fontSize: 64, fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(width: 8),
                          Text('reps',
                              style: TextStyle(
                                  fontSize: 20, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                        ],
                      ),
                      if (isWarmup)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Peso liviano, sin llegar al fallo',
                            style: TextStyle(
                                fontSize: 10,
                                color: AppColors.accentText(context, AppColors.warning),
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.1),
                          ),
                        ),
                      const SizedBox(height: 16),
                      Stack(
                        alignment: Alignment.centerRight,
                        children: [
                          TextField(
                            controller: controller
                                .controllers[currentExIdx][currentSetIdx],
                            keyboardType:
                                const TextInputType.numberWithOptions(
                                    decimal: true),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 36, fontWeight: FontWeight.w900),
                            decoration: InputDecoration(
                              hintText: '0',
                              hintStyle: TextStyle(
                                  fontSize: 36,
                                  fontWeight: FontWeight.w900,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.3)),
                              contentPadding: const EdgeInsets.symmetric(
                                  vertical: 16, horizontal: 48),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .surfaceContainerHighest,
                                    width: 2),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                    color: isWarmup
                                        ? AppColors.warning
                                        : AppColors.primary,
                                    width: 2),
                              ),
                              filled: true,
                              fillColor: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerLowest,
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.only(right: 16),
                            child: Text('kg',
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (!isWarmup) ...[
                        const SizedBox(height: 12),
                        _RepsStepper(
                          reps: controller.currentReps,
                          target: pivot.repsDisplay,
                          onChanged: controller.changeReps,
                        ),
                        const SizedBox(height: 14),
                        _RirSelector(
                          value: controller.currentRir,
                          onChanged: controller.setRir,
                        ),
                        if (controller.suggestionFor(currentExIdx)
                            case final suggestion?)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: _SuggestionTile(
                              suggestion: suggestion,
                              date: controller.lastSessionFor(ex.id)?.date,
                            ),
                          ),
                      ],
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: controller.completeSet,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isWarmup
                                ? AppColors.warning
                                : AppColors.primary,
                            foregroundColor: isWarmup
                                ? Colors.white
                                : AppColors.onPrimary,
                            padding:
                                const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20)),
                            elevation: 0,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                controller.isNextStepSupersetTransition
                                    ? Icons.link_rounded
                                    : Icons.check,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                isWarmup
                                    ? 'Completar aproximación'
                                    : controller.isNextStepSupersetTransition
                                        ? 'Completar → superserie'
                                        : isLastWorkingSet
                                            ? 'Completar última serie'
                                            : 'Completar serie',
                                style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton.icon(
                            onPressed: controller.canGoBack
                                ? controller.goBack
                                : null,
                            icon: const Icon(Icons.undo, size: 14),
                            label: const Text('Anterior'),
                            style: TextButton.styleFrom(
                              foregroundColor: controller.canGoBack
                                  ? Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant
                                  : Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.2),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: controller.skipSet,
                            icon: const Icon(Icons.skip_next, size: 14),
                            label: const Text('Saltar'),
                            style: TextButton.styleFrom(
                                foregroundColor: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant),
                          ),
                        ],
                      ),
                    ],
                  ),
                  ),
                ),
              ],
            ),
          ),
          if (controller.exDoneCount > 0) ...[
            const SizedBox(height: 16),
            _buildDoneList(context),
          ],
        ],
      );
    });
  }

  Widget _buildDoneList(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      bordered: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ya completados',
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 10),
          ...List.generate(controller.exercises.length, (i) {
            if (!controller.sets[i].every((s) => s['done'] == true)) {
              return const SizedBox();
            }
            final maxW = controller.exMaxWeight(i);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: const Icon(Icons.check,
                        size: 10, color: Colors.white),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(controller.exercises[i].name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13)),
                  ),
                  if (maxW != null)
                    Text(
                      '${maxW.toStringAsFixed(1)} kg máx',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.accentText(context, AppColors.secondary)),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// Reps hechas en la serie: se guardan para sugerir la carga de la próxima vez.
class _RepsStepper extends StatelessWidget {
  final int reps;
  final String target;
  final ValueChanged<int> onChanged;

  const _RepsStepper({
    required this.reps,
    required this.target,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.surfaceContainerHighest, width: 2),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Reps hechas',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                Text('Objetivo: $target',
                    style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurface.withValues(alpha: 0.55))),
              ],
            ),
          ),
          _StepButton(icon: Icons.remove_rounded, onTap: () => onChanged(-1)),
          SizedBox(
            width: 52,
            child: Text('$reps',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          ),
          _StepButton(icon: Icons.add_rounded, onTap: () => onChanged(1)),
        ],
      ),
    );
  }
}

/// Esfuerzo de la serie: cuántas reps más podías hacer (RIR). Es opcional.
class _RirSelector extends StatelessWidget {
  final int? value;
  final ValueChanged<int> onChanged;

  const _RirSelector({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const options = ['0\nal límite', '1', '2', '3+\nfácil'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('¿Cuántas reps más podías hacer?',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final (i, label) in options.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  button: true,
                  selected: value == i,
                  child: Material(
                    color: value == i ? AppColors.primary : scheme.surfaceContainerLowest,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: value == i ? AppColors.primary : scheme.surfaceContainerHighest,
                        width: 2,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onChanged(i);
                      },
                      child: SizedBox(
                        height: 52,
                        child: Center(
                          child: Text.rich(
                            TextSpan(children: [
                              TextSpan(
                                text: label.split('\n').first,
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.w900),
                              ),
                              if (label.contains('\n'))
                                TextSpan(
                                  text: '\n${label.split('\n').last}',
                                  style: const TextStyle(fontSize: 11),
                                ),
                            ]),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              height: 1.15,
                              color: value == i ? AppColors.onPrimary : scheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _StepButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: SizedBox(width: 44, height: 44, child: Icon(icon, size: 22)),
      ),
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  final LoadSuggestion suggestion;
  final DateTime? date;

  const _SuggestionTile({required this.suggestion, this.date});

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (suggestion.action) {
      LoadAction.increase => (Icons.trending_up_rounded, AppColors.brandText(context)),
      LoadAction.repeat => (Icons.sync_rounded, AppColors.secondary),
      LoadAction.decrease => (Icons.trending_down_rounded, AppColors.warning),
      LoadAction.deload => (Icons.spa_outlined, AppColors.secondary),
    };
    final when = date == null ? 'Última vez' : 'Última vez (${DateFormat('d MMM', 'es_ES').format(date!)})';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(suggestion.title,
                    style: TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 14, color: color)),
                const SizedBox(height: 2),
                Text('$when: ${suggestion.lastSummary}',
                    style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.6))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
