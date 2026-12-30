import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

/// Avance de 0 a 1 de algo que empieza en [start] y dura [length] segundos.
double phase(double time, double start, double length, [Curve curve = Curves.linear]) =>
    curve.transform(((time - start) / length).clamp(0.0, 1.0));

/// El fuego de la racha: arde bajo, como quedó el último día, hasta que cae el número nuevo.
///
/// Todo se calcula con el reloj [now], en segundos, así que se ve igual en cualquier pantalla.
class FireMotion extends ChangeNotifier {
  /// Cuándo cae el número.
  static const impact = 0.95;

  /// Cuánto arde antes del golpe, de 0 a 1.
  final double embers;

  /// Cuándo se avivó: con el golpe y con cada toque.
  final List<double> blows = [];

  double _now = 0;

  FireMotion({required this.embers});

  double get now => _now;

  /// Con cuánta fuerza arde: 1 en reposo, más recién avivado.
  double get power {
    final lit = _now < impact
        ? embers * phase(_now, 0.1, 0.5, Curves.easeOut)
        : 1 - (1 - embers) * exp(-7 * (_now - impact));
    var flare = 0.0;
    for (final at in blows) {
      flare += exp(-2.2 * (_now - at)) - exp(-12 * (_now - at));
    }
    return lit + min(0.9, flare);
  }

  /// Aviva el fuego y suelta chispas.
  void blow() {
    blows.add(_now);
    notifyListeners();
  }

  void advance(double now) {
    _now = now;
    blows.removeWhere((at) => now - at > 4);
    notifyListeners();
  }
}
