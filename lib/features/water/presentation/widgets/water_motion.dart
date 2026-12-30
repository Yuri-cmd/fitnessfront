import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';

/// Una gota que cae al depósito.
class WaterDrop {
  /// Momento en que se suelta.
  final double at;

  /// Dónde cae, de 0 a 1 a lo ancho.
  final double x;

  /// Con esta se cumple la meta.
  final bool celebrates;

  bool landed = false;

  WaterDrop(this.at, this.x, this.celebrates);
}

/// El agua de un depósito: su nivel, las olas, las gotas que caen y la celebración.
///
/// Todo se calcula con el reloj [now], en segundos, así que se ve igual en cualquier pantalla.
/// Las olas pierden fuerza solas: con el agua en calma ([isCalm]) ya no hace falta dibujar más.
class WaterMotion extends ChangeNotifier {
  static const fallTime = 0.32;
  static const splashTime = 0.8;
  static const partyTime = 2.2;

  /// Lo que tardan las olas en perder dos tercios de su fuerza.
  static const _calming = 1.7;
  static final _spring = SpringDescription.withDampingRatio(mass: 1, stiffness: 40, ratio: 0.5);

  final List<WaterDrop> drops = [];

  double _now = 0;
  double _target = 0;
  SpringSimulation _rise = SpringSimulation(_spring, 0, 0, 0);
  double _risingSince = 0;
  double _stirred = 0;
  double _stirredAt = 0;
  double _phaseThen = 0;
  double? _partySince;

  double get now => _now;

  /// Qué tan lleno está, de 0 a 1. Al subir se pasa un poco y vuelve.
  double get level => max(0, _rise.x(_now - _risingSince));

  /// Fuerza de las olas, de 0 a 1.
  double get swell => _stirred * exp(-(_now - _stirredAt) / _calming);

  /// Avance de las olas: van más lento a medida que se calman.
  double get phase => _phaseThen + 7 * _calming * (_stirred - swell);

  /// Segundos desde que empezó la celebración, o null si no hay.
  double? get party => _partySince == null ? null : _now - _partySince!;

  bool get isCalm =>
      drops.isEmpty && _partySince == null && swell < 0.01 && _rise.isDone(_now - _risingSince);

  /// Lleva el nivel hasta [level] sin gotas, por ejemplo al cargar o al quitar un vaso.
  void fillTo(double level) {
    if (level == _target) return;
    _target = level;
    _flow();
    stir(0.5);
  }

  /// Suelta una gota. El nivel sube cuando toca el agua.
  void pour(double level, {bool celebrate = false}) {
    _target = level;
    drops.add(WaterDrop(_now, drops.length.isEven ? 0.2 : 0.8, celebrate));
    notifyListeners();
  }

  /// Agita el agua sin cambiar su nivel.
  void stir(double force) {
    final from = phase;
    final strongest = max(swell, force);
    _phaseThen = from;
    _stirred = strongest;
    _stirredAt = _now;
    notifyListeners();
  }

  void advance(double now) {
    _now = now;
    for (final drop in drops) {
      if (drop.landed || _now - drop.at < fallTime) continue;
      drop.landed = true;
      _flow();
      stir(1);
      if (drop.celebrates) _partySince = _now;
    }
    drops.removeWhere((d) => _now - d.at > fallTime + splashTime);
    if ((party ?? 0) > partyTime) _partySince = null;
    notifyListeners();
  }

  /// Deja todo quieto en su sitio, para quien pidió menos movimiento.
  void settle() {
    drops.clear();
    _partySince = null;
    _stirred = 0;
    _rise = SpringSimulation(_spring, _target, _target, 0);
    notifyListeners();
  }

  void _flow() {
    final t = _now - _risingSince;
    _rise = SpringSimulation(_spring, _rise.x(t), _target, _rise.dx(t));
    _risingSince = _now;
  }

  /// Altura de la superficie en [x], medida desde arriba.
  double surfaceAt(double x, Size size) {
    final wave = 2 + 7 * swell;
    final k = 2 * pi / max(200, size.width * 0.8);
    // Lleno deja un respiro arriba, para que las olas se sigan viendo.
    var y = lerpDouble(size.height * 0.93, 10, level)!;
    y += wave * (0.6 * sin(k * x + phase) + 0.4 * sin(1.9 * k * x - 1.3 * phase + 1.2));
    for (final drop in drops) {
      if (!drop.landed) continue;
      // La gota hunde el agua, que rebota y se va extendiendo.
      final age = _now - drop.at - fallTime;
      final reach = (x - drop.x * size.width) / (16 + 90 * age);
      y += 14 * exp(-4 * age) * sin(15 * age) * exp(-reach * reach);
    }
    return y;
  }
}
