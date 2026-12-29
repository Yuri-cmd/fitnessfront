import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fit_tracker_app/core/network/dio_client.dart';
import 'package:fit_tracker_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:fit_tracker_app/features/notifications/data/services/notification_settings_service.dart';
import 'package:fit_tracker_app/features/report/report_models.dart';

/// Resumen semanal con IA.
class ReportController extends GetxController {
  final Dio _dio;

  ReportController(DioClient client) : _dio = client.dio;

  static void init() {
    Get.put(ReportController(Get.find<DioClient>()), permanent: true);
  }

  static const _seenKey = 'weekly_report_seen';

  final status = Rx<WeeklyReportStatus?>(null);
  final isGenerating = false.obs;
  final seen = true.obs;
  int? _sentOffset;

  @override
  void onInit() {
    super.onInit();
    ever(Get.find<AuthController>().isAuthenticated, (bool authenticated) {
      if (!authenticated) {
        status.value = null;
        _sentOffset = null;
      }
    });
  }

  /// Hay un resumen nuevo que todavía no se abrió.
  bool get shouldShow => (status.value?.available ?? false) && !seen.value;

  Future<void> load() async {
    try {
      await _syncTimeZone();
      final response = await _dio.get('/reports/weekly');
      final value = WeeklyReportStatus.fromJson(response.data as Map<String, dynamic>);
      final prefs = await SharedPreferences.getInstance();
      seen.value = prefs.getString(_seenKey) == value.weekStart.toIso8601String();
      status.value = value;
    } catch (e) {
      debugPrint('Weekly report unavailable: $e');
    }
  }

  /// Con la hora local el servidor sabe cuándo empieza tu semana y a qué hora avisarte.
  Future<void> _syncTimeZone() async {
    final offset = DateTime.now().timeZoneOffset.inMinutes;
    if (_sentOffset == offset) return;
    try {
      await Get.find<NotificationSettingsService>().updateSettings({'utc_offset': offset});
      _sentOffset = offset;
    } catch (e) {
      debugPrint('Time zone sync failed: $e');
    }
  }

  Future<void> markSeen() async {
    final week = status.value?.weekStart;
    if (week == null) return;
    seen.value = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_seenKey, week.toIso8601String());
  }

  /// Devuelve `null` si salió bien, o el mensaje de error para mostrar.
  Future<String?> generate() async {
    isGenerating.value = true;
    String? error;
    try {
      await _dio.post('/reports/weekly',
          options: Options(receiveTimeout: const Duration(seconds: 140)));
      await load();
    } catch (e) {
      debugPrint('Weekly report error: $e');
      final response = e is DioException ? e.response : null;
      final data = response?.data;
      error = response?.statusCode == 429
          ? 'Hiciste muchas consultas seguidas. Espera un minuto.'
          : [422, 503].contains(response?.statusCode) && data is Map && data['message'] != null
              ? data['message'].toString()
              : 'No se pudo conectar. Revisa tu internet e inténtalo de nuevo.';
    }
    isGenerating.value = false;
    return error;
  }
}
