import 'package:flutter/material.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/theme/app_radii.dart';
import 'capture_colors.dart';

class WeekActivityCard extends StatelessWidget {
  final List<bool> trainedDays;

  /// Días que toca entrenar por semana. `null` si el usuario no los eligió.
  final int? goal;
  final CaptureColors colors;

  const WeekActivityCard({
    super.key,
    required this.trainedDays,
    this.goal,
    required this.colors,
  });

  static const _labels = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final trained = trainedDays.where((d) => d).length;
    final missing = (goal ?? 0) - trained;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: colors.cardBg,
          borderRadius: BorderRadius.circular(AppRadii.xl),
          border: Border.all(color: colors.cardBorder),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (i) {
                final trained = i < trainedDays.length && trainedDays[i];
                return Column(
                  children: [
                    Text(_labels[i],
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color:
                                trained ? AppColors.primary : colors.muted)),
                    const SizedBox(height: 6),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 500),
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: trained
                            ? AppColors.primary
                            : colors.text.withValues(alpha: 0.07),
                        shape: BoxShape.circle,
                        border: trained
                            ? null
                            : Border.all(color: colors.cardBorder),
                      ),
                      child: trained
                          ? const Icon(Icons.check,
                              size: 15, color: Colors.white)
                          : null,
                    ),
                  ],
                );
              }),
            ),
            const SizedBox(height: 16),
            Divider(color: colors.cardBorder),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(missing > 0 ? '$trained / $goal' : '$trained',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary)),
                const SizedBox(width: 6),
                Text(trained == 1 && missing <= 0 ? 'día esta semana' : 'días esta semana',
                    style: TextStyle(fontSize: 13, color: colors.sub)),
              ],
            ),
            if (goal != null) ...[
              const SizedBox(height: 6),
              Text(missing > 0 ? '$missing más para completar tu semana 🏆' : '¡Semana completa! 🏆',
                  style: TextStyle(fontSize: 11, color: colors.muted)),
            ],
          ],
        ),
      ),
    );
  }
}
