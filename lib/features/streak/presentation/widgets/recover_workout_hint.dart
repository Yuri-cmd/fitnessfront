import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/features/streak/presentation/controllers/streak_controller.dart';

/// Aviso de que se saltó un entrenamiento y todavía puede recuperarlo sin perder la racha.
class RecoverWorkoutHint extends StatelessWidget {
  const RecoverWorkoutHint({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
        final until = Get.find<StreakController>().recoverUntil.value;
        final text = until == null ? null : recoverWorkoutText(until, DateTime.now());
        if (text == null) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.warning.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(Icons.local_fire_department_rounded, size: 20, color: AppColors.warning),
              const SizedBox(width: 10),
              Expanded(child: Text(text, style: const TextStyle(fontSize: 13, height: 1.35))),
            ],
          ),
        );
      });
}

/// Null si el plazo ya pasó, por ejemplo con la app abierta desde ayer.
String? recoverWorkoutText(DateTime until, DateTime now) {
  final days = DateTime.utc(until.year, until.month, until.day)
      .difference(DateTime.utc(now.year, now.month, now.day))
      .inDays;
  if (days < 0) return null;
  final when = switch (days) {
    0 => 'hoy',
    1 => 'hasta mañana',
    _ => 'hasta el ${DateFormat('EEEE', 'es_ES').format(until)}',
  };
  return 'Te faltó un entrenamiento. Recupéralo $when y mantienes tu racha.';
}
