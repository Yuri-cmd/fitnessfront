import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fit_tracker_app/core/constants/app_constants.dart';
import 'package:fit_tracker_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:fit_tracker_app/features/nutrition/data/models/nutrition_models.dart';
import 'package:fit_tracker_app/features/nutrition/data/services/nutrition_service.dart';

class NutritionController extends GetxController {
  final NutritionService _service;

  NutritionController(this._service);

  final day = Rx<NutritionDay?>(null);
  final plan = Rx<DietPlan?>(null);
  final coach = Rx<CoachAnswer?>(null);
  final missingProfile = <String>[].obs;
  final isLoading = false.obs;
  final loadFailed = false.obs;
  final isAnalyzing = false.obs;
  final isGenerating = false.obs;
  final isAsking = false.obs;

  /// Cabeceras para descargar las fotos, que son privadas.
  Map<String, String> photoHeaders = const {};

  String get _today => DateFormat('yyyy-MM-dd').format(DateTime.now());

  @override
  void onInit() {
    super.onInit();
    // Al cerrar sesión no debe quedar nada del usuario anterior en memoria.
    ever(Get.find<AuthController>().isAuthenticated, (bool authenticated) {
      if (!authenticated) {
        day.value = null;
        plan.value = null;
        coach.value = null;
        missingProfile.clear();
        photoHeaders = const {};
      }
    });
  }

  Future<void> load() async {
    isLoading.value = true;
    loadFailed.value = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(AppConstants.authTokenKey);
      photoHeaders = {'Authorization': 'Bearer $token'};

      final responses = await Future.wait([
        _service.getDay(_today),
        _service.getPlan(),
      ]);
      day.value = NutritionDay.fromJson(responses[0].data as Map<String, dynamic>);
      final data = responses[1].data as Map<String, dynamic>;
      plan.value = data['plan'] == null
          ? null
          : DietPlan.fromJson(data['plan'] as Map<String, dynamic>);
      missingProfile.value =
          (data['missing_profile'] as List<dynamic>? ?? []).cast<String>();
    } catch (e) {
      debugPrint('Nutrition load error: $e');
      loadFailed.value = true;
    }
    isLoading.value = false;
  }

  /// Devuelve `null` si salió bien, o el mensaje de error para mostrar.
  Future<String?> addMeal({
    required String mealType,
    String? description,
    XFile? photo,
  }) async {
    isAnalyzing.value = true;
    String? error;
    try {
      await _service.addMeal(
        mealType: mealType,
        date: _today,
        description: description,
        photo: photo,
      );
      coach.value = null;
      await load();
    } catch (e) {
      error = _message(e);
    }
    isAnalyzing.value = false;
    return error;
  }

  Future<String?> deleteMeal(int id) async {
    try {
      await _service.deleteMeal(id);
      coach.value = null;
      await load();
      return null;
    } catch (e) {
      return _message(e);
    }
  }

  Future<String?> generatePlan(Map<String, dynamic> preferences) async {
    isGenerating.value = true;
    String? error;
    try {
      await _service.generatePlan(preferences);
      await load();
    } catch (e) {
      error = _message(e);
    }
    isGenerating.value = false;
    return error;
  }

  Future<String?> ask([String? question]) async {
    isAsking.value = true;
    String? error;
    try {
      final response = await _service.review(_today, question);
      coach.value = CoachAnswer.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      error = _message(e);
    }
    isAsking.value = false;
    return error;
  }

  String _message(Object error) {
    debugPrint('Nutrition error: $error');
    if (error is DioException) {
      final status = error.response?.statusCode;
      final data = error.response?.data;
      if (status == 429) return 'Hiciste muchas consultas seguidas. Espera un minuto.';
      if ((status == 422 || status == 503) && data is Map && data['message'] != null) {
        return data['message'].toString();
      }
      if (status == 413) return 'La foto pesa demasiado.';
    }
    return 'No se pudo conectar. Revisa tu internet e inténtalo de nuevo.';
  }
}
