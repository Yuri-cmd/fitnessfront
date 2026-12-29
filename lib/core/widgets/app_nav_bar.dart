import 'package:flutter/material.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';

/// Barra inferior con las etiquetas siempre visibles, para que cada sección
/// se reconozca sin tener que probarla.
class AppNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AppNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.primary : AppColors.primaryStrong;

    NavigationDestination item(IconData icon, IconData selected, String label) =>
        NavigationDestination(
          icon: Icon(icon, color: scheme.onSurfaceVariant),
          selectedIcon: Icon(selected, color: accent),
          label: label,
        );

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: scheme.onSurface.withValues(alpha: 0.08)),
        ),
      ),
      child: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: onTap,
        height: 68,
        elevation: 0,
        backgroundColor: scheme.surface,
        indicatorColor: AppColors.primary.withValues(alpha: 0.22),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          item(Icons.home_outlined, Icons.home_rounded, 'Inicio'),
          item(Icons.fitness_center_outlined, Icons.fitness_center_rounded, 'Entrenar'),
          item(Icons.restaurant_outlined, Icons.restaurant_rounded, 'Nutrición'),
          item(Icons.insights_outlined, Icons.insights_rounded, 'Progreso'),
          item(Icons.person_outline_rounded, Icons.person_rounded, 'Perfil'),
        ],
      ),
    );
  }
}
