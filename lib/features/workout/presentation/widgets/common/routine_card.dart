import 'package:flutter/material.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/theme/app_radii.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';
import 'package:fit_tracker_app/core/widgets/app_pill.dart';
import 'package:fit_tracker_app/features/workout/data/models/routine_model.dart';

class RoutineCard extends StatelessWidget {
  final Routine routine;
  final bool isDoneToday;
  final bool isDoneThisWeek;
  final VoidCallback onStart;
  final VoidCallback onEdit;
  final VoidCallback? onArchive;
  final VoidCallback? onUnarchive;

  const RoutineCard({
    super.key,
    required this.routine,
    required this.isDoneToday,
    this.isDoneThisWeek = false,
    required this.onStart,
    required this.onEdit,
    this.onArchive,
    this.onUnarchive,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final archived = routine.isArchived;
    final doneToday = !archived && isDoneToday;
    final doneWeek = !archived && !doneToday && isDoneThisWeek;

    final muscles = routine.exercises
        .map((e) => e.muscleGroup)
        .whereType<String>()
        .where((m) => m.isNotEmpty)
        .toSet()
        .take(3)
        .join(', ');
    final count = routine.exercises.length;
    final subtitle = [
      '$count ${count == 1 ? 'ejercicio' : 'ejercicios'}',
      if (muscles.isNotEmpty) muscles,
    ].join(' · ');

    final (IconData icon, Color tone) = archived
        ? (Icons.archive_outlined, muted)
        : doneToday
            ? (Icons.check_rounded, AppColors.brandText(context))
            : (Icons.fitness_center_rounded, theme.colorScheme.onSurface);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: doneToday
                        ? AppColors.primary.withValues(alpha: 0.25)
                        : theme.colorScheme.onSurface.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                  ),
                  child: Icon(icon, size: 22, color: tone),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        routine.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: archived ? muted : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                      if (doneToday || doneWeek) ...[
                        const SizedBox(height: 6),
                        AppPill(
                          label: doneToday ? 'Hecha hoy' : 'Hecha esta semana',
                          color: doneToday ? AppColors.brandText(context) : muted,
                          icon: Icons.check_rounded,
                          fontSize: 11,
                        ),
                      ],
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Opciones',
                  icon: Icon(Icons.more_horiz_rounded, color: muted),
                  onSelected: (v) {
                    if (v == 'edit') onEdit();
                    if (v == 'archive') onArchive?.call();
                    if (v == 'restore') onUnarchive?.call();
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: ListTile(
                        leading: Icon(Icons.edit_outlined),
                        title: Text('Editar'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    if (archived)
                      const PopupMenuItem(
                        value: 'restore',
                        child: ListTile(
                          leading: Icon(Icons.unarchive_outlined),
                          title: Text('Restaurar'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      )
                    else if (onArchive != null)
                      const PopupMenuItem(
                        value: 'archive',
                        child: ListTile(
                          leading: Icon(Icons.archive_outlined),
                          title: Text('Archivar'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                  ],
                ),
              ],
            ),
            if (!archived) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ElevatedButton.icon(
                  onPressed: isDoneToday ? null : onStart,
                  icon: Icon(isDoneToday
                      ? Icons.check_rounded
                      : Icons.play_arrow_rounded),
                  label: Text(isDoneToday ? 'Ya entrenaste hoy' : 'Empezar'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 46),
                    padding: EdgeInsets.zero,
                  ),
                ),
              ),
            ],
            Theme(
              data: theme.copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.only(right: 8),
                childrenPadding: const EdgeInsets.only(bottom: 8),
                dense: true,
                shape: const Border(),
                collapsedShape: const Border(),
                title: Text(
                  'Ver ejercicios',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                children: _buildExerciseList(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildExerciseList(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final exercises = routine.exercises;

    // Compute ordinal label for each distinct superset group (in appearance order).
    final seenGroups = <int>[];
    for (final ex in exercises) {
      final g = ex.pivot?.supersetGroup;
      if (g != null && !seenGroups.contains(g)) seenGroups.add(g);
    }
    String ssLabel(int g) => 'SS ${seenGroups.indexOf(g) + 1}';

    final widgets = <Widget>[];
    int i = 0;
    while (i < exercises.length) {
      final ex = exercises[i];
      final group = ex.pivot?.supersetGroup;

      // Find how many consecutive exercises share this group.
      int j = i + 1;
      if (group != null) {
        while (j < exercises.length &&
            exercises[j].pivot?.supersetGroup == group) {
          j++;
        }
      }

      final inSuperset = group != null && j > i + 1;

      if (inSuperset) {
        // ── Superset block ───────────────────────────────────────────────────
        // Header row with label
        widgets.add(Padding(
          padding: const EdgeInsets.fromLTRB(0, 8, 14, 4),
          child: Row(
            children: [
              Icon(Icons.link_rounded,
                  size: 11, color: AppColors.supersetAccent),
              const SizedBox(width: 4),
              Text(
                ssLabel(group),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accentText(context, AppColors.supersetAccent),
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ),
        ));

        // Exercises with a left accent bar
        for (int k = i; k < j; k++) {
          final e = exercises[k];
          final pivot = e.pivot!;
          final warmupLabel =
              pivot.warmupSets > 0 ? '${pivot.warmupSets} aprox. + ' : '';
          final detail =
              '$warmupLabel${pivot.sets} series × ${pivot.repsDisplay} reps';
          final isLast = k == j - 1;

          widgets.add(IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Connecting accent bar
                Container(
                  width: 3,
                  margin: EdgeInsets.only(
                    left: 0,
                    top: 0,
                    bottom: isLast ? 4 : 0,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.supersetAccent.withValues(alpha: 0.35),
                    borderRadius: isLast
                        ? const BorderRadius.vertical(
                            bottom: Radius.circular(3))
                        : BorderRadius.zero,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.name,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          detail,
                          style: TextStyle(
                            fontSize: 11,
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 14),
              ],
            ),
          ));
        }
        i = j;
      } else {
        // ── Regular exercise ─────────────────────────────────────────────────
        final pivot = ex.pivot!;
        final warmupLabel =
            pivot.warmupSets > 0 ? '${pivot.warmupSets} aprox. + ' : '';
        final detail =
            '$warmupLabel${pivot.sets} series × ${pivot.repsDisplay} reps';

        widgets.add(Padding(
          padding: const EdgeInsets.fromLTRB(0, 7, 14, 7),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(
                width: 6,
                height: 6,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ex.name,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      detail,
                      style: TextStyle(
                        fontSize: 11,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ));
        i++;
      }
    }
    return widgets;
  }
}
