import 'dart:math';

import 'package:flutter/material.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/fire_motion.dart';

/// Los días de racha: el número nuevo cae como un sello sobre el de antes.
class StreakNumber extends StatelessWidget {
  final int from;
  final int streak;

  /// Segundos desde el golpe; negativo mientras cae.
  final double time;
  final Color glow;

  const StreakNumber({
    super.key,
    required this.from,
    required this.streak,
    required this.time,
    required this.glow,
  });

  @override
  Widget build(BuildContext context) {
    final fall = phase(time, -0.2, 0.2, Curves.easeIn);
    final scale = time < 0 ? 3.6 - 2.6 * fall : 1 - 0.12 * exp(-9 * time) * cos(26 * time);
    return Stack(
      alignment: Alignment.center,
      children: [
        if (from != streak && time < 0)
          Opacity(
            opacity: 0.45 * phase(time, -0.8, 0.3) * (1 - fall),
            child: _digits(from),
          ),
        Opacity(
          opacity: min(1, 1.6 * fall),
          child: Transform.scale(scale: scale, child: _digits(streak)),
        ),
      ],
    );
  }

  Widget _digits(int days) => Text(
        '$days',
        maxLines: 1,
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: 116,
          height: 0.86,
          leadingDistribution: TextLeadingDistribution.even,
          fontWeight: FontWeight.w900,
          letterSpacing: -5,
          color: Colors.white,
          shadows: [
            Shadow(color: glow.withValues(alpha: 0.9), blurRadius: 34),
            const Shadow(color: Color(0xB3000000), blurRadius: 10, offset: Offset(0, 2)),
          ],
        ),
      );
}
