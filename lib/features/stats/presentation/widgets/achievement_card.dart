import 'package:flutter/material.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/features/stats/data/models/stats_models.dart';
import 'package:fit_tracker_app/features/stats/presentation/controllers/stats_controller.dart';

/// Dorada si ya lo consiguió; si le falta, apagada y con su avance.
class AchievementCard extends StatelessWidget {
  final Achievement achievement;

  const AchievementCard({super.key, required this.achievement});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final earnedAt = achievement.earnedAt;
    final earned = earnedAt != null;
    final accent = earned ? AppColors.gold : scheme.onSurface;
    final progress = achievement.progressLabel;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: earned ? 0.3 : 0.07)),
        boxShadow: [
          if (earned)
            BoxShadow(
              color: AppColors.gold.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: earned ? 0.1 : 0.05),
              shape: BoxShape.circle,
              border: Border.all(
                  color: accent.withValues(alpha: earned ? 0.35 : 0.08), width: 1.5),
            ),
            child: Opacity(
              opacity: earned ? 1 : 0.45,
              child: Text(
                StatsController.resolveIcon(achievement.icon),
                style: const TextStyle(fontSize: 30),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  achievement.name,
                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
                ),
                if (achievement.description != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    achievement.description!,
                    style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                  ),
                ],
                if (earned) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded,
                          size: 11, color: AppColors.gold),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          StatsController.formatDate(earnedAt.toIso8601String()),
                          style: TextStyle(
                              fontSize: 11,
                              color: AppColors.accentText(context, AppColors.gold),
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ] else if (progress != null) ...[
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: (achievement.progress / achievement.threshold).clamp(0.0, 1.0).toDouble(),
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(6),
                    color: AppColors.primary,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    progress,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (earned) ...[
            const SizedBox(width: 8),
            const Icon(Icons.verified_rounded, color: AppColors.gold, size: 22),
          ],
        ],
      ),
    );
  }
}
