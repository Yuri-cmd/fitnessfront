import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fit_tracker_app/core/network/dio_client.dart';
import 'package:fit_tracker_app/core/utils/proper_name.dart';
import 'package:fit_tracker_app/features/auth/data/services/auth_service.dart';
import 'package:fit_tracker_app/features/auth/presentation/controllers/auth_controller.dart';

/// El back responde el nombre tal como se escribió al registrarse.
class _FakeAuthService extends AuthService {
  _FakeAuthService() : super(DioClient());

  Response get _session => Response(
        requestOptions: RequestOptions(),
        statusCode: 200,
        data: {'token': 'abc', 'name': 'yuri marroquín'},
      );

  @override
  Future<Response> login(String email, String password) async => _session;

  @override
  Future<Response> register(Map<String, dynamic> data) async => _session;
}

void main() {
  test('cada palabra del nombre empieza con mayúscula', () {
    const names = {
      'yuri': 'Yuri',
      'ana maría pérez': 'Ana María Pérez',
      'YURI MARROQUÍN': 'Yuri Marroquín',
      'ángel núñez': 'Ángel Núñez',
      'ana-lucía': 'Ana-Lucía',
      'Ronald McDonald': 'Ronald McDonald',
      '  luis  ': 'Luis',
      '': '',
    };
    for (final MapEntry(key: typed, value: shown) in names.entries) {
      expect(properName(typed), shown, reason: '«$typed»');
    }
  });

  group('la app muestra el nombre con mayúsculas', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    Future<AuthController> open(Map<String, Object> stored) async {
      SharedPreferences.setMockInitialValues(stored);
      final auth = AuthController(_FakeAuthService());
      await auth.checkAuth();
      return auth;
    }

    tearDown(Get.reset);

    test('al abrirla con la sesión que ya tenía', () async {
      final auth = await open({'auth_token': 'abc', 'user_name': 'yuri marroquín'});
      expect(auth.userName.value, 'Yuri Marroquín');
    });

    test('al iniciar sesión', () async {
      final auth = await open({});
      await auth.login('yuri@example.com', 'secreta');
      expect(auth.userName.value, 'Yuri Marroquín');
    });

    test('al registrarse', () async {
      final auth = await open({});
      await auth.register('yuri marroquín', 'yuri@example.com', 'secreta');
      expect(auth.userName.value, 'Yuri Marroquín');
    });
  });
}
