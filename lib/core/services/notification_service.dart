import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fit_tracker_app/core/network/dio_client.dart';

enum PushTestResult { sent, denied, failed }

/// Avisos push de este teléfono: permiso, registro en el servidor y prueba.
/// Solo iOS: la versión de Android no tiene Firebase configurado.
class NotificationService {
  NotificationService(DioClient client) : _dio = client.dio;

  final Dio _dio;
  StreamSubscription<String>? _refreshSub;

  static const _renewedKey = 'push_token_renewed';

  /// Falso solo si la persona rechazó los avisos en iOS. No pregunta nada.
  Future<bool> isAllowed() async {
    if (!Platform.isIOS) return true;
    final settings = await FirebaseMessaging.instance.getNotificationSettings();
    return settings.authorizationStatus != AuthorizationStatus.denied;
  }

  /// Pide el permiso; iOS solo muestra la pregunta la primera vez.
  Future<bool> requestPermission() async {
    if (!Platform.isIOS) return false;
    try {
      final settings = await FirebaseMessaging.instance.requestPermission();
      return settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
    } catch (e) {
      debugPrint('Push permission failed: $e');
      return false;
    }
  }

  /// Registra este teléfono en el servidor para la cuenta en uso.
  Future<bool> register() async {
    if (!Platform.isIOS) return false;
    try {
      final messaging = FirebaseMessaging.instance;
      if (!await _waitForApns(messaging)) return false;

      // Una sola vez se cambia el token: el anterior lo conoce el servidor viejo,
      // que seguiría avisando a este teléfono y los avisos llegarían repetidos.
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_renewedKey) != true) {
        await messaging.deleteToken();
        await prefs.setBool(_renewedKey, true);
      }

      final token = await messaging.getToken();
      if (token == null) return false;
      _refreshSub ??= messaging.onTokenRefresh.listen(_saveToken);
      return await _saveToken(token);
    } catch (e) {
      debugPrint('Push registration failed: $e');
      return false;
    }
  }

  /// Al cerrar sesión, este teléfono deja de recibir los avisos de la cuenta.
  Future<void> unregister() async {
    if (!Platform.isIOS) return;
    await _refreshSub?.cancel();
    _refreshSub = null;
    try {
      // Sin conexión no debe impedir salir de la cuenta.
      await _forgetToken().timeout(const Duration(seconds: 8));
    } catch (e) {
      debugPrint('Push unregister failed: $e');
    }
  }

  /// Envía un aviso real a este teléfono para comprobar que llegan.
  Future<PushTestResult> sendTest() async {
    if (!await requestPermission()) return PushTestResult.denied;
    if (!await register()) return PushTestResult.failed;
    try {
      await _dio.post('/notifications/test', data: {
        'title': 'Tus avisos funcionan ✅',
        'body': 'Así te llegarán los recordatorios de Power Stack.',
      });
      return PushTestResult.sent;
    } catch (e) {
      debugPrint('Push test failed: $e');
      return PushTestResult.failed;
    }
  }

  /// Apple entrega su token instantes después de abrir la app; sin él, Firebase no da el suyo.
  Future<bool> _waitForApns(FirebaseMessaging messaging) async {
    for (var i = 0; i < 20; i++) {
      if (await messaging.getAPNSToken() != null) return true;
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    return false;
  }

  Future<bool> _saveToken(String token) async {
    try {
      await _dio.post('/fcm-token', data: {'token': token, 'platform': 'ios'});
      return true;
    } catch (e) {
      debugPrint('Push token not saved: $e');
      return false;
    }
  }

  Future<void> _forgetToken() async {
    final messaging = FirebaseMessaging.instance;
    final token = await messaging.getToken();
    if (token != null) await _dio.delete('/fcm-token', data: {'token': token});
    await messaging.deleteToken();
  }
}
