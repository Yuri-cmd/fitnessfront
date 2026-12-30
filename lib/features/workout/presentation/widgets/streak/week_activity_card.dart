import 'package:flutter/material.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/celebration_card.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/fire_motion.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/fire_painter.dart';

/// Los días entrenados de la semana, que se encienden uno a uno y terminan en el de hoy.
class WeekActivityCard extends StatelessWidget {
  final List<bool> trainedDays;

  /// Días que toca entrenar por semana. `null` si el usuario no los eligió.
  final int? goal;

  /// Día de la semana de hoy: 1 es lunes.
  final int today;
  final FlameColors flame;

  /// Segundos desde que aparece. Por defecto, ya terminada.
  final double time;

  const WeekActivityCard({
    super.key,
    required this.trainedDays,
    this.goal,
    required this.today,
    this.flame = FlameColors.orange,
    this.time = double.maxFinite,
  });

  static const _labels = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  /// Cuándo se enciende un día que tiene [before] días entrenados antes.
  static double _litAt(int before, {bool today = false}) => 0.35 + 0.1 * before + (today ? 0.25 : 0);

  /// Cuándo se enciende el de hoy, con [trained] días entrenados en la semana.
  static double todayAt(int trained) => _litAt(trained - 1, today: true);

  @override
  Widget build(BuildContext context) {
    final trained = trainedDays.where((d) => d).length;
    final missing = (goal ?? 0) - trained;
    final told = phase(time, todayAt(trained), 0.3);
    return CelebrationCard(
      time: time,
      child: Column(
        children: [
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(child: _day(i, trainedDays.take(i).where((d) => d).length)),
            ],
          ),
          const SizedBox(height: 12),
          Text.rich(
            TextSpan(children: [
              TextSpan(
                text: missing > 0 ? '$trained / $goal' : '$trained',
                style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
              TextSpan(
                  text: trained == 1 && missing <= 0 ? ' día esta semana' : ' días esta semana'),
            ]),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: Colors.white),
          ),
          if (goal != null)
            Opacity(
              opacity: told,
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  missing > 0 ? '$missing más para completar tu semana 🏆' : '¡Semana completa! 🏆',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: missing > 0 ? FontWeight.w500 : FontWeight.w700,
                    color: missing > 0 ? Colors.white70 : AppColors.primary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _day(int i, int before) {
    final isToday = i + 1 == today;
    final done = i < trainedDays.length && trainedDays[i];
    final lit = done ? _litAt(before, today: isToday) : double.infinity;
    final pop = phase(time, lit, 0.4, Curves.easeOutBack);
    final wave = phase(time, lit, 0.6, Curves.easeOut);
    return Column(
      children: [
        Text(
          _labels[i],
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: isToday ? Colors.white : Colors.white54,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox.square(
          dimension: 36,
          child: Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                ),
              ),
              if (isToday && wave > 0 && wave < 1)
                Transform.scale(
                  scale: 1 + 1.3 * wave,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: flame.mid.withValues(alpha: 1 - wave), width: 3 * (1 - wave)),
                    ),
                  ),
                ),
              if (pop > 0)
                Transform.scale(
                  scale: pop * (isToday ? 1.12 : 1),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary,
                      gradient: isToday
                          ? LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [flame.mid, flame.outer],
                            )
                          : null,
                      boxShadow: isToday
                          ? [BoxShadow(color: flame.outer.withValues(alpha: 0.6), blurRadius: 16)]
                          : null,
                    ),
                    child: Icon(
                      isToday ? Icons.local_fire_department_rounded : Icons.check_rounded,
                      size: 20,
                      color: isToday ? Colors.white : AppColors.onPrimary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
