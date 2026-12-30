import 'package:flutter/material.dart';
import 'package:fit_tracker_app/core/theme/app_radii.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/fire_motion.dart';

/// Tarjeta translúcida de la celebración: entra desde abajo cuando [time] pasa de cero.
class CelebrationCard extends StatelessWidget {
  final double time;
  final Widget child;

  const CelebrationCard({super.key, required this.time, required this.child});

  @override
  Widget build(BuildContext context) {
    final shown = phase(time, 0, 0.45, Curves.easeOutCubic);
    return Opacity(
      opacity: shown,
      child: Transform.translate(
        offset: Offset(0, 28 * (1 - shown)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: child,
        ),
      ),
    );
  }
}
