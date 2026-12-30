import 'dart:io';
import 'package:flutter/material.dart';
import 'package:fit_tracker_app/core/services/health_service.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/theme/app_radii.dart';
import 'package:fit_tracker_app/core/widgets/app_pill.dart';
import 'package:fit_tracker_app/core/widgets/section_label.dart';

class HealthSettingsScreen extends StatefulWidget {
  const HealthSettingsScreen({super.key});

  @override
  State<HealthSettingsScreen> createState() => _HealthSettingsScreenState();
}

class _HealthSettingsScreenState extends State<HealthSettingsScreen> {
  bool _permissionsGranted = false;
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    final granted = await HealthService().hasPermissions();
    if (mounted) {
      setState(() {
        _permissionsGranted = granted;
        _checking = false;
      });
    }
  }

  Future<void> _requestPermissions() async {
    final granted = await HealthService().requestPermissions();
    if (mounted) {
      setState(() => _permissionsGranted = granted);
      if (granted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Permisos de Apple Health activados'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Apple Health')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFFF3B5C).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF3B5C).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                  ),
                  child: const Icon(Icons.favorite_rounded,
                      color: Color(0xFFFF3B5C), size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Integración con Apple Health',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                      SizedBox(height: 4),
                      Text(
                        'Power Stack sincroniza tus datos de entrenamiento y salud con la app Apple Health.',
                        style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          const SectionLabel('Datos que Power Stack escribe en Apple Health'),
          const SizedBox(height: 10),
          const _HealthDataTile(
            icon: Icons.fitness_center_rounded,
            color: Color(0xFF34C759),
            label: 'Entrenamientos',
            detail: 'Cada sesión completada se registra como entrenamiento de fuerza.',
            access: 'Escritura',
          ),
          const _HealthDataTile(
            icon: Icons.monitor_weight_rounded,
            color: Color(0xFF007AFF),
            label: 'Peso corporal',
            detail: 'Al registrar tu peso en Power Stack, se guarda en Salud.',
            access: 'Lectura / Escritura',
          ),

          const SizedBox(height: 20),
          const SectionLabel('Datos que Power Stack lee de Apple Health'),
          const SizedBox(height: 10),
          const _HealthDataTile(
            icon: Icons.directions_walk_rounded,
            color: Color(0xFF34C759),
            label: 'Pasos diarios',
            detail: 'Se muestran tus pasos del día en el panel de inicio.',
            access: 'Solo lectura',
          ),
          const _HealthDataTile(
            icon: Icons.local_fire_department_rounded,
            color: Color(0xFFFF9500),
            label: 'Calorías activas',
            detail: 'Calorías quemadas durante actividad física.',
            access: 'Solo lectura',
          ),
          const _HealthDataTile(
            icon: Icons.favorite_rounded,
            color: Color(0xFFFF3B5C),
            label: 'Frecuencia cardíaca',
            detail: 'Para mostrar métricas de rendimiento.',
            access: 'Solo lectura',
          ),
          const _HealthDataTile(
            icon: Icons.height_rounded,
            color: Color(0xFF5856D6),
            label: 'Altura',
            detail: 'Para cálculos de métricas corporales.',
            access: 'Solo lectura',
          ),

          const SizedBox(height: 28),

          if (Platform.isIOS)
            _checking
                ? const Center(child: CircularProgressIndicator())
                : _permissionsGranted
                    ? _buildPermissionsGrantedBanner()
                    : ElevatedButton.icon(
                        onPressed: _requestPermissions,
                        icon: const Icon(Icons.health_and_safety_outlined),
                        label: const Text('Activar integración con Salud'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                          ),
                        ),
                      ),

          const SizedBox(height: 16),
          Text(
            'Puedes revocar estos permisos en cualquier momento desde Ajustes › Salud › Apps › Power Stack.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionsGrantedBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadii.sm),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded,
              color: AppColors.primary, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Permisos activados',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.brandText(context),
                        fontSize: 13)),
                SizedBox(height: 2),
                Text(
                  'Para modificarlos ve a Ajustes › Salud › Apps › Power Stack.',
                  style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HealthDataTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String detail;
  final String access;

  const _HealthDataTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.detail,
    required this.access,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadii.sm),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(label,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 13)),
                    ),
                    AppPill(
                      label: access,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 9,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(detail,
                    style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
