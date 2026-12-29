import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';
import 'package:fit_tracker_app/features/workout/presentation/controllers/workout_controller.dart';

/// Propone una semana de descarga cuando hay estancamiento, o muestra la activa.
class DeloadCard extends StatefulWidget {
  const DeloadCard({super.key});

  @override
  State<DeloadCard> createState() => _DeloadCardState();
}

class _DeloadCardState extends State<DeloadCard> {
  final c = Get.find<WorkoutController>();
  bool _busy = false;

  Future<void> _set(bool active) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final ok = await c.setDeload(active);
    if (!ok) {
      messenger.showSnackBar(
          const SnackBar(content: Text('No se pudo guardar. Revisa tu conexión.')));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      final s = c.trainingStatus.value;
      final active = s.isDeloading;
      if (!active && (!s.suggestDeload || c.deloadDismissed.value)) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: AppCard(
          color: AppColors.secondary.withValues(alpha: 0.12),
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.spa_outlined, color: AppColors.secondary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(active ? 'Semana de descarga' : 'Te conviene una semana de descarga',
                            style: theme.textTheme.titleSmall),
                        const SizedBox(height: 2),
                        Text(
                          active
                              ? 'Hasta el ${DateFormat("d 'de' MMMM", 'es_ES').format(s.deloadUntil!)}. '
                                  'Te sugerimos 15 % menos de peso. Haz una serie menos por ejercicio y termina con facilidad.'
                              : s.message ?? '',
                          style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: active
                    ? [
                        TextButton(
                            onPressed: _busy ? null : () => _set(false),
                            child: const Text('Terminar antes')),
                      ]
                    : [
                        TextButton(
                            onPressed: _busy ? null : c.dismissDeload,
                            child: const Text('Ahora no')),
                        TextButton(
                            onPressed: _busy ? null : () => _set(true),
                            child: const Text('Empezar descarga')),
                      ],
              ),
            ],
          ),
        ),
      );
    });
  }
}
