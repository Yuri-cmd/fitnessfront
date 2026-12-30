import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fit_tracker_app/core/constants/app_constants.dart';
import 'package:fit_tracker_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:fit_tracker_app/features/checkin/data/checkin_models.dart';
import 'package:fit_tracker_app/features/checkin/data/checkin_service.dart';
import 'package:fit_tracker_app/features/metrics/presentation/controllers/fitness_controller.dart';

class CheckinController extends GetxController {
  final CheckinService _service;

  CheckinController(this._service);

  final status = Rx<CheckinStatus?>(null);
  final isLoading = false.obs;
  final snoozed = false.obs;

  /// Las fotos son privadas: se descargan con la sesión.
  Map<String, String> photoHeaders = const {};

  static const _snoozeKey = 'checkin_snoozed_until';

  @override
  void onInit() {
    super.onInit();
    ever(Get.find<AuthController>().isAuthenticated, (bool authenticated) {
      if (!authenticated) {
        status.value = null;
        photoHeaders = const {};
        PaintingBinding.instance.imageCache.clear();
        PaintingBinding.instance.imageCache.clearLiveImages();
      }
    });
  }

  /// Toca control y no se pospuso: se muestra el aviso en Inicio.
  bool get shouldRemind {
    final s = status.value;
    return s != null && s.canCheckIn && s.blockedCode != 'minor' && !snoozed.value;
  }

  Future<void> load() async {
    isLoading.value = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      photoHeaders = {'Authorization': 'Bearer ${prefs.getString(AppConstants.authTokenKey)}'};
      final until = DateTime.tryParse(prefs.getString(_snoozeKey) ?? '');
      snoozed.value = until != null && DateTime.now().isBefore(until);
      status.value = await _service.getStatus();
    } catch (e) {
      debugPrint('Checkin load error: $e');
    }
    isLoading.value = false;
  }

  /// Quien ya empezó pospone su control hasta mañana; a quien no, se le vuelve a ofrecer en una semana.
  Future<void> snooze() async {
    snoozed.value = true;
    final days = status.value?.isFirst ?? true ? 7 : 1;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _snoozeKey, DateTime.now().add(Duration(days: days)).toIso8601String());
  }

  Future<({double? weight, String? error})> readScale(XFile photo) async {
    try {
      return (weight: await _service.readScale(photo), error: null);
    } catch (e) {
      return (weight: null, error: _message(e));
    }
  }

  Future<({Checkin? checkin, String? error})> create(
      double weight, Map<PhotoView, XFile> photos) async {
    try {
      final checkin = await _service.create(weight, photos);
      final fitness = Get.find<FitnessController>();
      await Future.wait([load(), fitness.loadProfile(), fitness.loadWeightLogs()]);
      return (checkin: checkin, error: null);
    } catch (e) {
      return (checkin: null, error: _message(e));
    }
  }

  Future<String?> analyze(int id) => _run(() => _service.analyze(id));

  Future<String?> delete(int id) => _run(() => _service.delete(id));

  Future<String?> _run(Future<void> Function() action) async {
    String? error;
    try {
      await action();
    } catch (e) {
      error = _message(e);
    }
    await load();
    return error;
  }

  String _message(Object error) {
    debugPrint('Checkin error: $error');
    if (error is DioException) {
      final code = error.response?.statusCode;
      final data = error.response?.data;
      if (code == 429) return 'Hiciste muchos intentos seguidos. Espera un minuto.';
      if (code == 413) return 'Las fotos pesan demasiado.';
      if ([403, 409, 422, 503].contains(code) && data is Map && data['message'] != null) {
        return data['message'].toString();
      }
    }
    return 'No se pudo conectar. Revisa tu internet e inténtalo de nuevo.';
  }
}
