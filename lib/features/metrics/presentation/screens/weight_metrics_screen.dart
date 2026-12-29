import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:get/get.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/theme/app_radii.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';
import 'package:fit_tracker_app/features/metrics/presentation/controllers/fitness_controller.dart';
import 'package:fit_tracker_app/features/metrics/presentation/widgets/bmi_summary_card.dart';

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
            BmiSummaryCard(),
            SizedBox(height: 32),
            Text('Progreso histórico',
                style:
                    TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            SizedBox(height: 16),
            _WeightGraph(),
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

class _WeightGraph extends StatelessWidget {
  const _WeightGraph();

  @override
  Widget build(BuildContext context) {
    final c = Get.find<FitnessController>();
    return Obx(() {
      if (c.weightLogs.isEmpty) {
        return const Center(child: Text('No hay datos suficientes'));
      }
      return AppCard(
        radius: AppRadii.lg,
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: SizedBox(
          height: 250 - 48,
          child: LineChart(LineChartData(
          gridData: const FlGridData(
              show: true, drawVerticalLine: false),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
                sideTitles:
                    SideTitles(showTitles: true, reservedSize: 40)),
            bottomTitles: AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              // weightLogs viene del más reciente al más antiguo.
              spots: [
                for (final (i, log) in c.weightLogs.reversed.indexed)
                  FlSpot(i.toDouble(), log.weight),
              ],
              isCurved: true,
              color: AppColors.primary,
              barWidth: 4,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                  show: true,
                  color: AppColors.primary.withValues(alpha: 0.2)),
            ),
          ],
        )),
        ),
      );
    });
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
            return Card(
              child: ListTile(
                leading: const Icon(Icons.scale_outlined,
                    color: AppColors.primary),
                title: Text('${log.weight} kg',
                    style:
                        const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                    log.createdAt.toIso8601String().split('T')[0]),
              ),
            );
          },
        ));
  }
}
