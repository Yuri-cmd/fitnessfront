import 'dart:math';

import 'package:flutter/material.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/theme/app_radii.dart';
import 'package:fit_tracker_app/features/water/presentation/widgets/water_motion.dart';

/// Depósito que se llena con los vasos del día. Los números cambian a blanco donde los cubre el
/// agua, así que solo lleva cifras grandes: un texto pequeño cortado por las olas no se lee.
class WaterTank extends StatelessWidget {
  /// Azules sobre los que se lee el blanco.
  static const surface = Color(0xFF1B7BBB);
  static const deep = Color(0xFF0F5C94);

  final WaterMotion water;
  final int glasses;
  final int goal;

  /// Cambia el número sin animarlo, para quien pidió menos movimiento.
  final bool still;

  const WaterTank({
    super.key,
    required this.water,
    required this.glasses,
    required this.goal,
    this.still = false,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      container: true,
      label: '$glasses de $goal vasos',
      liveRegion: true,
      excludeSemantics: true,
      child: RepaintBoundary(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.md),
          child: ColoredBox(
            color: AppColors.secondary.withValues(alpha: dark ? 0.16 : 0.1),
            child: CustomPaint(
              painter: _BackWavePainter(water),
              foregroundPainter: _SplashPainter(water),
              child: Stack(
                children: [
                  _label(dark ? Colors.white : deep),
                  Positioned.fill(
                    child: ClipPath(
                      clipper: _UnderwaterClipper(water),
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [surface, deep],
                          ),
                        ),
                        child: _label(Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(Color color) => Container(
        constraints: const BoxConstraints(minHeight: 124),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              AnimatedSwitcher(
                duration: still ? Duration.zero : const Duration(milliseconds: 300),
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: animation.drive(CurveTween(curve: Curves.easeOutBack)),
                    child: child,
                  ),
                ),
                child: Text(
                  '$glasses',
                  key: ValueKey(glasses),
                  style: TextStyle(
                      fontSize: 60, height: 1.1, fontWeight: FontWeight.w800, color: color),
                ),
              ),
              Text(
                ' / $goal',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: color),
              ),
            ],
          ),
        ),
      );
}

/// La superficie del agua, desplazada [shift] a lo largo.
Path _surface(WaterMotion water, Size size, {double shift = 0, double lift = 0}) {
  final path = Path()..moveTo(0, water.surfaceAt(shift, size) - lift);
  for (var x = 6.0; x < size.width + 6; x += 6) {
    path.lineTo(x, water.surfaceAt(x + shift, size) - lift);
  }
  return path;
}

/// La superficie y todo lo que hay debajo.
Path _waterPath(WaterMotion water, Size size, {double shift = 0, double lift = 0}) =>
    _surface(water, size, shift: shift, lift: lift)
      ..lineTo(size.width + 6, size.height)
      ..lineTo(0, size.height)
      ..close();

class _UnderwaterClipper extends CustomClipper<Path> {
  final WaterMotion water;

  _UnderwaterClipper(this.water) : super(reclip: water);

  @override
  Path getClip(Size size) => _waterPath(water, size);

  @override
  bool shouldReclip(_UnderwaterClipper old) => old.water != water;
}

/// Una segunda ola más clara, detrás del texto, que da profundidad.
class _BackWavePainter extends CustomPainter {
  final WaterMotion water;

  _BackWavePainter(this.water) : super(repaint: water);

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
        _waterPath(water, size, shift: 90, lift: 4 + 4 * water.swell),
        Paint()..color = AppColors.secondary.withValues(alpha: 0.35),
      );

  @override
  bool shouldRepaint(_BackWavePainter old) => old.water != water;
}

/// Lo que va por delante: el brillo de la superficie, burbujas, gotas, salpicaduras y confeti.
class _SplashPainter extends CustomPainter {
  static const _confetti = [
    AppColors.primary, Colors.white, Color(0xFFFFD166), Color(0xFF9BD8FF), Color(0xFFFF8A80),
  ];

  final WaterMotion water;

  _SplashPainter(this.water) : super(repaint: water);

  /// Un número entre 0 y 1, siempre el mismo para cada pieza.
  static double _spread(int i, int salt) => (sin(i * 12.9898 + salt * 78.233) * 43758.5453) % 1;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      _surface(water, size, lift: -1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: 0.3),
    );
    _paintBubbles(canvas, size);
    for (final drop in water.drops) {
      final x = drop.x * size.width;
      final surface = water.surfaceAt(x, size);
      drop.landed ? _paintSplash(canvas, drop, x, surface) : _paintDrop(canvas, drop, x, surface);
    }
    _paintConfetti(canvas, size);
  }

  /// Suben mientras el agua se mueve y se desvanecen con la calma.
  void _paintBubbles(Canvas canvas, Size size) {
    final strength = min(1.0, water.swell * 3);
    if (strength < 0.03) return;
    for (var i = 0; i < 12; i++) {
      final x = _spread(i, 1) * size.width + 3 * sin(water.phase + i);
      final climb = (water.phase * (0.07 + 0.05 * _spread(i, 2)) + _spread(i, 3)) % 1;
      final top = max(0.0, water.surfaceAt(x, size)) + 6;
      final y = size.height + 6 - climb * (size.height + 6 - top);
      if (y < top) continue;
      canvas.drawCircle(
        Offset(x, y),
        1.5 + 2.5 * _spread(i, 4),
        Paint()..color = Colors.white.withValues(alpha: 0.4 * strength * (1 - climb * climb)),
      );
    }
  }

  void _paintDrop(Canvas canvas, WaterDrop drop, double x, double surface) {
    const r = 9.0;
    final t = (water.now - drop.at) / WaterMotion.fallTime;
    final y = -r + (max(surface, 0) + r) * t * t;
    canvas
      ..drawPath(
        Path()
          ..moveTo(x, y - 2.2 * r)
          ..cubicTo(x + 0.3 * r, y - 1.3 * r, x + r, y - 0.7 * r, x + r, y)
          ..arcToPoint(Offset(x - r, y), radius: const Radius.circular(r))
          ..cubicTo(x - r, y - 0.7 * r, x - 0.3 * r, y - 1.3 * r, x, y - 2.2 * r),
        Paint()..color = WaterTank.surface,
      )
      ..drawCircle(
          Offset(x - 3, y + 1), 2.2, Paint()..color = Colors.white.withValues(alpha: 0.55));
  }

  /// Gotas que saltan en abanico desde donde cayó la grande.
  void _paintSplash(Canvas canvas, WaterDrop drop, double x, double surface) {
    final age = water.now - drop.at - WaterMotion.fallTime;
    final fade = (1 - age / WaterMotion.splashTime).clamp(0.0, 1.0);
    for (var i = 0; i < 11; i++) {
      final angle = (i - 5 + 0.8 * (_spread(i, 5) - 0.5)) * 0.22;
      final speed = 150 + 130 * _spread(i, 6);
      final dx = speed * sin(angle) * age;
      final dy = -speed * cos(angle) * age + 280 * age * age;
      if (dy > 4) continue;
      canvas.drawCircle(
        Offset(x + dx, surface + dy),
        (2.2 + 2.8 * _spread(i, 7)) * (0.4 + 0.6 * fade),
        Paint()..color = WaterTank.surface.withValues(alpha: fade),
      );
    }
  }

  /// Sale disparado de las dos esquinas de abajo y vuelve a caer.
  void _paintConfetti(Canvas canvas, Size size) {
    final t = water.party;
    if (t == null) return;
    final fade = ((WaterMotion.partyTime - t) / 0.5).clamp(0.0, 1.0);
    for (var i = 0; i < 36; i++) {
      final left = i.isEven;
      final across = size.width * (0.08 + 0.42 * _spread(i, 8)) * (1 - exp(-1.8 * t));
      final up = size.height * (1.7 + 1.1 * _spread(i, 9));
      canvas
        ..save()
        ..translate(left ? across : size.width - across, size.height + 8 - up * t + 150 * t * t)
        ..rotate((left ? 1 : -1) * (2 + 7 * _spread(i, 10)) * t + i)
        ..drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset.zero, width: 5, height: 9), const Radius.circular(1.5)),
          Paint()..color = _confetti[i % _confetti.length].withValues(alpha: fade),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_SplashPainter old) => old.water != water;
}
