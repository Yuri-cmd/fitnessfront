import 'package:flutter/material.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/theme/app_radii.dart';

// ─── Active session banner ────────────────────────────────────────────────────

class ActiveSessionBanner extends StatelessWidget {
  final VoidCallback onResume;
  final VoidCallback onDiscard;
  const ActiveSessionBanner(
      {super.key, required this.onResume, required this.onDiscard});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary.withValues(alpha: 0.12),
      child: InkWell(
        onTap: onResume,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: const Icon(Icons.fitness_center_rounded,
                    size: 18, color: Colors.black87),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sesión activa',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: Theme.of(context).colorScheme.onSurface)),
                    Text('Toca para continuar tu entrenamiento',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            fontSize: 11, color: Theme.of(context).colorScheme.onSurface)),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 18),
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                tooltip: 'Descartar sesión',
                onPressed: onDiscard,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
