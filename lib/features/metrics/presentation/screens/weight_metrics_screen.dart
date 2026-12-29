import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';
import 'package:fit_tracker_app/features/metrics/presentation/controllers/fitness_controller.dart';
import 'package:intl/intl.dart';
import 'package:fit_tracker_app/features/metrics/presentation/widgets/bmi_summary_card.dart';
import 'package:fit_tracker_app/features/metrics/presentation/widgets/weight_trend_card.dart';

class WeightMetricsScreen extends StatelessWidget {
  /// Sin barra superior cuando se muestra como pestaña de Progreso.
  final bool embedded;

  const WeightMetricsScreen({super.key, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: embedded ? null : AppBar(title: const Text('Control de peso')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab_weight',
        onPressed: () => _showAddWeightDialog(context),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: AppColors.onPrimary),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            WeightTrendCard(),
            SizedBox(height: 16),
            BmiSummaryCard(),
            SizedBox(height: 32),
            Text('Todos los registros',
                style:
                    TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            SizedBox(height: 8),
            _WeightHistoryList(),
          ],
        ),
      ),
    );
  }

  void _showAddWeightDialog(BuildContext context) {
    final ctrl = TextEditingController();
    Get.dialog(AlertDialog(
      title: const Text('Nuevo registro'),
      content: TextField(
        controller: ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(hintText: 'Peso en kg'),
        autofocus: true,
      ),
      actions: [
        TextButton(onPressed: Get.back, child: const Text('Cancelar')),
        ElevatedButton(
          onPressed: () {
            final w = double.tryParse(ctrl.text);
            if (w != null) Get.find<FitnessController>().addWeight(w);
            Get.back();
          },
          child: const Text('Guardar'),
        ),
      ],
    ));
  }
}

class _WeightHistoryList extends StatelessWidget {
  const _WeightHistoryList();

  @override
  Widget build(BuildContext context) {
    final c = Get.find<FitnessController>();
    return Obx(() => ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: c.weightLogs.length,
          itemBuilder: (_, i) {
            final log = c.weightLogs[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    const Icon(Icons.scale_outlined, color: AppColors.primaryStrong, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        DateFormat("EEEE d 'de' MMMM", 'es_ES').format(log.createdAt.toLocal()),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    Text('${log.weight.toStringAsFixed(1).replaceAll('.', ',')} kg',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            );
          },
        ));
  }
}
