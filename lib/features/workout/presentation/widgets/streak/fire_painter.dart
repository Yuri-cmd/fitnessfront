import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:fit_tracker_app/core/widgets/confetti.dart';
import 'package:fit_tracker_app/features/workout/domain/streak_milestones.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/fire_motion.dart';

/// Los colores de la llama, de afuera hacia adentro. Cambian con las rachas largas.
class FlameColors {
  final Color outer, mid, core;

  const FlameColors(this.outer, this.mid, this.core);

  static const orange = FlameColors(Color(0xFFFF4A17), Color(0xFFFF9A1F), Color(0xFFFFF1B8));
  static const blue = FlameColors(Color(0xFF2456FF), Color(0xFF35B6FF), Color(0xFFE6FBFF));
  static const violet = FlameColors(Color(0xFF8A2BFF), Color(0xFFFF4FD8), Color(0xFFFFE6FB));

  factory FlameColors.forStreak(int streak) => streak >= violetFlameAt
      ? violet
      : streak >= blueFlameAt
          ? blue
          : orange;
}

/// La llama con su resplandor, sus chispas y la onda del golpe. Se apoya un poco por debajo de su
/// espacio, detrás del número, y lo demás se sale de él hacia todos lados.
class FirePainter extends CustomPainter {
  static const _tallest = 260.0;

  final FireMotion fire;

  /// El shader de la llama. Null mientras carga.
  final ui.FragmentShader? flame;
  final FlameColors colors;

  /// Rayos de fondo, para los días especiales.
  final bool rays;

  FirePainter({
    required this.fire,
    required this.flame,
    required this.colors,
    this.rays = false,
  }) : super(repaint: fire);

  @override
  void paint(Canvas canvas, Size size) {
    final power = fire.power;
    final height = min(size.height, _tallest);
    final foot = Offset(size.width / 2, size.height + 18);
    final heart = foot - Offset(0, height * 0.35);
    _paintGlow(canvas, heart, height, power);
    if (rays) _paintRays(canvas, heart, height);
    _paintShockwave(canvas, foot, height);
    _paintFlame(canvas, foot, height, power);
    _paintSparks(canvas, foot, height, power);
  }

  void _paintGlow(Canvas canvas, Offset heart, double height, double power) {
    final area = Rect.fromCircle(center: heart, radius: height * (1.3 + 0.5 * power));
    canvas.drawRect(
      area,
      Paint()
        ..shader = RadialGradient(
          colors: [
            colors.outer.withValues(alpha: min(0.6, 0.34 * power)),
            colors.outer.withValues(alpha: min(0.2, 0.11 * power)),
            colors.outer.withValues(alpha: 0),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(area),
    );
  }

  void _paintRays(Canvas canvas, Offset heart, double height) {
    final shown = phase(fire.now, FireMotion.impact, 0.6, Curves.easeOut);
    if (shown == 0) return;
    final radius = height * 2.4 * shown;
    const count = 12;
    final wedges = Path();
    for (var i = 0; i < count; i++) {
      final angle = 2 * pi * i / count + 0.18 * fire.now;
      wedges
        ..moveTo(heart.dx, heart.dy)
        ..lineTo(heart.dx + radius * cos(angle - 0.12), heart.dy + radius * sin(angle - 0.12))
        ..lineTo(heart.dx + radius * cos(angle + 0.12), heart.dy + radius * sin(angle + 0.12))
        ..close();
    }
    canvas.drawPath(
      wedges,
      Paint()
        ..shader = RadialGradient(
          colors: [colors.mid.withValues(alpha: 0.24), colors.mid.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: heart, radius: radius)),
    );
  }

  /// Un destello y dos ondas que se abren desde el número cuando cae.
  void _paintShockwave(Canvas canvas, Offset foot, double height) {
    final age = phase(fire.now, FireMotion.impact, 0.7);
    if (age == 0 || age == 1) return;
    final center = foot + const Offset(0, 40);
    final flash = Rect.fromCircle(center: center, radius: height * 2);
    canvas.drawRect(
      flash,
      Paint()
        ..shader = RadialGradient(
          colors: [
            colors.core.withValues(alpha: 0.6 * exp(-7 * age)),
            colors.mid.withValues(alpha: 0),
          ],
        ).createShader(flash),
    );
    for (final delay in const [0.0, 0.16]) {
      final t = Curves.easeOutCubic.transform(((age - delay) / (1 - delay)).clamp(0.0, 1.0));
      canvas.drawCircle(
        center,
        40 + height * 1.9 * t,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1 + 13 * (1 - t)
          ..color = colors.mid.withValues(alpha: 0.75 * (1 - t) * (1 - 2 * delay)),
      );
    }
  }

  void _paintFlame(Canvas canvas, Offset foot, double height, double power) {
    final shader = flame;
    if (shader == null || power <= 0) return;
    // El lienzo mide 1.7 llamas y la base queda al 95 %, como espera el shader.
    final side = height * 1.7;
    shader
      ..setFloat(0, side)
      ..setFloat(1, side)
      ..setFloat(2, fire.now + 3)
      ..setFloat(3, power);
    for (final (i, c) in [colors.outer, colors.mid, colors.core].indexed) {
      shader
        ..setFloat(4 + 3 * i, c.r)
        ..setFloat(5 + 3 * i, c.g)
        ..setFloat(6 + 3 * i, c.b);
    }
    canvas
      ..save()
      ..translate(foot.dx - side / 2, foot.dy - 0.95 * side)
      ..drawRect(Offset.zero & Size.square(side), Paint()..shader = shader)
      ..restore();
  }

  void _paintSparks(Canvas canvas, Offset foot, double height, double power) {
    // Las que suben todo el tiempo.
    const steady = 26;
    for (var i = 0; i < steady; i++) {
      final turns = fire.now / (1.5 + 1.4 * spread(i, 1)) + spread(i, 2);
      final age = turns % 1;
      final k = i + steady * turns.floor();
      _spark(
        canvas,
        foot +
            Offset(
              (spread(k, 3) - 0.5) * 0.6 * height + 14 * sin(6 * age + k),
              -(0.5 + age * (0.6 + 0.8 * spread(k, 4))) * height,
            ),
        Offset.zero,
        1 + 1.6 * spread(k, 5),
        (1 - age) * min(1, 5 * age) * min(1, power),
      );
    }
    // Las que saltan en abanico cada vez que se aviva.
    for (final at in fire.blows) {
      final age = fire.now - at;
      for (var i = 0; i < 40; i++) {
        final life = 0.7 + 1.1 * spread(i, 6);
        if (age >= life) continue;
        final angle = (spread(i, 7) - 0.5) * 3.1;
        final speed = height * (1.4 + 3 * spread(i, 11));
        final slowed = exp(-2.6 * age);
        final along = Offset(sin(angle), -cos(angle));
        _spark(
          canvas,
          foot + along * (speed * (1 - slowed) / 2.6) + Offset(0, 0.5 * height * age * age),
          along * (speed * slowed * 0.035),
          1.2 + 1.8 * spread(i, 12),
          1 - age / life,
        );
      }
    }
  }

  /// Un punto de luz con su halo; [trail] es la estela que deja al moverse.
  void _spark(Canvas canvas, Offset at, Offset trail, double radius, double heat) {
    final paint = Paint()
      ..blendMode = BlendMode.plus
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(
          at - trail,
          at,
          paint
            ..strokeWidth = radius * 5
            ..color = colors.outer.withValues(alpha: 0.18 * heat))
      ..drawLine(
          at - trail,
          at,
          paint
            ..strokeWidth = radius * 2
            ..color = Color.lerp(colors.outer, colors.core, heat)!
                .withValues(alpha: min(1, 1.5 * heat)));
  }

  @override
  bool shouldRepaint(FirePainter old) =>
      old.flame != flame || old.colors != colors || old.rays != rays;
}
