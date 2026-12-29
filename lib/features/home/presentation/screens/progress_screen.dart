import 'package:flutter/material.dart';
import 'package:fit_tracker_app/features/metrics/presentation/screens/body_measurements_screen.dart';
import 'package:fit_tracker_app/features/metrics/presentation/screens/weight_metrics_screen.dart';
import 'package:fit_tracker_app/features/stats/presentation/screens/stats_screen.dart';

/// Reúne en un solo lugar todo lo que mide la evolución del usuario.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Progreso'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Actividad'),
              Tab(text: 'Peso'),
              Tab(text: 'Medidas'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            StatsScreen(embedded: true),
            WeightMetricsScreen(embedded: true),
            BodyMeasurementsScreen(embedded: true),
          ],
        ),
      ),
    );
  }
}
