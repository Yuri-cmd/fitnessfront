import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Response;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fit_tracker_app/core/constants/app_constants.dart';
import 'package:fit_tracker_app/core/services/auth_events.dart';
import 'package:fit_tracker_app/core/services/notification_service.dart';
import 'package:fit_tracker_app/core/utils/proper_name.dart';
import 'package:fit_tracker_app/features/auth/data/models/auth_response.dart';
import 'package:fit_tracker_app/features/auth/data/services/auth_service.dart';
import 'package:fit_tracker_app/features/auth/data/services/biometric_service.dart';

class AuthController extends GetxController {
  final AuthService _authService;
  final BiometricService _biometricService = BiometricService();

  final isAuthenticated = false.obs;
  final isLoading = false.obs;
  final isInitialized = false.obs;
  final registerError = Rx<String?>(null);
  final userName = 'Atleta'.obs;
  final isBiometricEnabled = false.obs;
  final isBiometricAvailable = false.obs;

  late final StreamSubscription<void> _unauthorizedSub;

  AuthController(this._authService);

  @override
  void onInit() {
    super.onInit();
    _unauthorizedSub = AuthEvents.onUnauthorized.listen((_) => _forceLogout());
    checkAuth();
  }

  @override
  void onClose() {
    _unauthorizedSub.cancel();
    super.onClose();
  }

  Future<void> _forceLogout() async {
    if (!isAuthenticated.value) return;
    isAuthenticated.value = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.authTokenKey);
    await prefs.remove(AppConstants.userNameKey);
    userName.value = 'Atleta';
    Get.snackbar(
      'Sesión expirada',
      'Tu sesión expiró. Por favor vuelve a iniciar sesión.',
      duration: const Duration(seconds: 4),
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> checkAuth() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(AppConstants.authTokenKey);
    final name = prefs.getString(AppConstants.userNameKey);
    isBiometricEnabled.value =
        prefs.getBool(AppConstants.biometricEnabledKey) ?? false;
    isBiometricAvailable.value = await _biometricService.isAvailable();
    if (name != null) userName.value = properName(name);
    final hasBiometric =
        isBiometricEnabled.value && isBiometricAvailable.value;
    isAuthenticated.value = token != null && !hasBiometric;
    isInitialized.value = true;
    debugPrint('🔑 AUTH TOKEN (stored): ${token != null ? "[set]" : "[empty]"}');
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.biometricEnabledKey, enabled);
    isBiometricEnabled.value = enabled;
  }

  Future<bool> loginWithBiometrics() async {
    if (!isBiometricAvailable.value || !isBiometricEnabled.value) return false;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(AppConstants.authTokenKey) == null) return false;
    final authenticated = await _biometricService.authenticate();
    if (authenticated) isAuthenticated.value = true;
    return authenticated;
  }

  Future<bool> register(
    String name,
    String email,
    String password, {
    String? birthDate,
  }) async {
    isLoading.value = true;
    registerError.value = null;
    try {
      final payload = <String, dynamic>{
        'name': name,
        'email': email,
        'password': password,
      };
      if (birthDate != null) payload['birth_date'] = birthDate;
      final response = await _authService.register(payload);
      final code = response.statusCode ?? 0;
      if (code >= 200 && code < 300) {
        // Cuenta nueva: el recorrido se muestra aunque otra persona ya lo viera en este teléfono.
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(AppConstants.tourSeenKey);
        await _startSession(response);
        isLoading.value = false;
        return true;
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 422) {
        final errors =
            (e.response?.data as Map<String, dynamic>?)?['errors'] as Map?;
        registerError.value = errors?['email'] != null
            ? 'Este correo ya está registrado.'
            : 'Datos inválidos. Revisa los campos.';
      } else {
        registerError.value = 'Error de conexión. Intenta de nuevo.';
      }
      debugPrint('Register error: $e');
    } catch (e) {
      registerError.value = 'Error inesperado. Intenta de nuevo.';
      debugPrint('Register error: $e');
    }
    isLoading.value = false;
    return false;
  }

  Future<bool> login(String email, String password) async {
    isLoading.value = true;
    try {
      final response = await _authService.login(email, password);
      if (response.statusCode == 200) {
        await _startSession(response);
        isLoading.value = false;
        return true;
      }
    } catch (e) {
      debugPrint(e.toString());
    }
    isLoading.value = false;
    return false;
  }

  /// Guarda la sesión que abre el servidor al entrar, registrarse o recuperar la contraseña.
  Future<void> _startSession(Response response) async {
    final session = AuthResponse.fromJson(response.data as Map<String, dynamic>);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.authTokenKey, session.token);
    await prefs.setString(AppConstants.userNameKey, session.name);
    userName.value = properName(session.name);
    isBiometricAvailable.value = await _biometricService.isAvailable();
    isAuthenticated.value = true;
  }

  /// Pide por correo el código para crear una contraseña nueva.
  /// null = enviado; si no, qué pasó.
  Future<String?> sendPasswordCode(String email) =>
      _recover(() => _authService.sendPasswordCode(email));

  /// Cambia la contraseña con el código del correo e inicia sesión.
  /// null = listo; si no, qué pasó.
  Future<String?> resetPassword({
    required String email,
    required String code,
    required String password,
  }) =>
      _recover(() async => _startSession(await _authService.resetPassword(
          email: email, code: code, password: password)));

  Future<String?> _recover(Future<void> Function() request) async {
    isLoading.value = true;
    try {
      await request();
      return null;
    } on DioException catch (e) {
      // En estos casos el servidor explica en español qué pasó y qué hacer.
      final data = e.response?.data;
      if (const [422, 429, 503].contains(e.response?.statusCode) && data is Map) {
        final message = data['message'];
        if (message is String) return message;
      }
      return 'No pudimos conectar. Revisa tu internet e intenta de nuevo.';
    } catch (e) {
      debugPrint('Recover error: $e');
      return 'Error inesperado. Intenta de nuevo.';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    await Get.find<NotificationService>().unregister();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.authTokenKey);
    await prefs.remove(AppConstants.userNameKey);
    isAuthenticated.value = false;
    userName.value = 'Atleta';
  }

  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await _authService.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      return null; // null = éxito
    } on DioException catch (e) {
      if (e.response?.statusCode == 422) {
        final errors =
            (e.response?.data as Map<String, dynamic>?)?['errors'] as Map?;
        if (errors?['current_password'] != null) {
          return 'La contraseña actual es incorrecta.';
        }
        return 'La nueva contraseña no cumple los requisitos.';
      }
      return 'Error de conexión. Intenta de nuevo.';
    } catch (e) {
      return 'Error inesperado. Intenta de nuevo.';
    }
  }

  Future<bool> deleteAccount() async {
    isLoading.value = true;
    try {
      await _authService.deleteAccount();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(AppConstants.authTokenKey);
      isAuthenticated.value = false;
      isLoading.value = false;
      return true;
    } catch (e) {
      debugPrint(e.toString());
    }
    isLoading.value = false;
    return false;
  }
}
