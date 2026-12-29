import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';
import 'package:fit_tracker_app/core/widgets/app_pill.dart';
import 'package:fit_tracker_app/core/widgets/empty_state_view.dart';
import 'package:fit_tracker_app/features/notifications/data/services/notification_settings_service.dart';
import 'package:fit_tracker_app/features/notifications/presentation/controllers/notification_settings_controller.dart';
import 'package:fit_tracker_app/features/workout/data/models/training_models.dart';
import 'package:fit_tracker_app/features/workout/presentation/controllers/workout_controller.dart';

/// Programas listos: agregan sus rutinas a «Mis rutinas».
class ProgramsScreen extends StatefulWidget {
  const ProgramsScreen({super.key});

  @override
  State<ProgramsScreen> createState() => _ProgramsScreenState();
}

class _ProgramsScreenState extends State<ProgramsScreen> {
  final c = Get.find<WorkoutController>();
  bool _failed = false;
  String? _adding;

  @override
  void initState() {
    super.initState();
    if (c.programs.isEmpty) _load();
  }

  Future<void> _load() async {
    if (_failed) setState(() => _failed = false);
    final ok = await c.loadPrograms();
    if (mounted && !ok) setState(() => _failed = true);
  }

  Future<void> _add(TrainingProgram program) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _adding = program.key);
    final result = await c.addProgram(program.key);
    if (!mounted) return;
    setState(() => _adding = null);
    if (result == null) {
      messenger.showSnackBar(const SnackBar(
          content: Text('No se pudo agregar. Revisa tu conexión e inténtalo de nuevo.')));
      return;
    }
    if (result.created == 0) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Ya tienes las rutinas de este programa.')));
      return;
    }
    final remind = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('¡Programa agregado!'),
        content: Text('Tienes ${result.created} '
            '${result.created == 1 ? 'rutina nueva' : 'rutinas nuevas'}. '
            '¿Te recordamos entrenar los días sugeridos (${program.schedule.toLowerCase()})?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Ahora no')),
          TextButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Sí, avísame')),
        ],
      ),
    );
    if (remind == true) {
      try {
        await Get.find<NotificationSettingsService>()
            .updateSettings({'workout_reminder_enabled': true, 'training_days': result.days});
        if (Get.isRegistered<NotificationSettingsController>()) {
          Get.find<NotificationSettingsController>().load();
        }
      } catch (e) {
        debugPrint('Training days error: $e');
        messenger.showSnackBar(const SnackBar(
            content: Text('No se guardaron los días. Elígelos en Perfil → Notificaciones.')));
      }
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Programas')),
      body: Obx(() {
        if (c.programs.isEmpty) {
          if (!_failed) return const Center(child: CircularProgressIndicator());
          return EmptyStateView(
            icon: Icons.cloud_off_rounded,
            title: 'No pudimos cargar los programas',
            subtitle: 'Revisa tu conexión.',
            action: TextButton(onPressed: _load, child: const Text('Reintentar')),
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Text(
              'Elige según los días que puedes entrenar. Luego puedes editar cada rutina a tu gusto.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.4),
            ),
            const SizedBox(height: 16),
            for (final p in c.programs.toList()) ...[
              _ProgramCard(
                program: p,
                busy: _adding == p.key,
                onAdd: _adding != null ? null : () => _add(p),
              ),
              const SizedBox(height: 12),
            ],
          ],
        );
      }),
    );
  }
}

class _ProgramCard extends StatelessWidget {
  final TrainingProgram program;
  final bool busy;
  final VoidCallback? onAdd;
  const _ProgramCard({required this.program, required this.busy, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(program.name, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              AppPill(
                  label: '${program.daysPerWeek} días por semana',
                  color: AppColors.brandText(context)),
              AppPill(label: program.level, color: AppColors.secondary),
            ],
          ),
          const SizedBox(height: 10),
          Text(program.description, style: theme.textTheme.bodyMedium?.copyWith(height: 1.4)),
          const SizedBox(height: 4),
          Text(program.schedule, style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          for (final r in program.routines)
            Theme(
              data: theme.copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 8),
                title: Text(r.name, style: theme.textTheme.titleSmall),
                subtitle: Text('${r.exercises.length} ejercicios', style: theme.textTheme.bodySmall),
                children: [
                  for (final e in r.exercises)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(child: Text(e.name, style: theme.textTheme.bodyMedium)),
                          Text('${e.sets} × ${e.reps}-${e.repsMax}',
                              style: theme.textTheme.labelLarge),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            onPressed: onAdd,
            icon: busy
                ? const SizedBox(
                    width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.add_rounded),
            label: Text(busy ? 'Agregando…' : 'Usar este programa'),
          ),
        ],
      ),
    );
  }
}
