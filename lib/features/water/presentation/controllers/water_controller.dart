import 'dart:math';

import 'package:dio/dio.dart' show Response;
import 'package:get/get.dart' hide Response;
import 'package:fit_tracker_app/features/streak/presentation/controllers/streak_controller.dart';
import 'package:fit_tracker_app/features/water/data/services/water_service.dart';

class WaterController extends GetxController {
  static const mlPerGlass = 250;

  final WaterService _waterService;

  WaterController(this._waterService);

  /// Vasos de hoy, contando los que todavía se están guardando.
  final glasses = 0.obs;
  final goalGlasses = 8.obs;

  int _saved = 0;
  int _saving = 0;
  Future<void> _queue = Future.value();

  double get progress => progressAt(glasses.value);
  double progressAt(int glasses) => (glasses / goalGlasses.value).clamp(0.0, 1.0);

  String get statusText {
    final left = goalGlasses.value - glasses.value;
    if (left <= 0) return '¡Meta cumplida! 🎉';
    if (glasses.value == 0) return 'Empieza con un vaso';
    if (left == 1) return '¡Solo te falta un vaso!';
    return '${progress < 0.5 ? '¡Buen comienzo!' : '¡Vas muy bien!'} Te faltan $left vasos';
  }

  @override
  void onInit() {
    super.onInit();
    loadTodayWater();
  }

  Future<void> loadTodayWater() => _change(0, _waterService.getTodayWater);

  /// Se ve al instante. Si no se pudo guardar, se descuenta y devuelve false.
  Future<bool> addGlass() async {
    final ok = await _change(1, () => _waterService.logGlasses(1));
    // Cumplir la meta suma un día a la racha de agua, que se ve en Inicio.
    if (ok && _saved == goalGlasses.value && Get.isRegistered<StreakController>()) {
      Get.find<StreakController>().load();
    }
    return ok;
  }

  Future<bool> removeGlass() async =>
      glasses.value == 0 || await _change(-1, _waterService.removeLastGlass);

  /// Los cambios se envían de a uno y en orden, para que varios toques seguidos no se pisen.
  Future<bool> _change(int delta, Future<Response> Function() send) {
    _saving += delta;
    _show();
    final change = _queue.then((_) async {
      var ok = true;
      try {
        final data = (await send()).data as Map<String, dynamic>;
        _saved = (data['glasses'] as num).toInt();
        goalGlasses.value = (data['goal_glasses'] as num).toInt();
      } catch (_) {
        ok = false;
      }
      _saving -= delta;
      _show();
      return ok;
    });
    _queue = change;
    return change;
  }

  void _show() => glasses.value = max(0, _saved + _saving);
}
