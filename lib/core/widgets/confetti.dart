import 'dart:math';

import 'package:flutter/material.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';

const _colors = [
  AppColors.primary, Colors.white, Color(0xFFFFD166), Color(0xFF9BD8FF), Color(0xFFFF8A80),
];

/// Un número entre 0 y 1, siempre el mismo para cada pieza: reparte sin guardar estado.
double spread(int i, int salt) => (sin(i * 12.9898 + salt * 78.233) * 43758.5453) % 1;

/// Confeti que sale disparado de las dos esquinas de abajo y vuelve a caer. [progress] va de 0 a 1.
void paintConfetti(Canvas canvas, Size size, double progress, {int pieces = 36, double scale = 1}) {
  final t = 2.2 * progress;
  final fade = ((1 - progress) / 0.23).clamp(0.0, 1.0);
  for (var i = 0; i < pieces; i++) {
    final left = i.isEven;
    final across = size.width * (0.08 + 0.42 * spread(i, 8)) * (1 - exp(-1.8 * t));
    final up = size.height * ((1.7 + 1.1 * spread(i, 9)) * t - 1.21 * t * t);
    canvas
      ..save()
      ..translate(left ? across : size.width - across, size.height + 8 * scale - up)
      ..rotate((left ? 1 : -1) * (2 + 7 * spread(i, 10)) * t + i)
      ..drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: 5 * scale, height: 9 * scale),
            Radius.circular(1.5 * scale)),
        Paint()..color = _colors[i % _colors.length].withValues(alpha: fade),
      )
      ..restore();
  }
}
