import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:fit_tracker_app/features/workout/domain/streak_milestones.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/fire_motion.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/fire_painter.dart';

/// Avance hacia la próxima meta: una mecha que se quema desde donde quedó hasta hoy.
class MilestoneBar extends StatelessWidget {
  final int from;
  final int streak;
  final FlameColors flame;

  /// Segundos desde que aparece.
  final double time;

  const MilestoneBar({
    super.key,
    required this.from,
    required this.streak,
    required this.flame,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    final reached = from < streak && isMilestone(streak);
    final goal = reached ? streak : nextMilestone(streak);
    final burnt = phase(time, 0.25, 0.8, Curves.easeInOutCubic);
    return Opacity(
      opacity: phase(time, 0, 0.3),
      child: Column(
        children: [
          SizedBox(
            width: 240,
            height: 10,
            child: CustomPaint(
              painter: _FusePainter(lerpDouble(from / goal, streak / goal, burnt)!, flame),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            reached ? 'Siguiente meta: ${nextMilestone(streak)} días' : milestoneText(streak),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _FusePainter extends CustomPainter {
  final double value;
  final FlameColors flame;

  const _FusePainter(this.value, this.flame);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.height / 2;
    final start = Offset(r, r);
    final tip = Offset(lerpDouble(r, size.width - r, value)!, r);
    final line = Paint()
      ..strokeWidth = size.height
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(start, Offset(size.width - r, r),
          line..color = Colors.white.withValues(alpha: 0.12))
      ..drawLine(
          start,
          tip,
          line
            ..color = Colors.white
            ..shader = LinearGradient(colors: [flame.outer, flame.mid])
                .createShader(Rect.fromPoints(Offset.zero, Offset(tip.dx + r, size.height))))
      ..drawCircle(
          tip,
          r * 3,
          Paint()
            ..shader = RadialGradient(
              colors: [flame.mid.withValues(alpha: 0.7), flame.mid.withValues(alpha: 0)],
            ).createShader(Rect.fromCircle(center: tip, radius: r * 3)))
      ..drawCircle(tip, r * 0.75, Paint()..color = flame.core);
  }

  @override
  bool shouldRepaint(_FusePainter old) => old.value != value || old.flame != flame;
}
