import 'package:flutter/material.dart';
import 'package:fit_tracker_app/core/theme/app_radii.dart';

/// Contenedor único para toda la app: superficie plana con borde fino.
/// Pinta el fondo con [Material] para que las listas y el efecto al tocar
/// de su contenido se vean correctamente.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final bool bordered;
  final VoidCallback? onTap;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = AppRadii.lg,
    this.color,
    this.bordered = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = Padding(padding: padding, child: child);
    return Material(
      color: color ?? theme.cardTheme.color ?? theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(
          color: theme.colorScheme.onSurface.withValues(alpha: bordered ? 0.14 : 0.07),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}
