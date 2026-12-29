import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';
import 'package:fit_tracker_app/features/workout/data/models/exercise_model.dart';
import 'package:fit_tracker_app/features/workout/presentation/controllers/workout_controller.dart';

/// Abre el video del ejercicio o, si no tiene uno, una búsqueda de su técnica.
Future<void> openTechniqueVideo(BuildContext context, Exercise exercise) async {
  final messenger = ScaffoldMessenger.of(context);
  final url = exercise.videoUrl?.isNotEmpty == true
      ? Uri.parse(exercise.videoUrl!)
      : Uri.https('www.youtube.com', '/results',
          {'search_query': '${exercise.name} técnica correcta ejercicio'});
  var opened = false;
  try {
    opened = await launchUrl(url, mode: LaunchMode.externalApplication);
  } catch (e) {
    debugPrint('Video error: $e');
  }
  if (!opened) {
    messenger.showSnackBar(const SnackBar(content: Text('No se pudo abrir el video.')));
  }
}

String _subtitle(Exercise e) =>
    [e.muscleGroup, e.equipmentLabel].whereType<String>().where((s) => s.isNotEmpty).join(' · ');

List<Exercise> _alternatives(Exercise exercise) {
  final c = Get.find<WorkoutController>();
  return exercise.alternatives.map(c.catalogEntry).whereType<Exercise>().toList();
}

/// Ficha de un ejercicio de la guía.
class ExerciseDetailScreen extends StatelessWidget {
  final Exercise exercise;
  const ExerciseDetailScreen({super.key, required this.exercise});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final alternatives = _alternatives(exercise);
    return Scaffold(
      appBar: AppBar(title: const Text('Ejercicio')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Text(exercise.name, style: theme.textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text(_subtitle(exercise), style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          TechniqueView(exercise: exercise),
          if (alternatives.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text('Si la máquina está ocupada', style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            for (final a in alternatives) ...[
              _AlternativeTile(
                exercise: a,
                icon: Icons.chevron_right_rounded,
                onTap: () => Get.to(() => ExerciseDetailScreen(exercise: a),
                    preventDuplicates: false),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    );
  }
}

/// Pasos, errores comunes y enlace a videos.
class TechniqueView extends StatelessWidget {
  final Exercise exercise;
  const TechniqueView({super.key, required this.exercise});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = exercise.technique;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (t != null) ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cómo se hace', style: theme.textTheme.titleMedium),
                for (final (i, step) in t.steps.indexed)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: AppColors.primary,
                          child: Text('${i + 1}',
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.onPrimary)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(step,
                              style: theme.textTheme.bodyMedium?.copyWith(height: 1.4)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Evita', style: theme.textTheme.titleMedium),
                for (final m in t.mistakes)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.close_rounded, size: 20, color: AppColors.error),
                        const SizedBox(width: 12),
                        Expanded(child: Text(m, style: theme.textTheme.bodyMedium)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ] else ...[
          Text('Aún no tenemos los pasos de este ejercicio, pero puedes ver cómo se hace en video.',
              style: theme.textTheme.bodyMedium),
          const SizedBox(height: 14),
        ],
        OutlinedButton.icon(
          onPressed: () => openTechniqueVideo(context, exercise),
          icon: const Icon(Icons.play_circle_outline_rounded),
          label: Text(exercise.videoUrl?.isNotEmpty == true
              ? 'Ver video'
              : 'Buscar videos en YouTube'),
        ),
      ],
    );
  }
}

class _AlternativeTile extends StatelessWidget {
  final Exercise exercise;
  final IconData icon;
  final VoidCallback onTap;
  const _AlternativeTile({required this.exercise, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(exercise.name, style: theme.textTheme.titleSmall),
                Text(_subtitle(exercise), style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          Icon(icon),
        ],
      ),
    );
  }
}

/// Técnica del ejercicio sin salir del entrenamiento.
Future<void> showExerciseTechnique(BuildContext context, Exercise exercise) =>
    _showCatalogSheet(
      context,
      exercise,
      (_, entry) => [TechniqueView(exercise: entry)],
    );

/// «Máquina ocupada»: elige otro ejercicio que trabaja lo mismo.
Future<void> showExerciseAlternatives(
  BuildContext context,
  Exercise exercise,
  ValueChanged<Exercise> onSelected,
) =>
    _showCatalogSheet(context, exercise, (sheet, entry) {
      final theme = Theme.of(sheet);
      final list = _alternatives(entry);
      return [
        Text(
          list.isEmpty
              ? 'No tenemos una alternativa para este ejercicio. Puedes cambiar el orden y volver a él más tarde.'
              : 'Trabajan lo mismo. El cambio vale solo para la sesión de hoy.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        for (final a in list) ...[
          _AlternativeTile(
            exercise: a,
            icon: Icons.swap_horiz_rounded,
            onTap: () {
              Navigator.pop(sheet);
              onSelected(a);
            },
          ),
          const SizedBox(height: 8),
        ],
      ];
    });

/// Las rutinas no traen técnica ni alternativas: se buscan en el catálogo.
Future<void> _showCatalogSheet(
  BuildContext context,
  Exercise exercise,
  List<Widget> Function(BuildContext sheet, Exercise entry) content,
) {
  final c = Get.find<WorkoutController>();
  if (c.availableExercises.isEmpty) {
    WidgetsBinding.instance.addPostFrameCallback((_) => c.loadExercises());
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheet) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(exercise.name, style: Theme.of(sheet).textTheme.headlineSmall),
          const SizedBox(height: 14),
          Obx(() {
            if (c.availableExercises.isEmpty && c.isLoadingExercises.value) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: content(sheet, c.catalogEntry(exercise.id) ?? exercise),
            );
          }),
        ],
      ),
    ),
  );
}
