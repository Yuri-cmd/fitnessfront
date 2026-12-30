import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fit_tracker_app/features/checkin/presentation/checkin_screen.dart';
import 'package:fit_tracker_app/features/metrics/presentation/screens/body_measurements_screen.dart';
import 'package:fit_tracker_app/features/metrics/presentation/screens/weight_metrics_screen.dart';
import 'package:fit_tracker_app/features/report/report_screen.dart';
import 'package:fit_tracker_app/features/stats/presentation/screens/stats_screen.dart';
import 'package:fit_tracker_app/features/tour/app_tour.dart';

/// Reúne en un solo lugar todo lo que mide la evolución del usuario.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Progreso'),
          actions: [
            IconButton(
              tooltip: 'Resumen semanal',
              icon: const Icon(Icons.insights_rounded),
              onPressed: () => Get.to(() => const ReportScreen()),
            ),
          ],
          bottom: TabBar(
            labelPadding: const EdgeInsets.symmetric(horizontal: 4),
            tabs: [
              const Tab(text: 'Actividad'),
              const Tab(text: 'Peso'),
              const Tab(text: 'Medidas'),
              Tab(key: TourTargets.photosTab, text: 'Fotos'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            StatsScreen(embedded: true),
            WeightMetricsScreen(embedded: true),
            BodyMeasurementsScreen(embedded: true),
            CheckinScreen(),
          ],
        ),
      ),
    );
  }
}
