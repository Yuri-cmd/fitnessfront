import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fit_tracker_app/core/network/dio_client.dart';
import 'package:fit_tracker_app/core/theme/app_theme.dart';
import 'package:fit_tracker_app/features/auth/data/services/auth_service.dart';
import 'package:fit_tracker_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:fit_tracker_app/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:fit_tracker_app/features/auth/presentation/screens/login_screen.dart';
import 'package:fit_tracker_app/features/auth/presentation/screens/privacy_screen.dart';
import 'package:fit_tracker_app/features/auth/presentation/screens/support_screen.dart';
import 'package:fit_tracker_app/features/home/presentation/widgets/account_dialogs.dart';

import '../helpers/legible_texts.dart';

const _email = 'ana@example.com';

class _FakeAuthService extends AuthService {
  _FakeAuthService() : super(DioClient());

  /// Lo que responde el servidor; null = todo bien.
  DioException? error;
  final codesSentTo = <String>[];
  final resets = <Map<String, String>>[];

  Response _ok(Object data) =>
      Response(requestOptions: RequestOptions(), statusCode: 200, data: data);

  @override
  Future<Response> sendPasswordCode(String email) async {
    codesSentTo.add(email);
    if (error != null) throw error!;
    return _ok({'message': 'Si hay una cuenta con ese correo, te enviamos un código.'});
  }

  @override
  Future<Response> resetPassword({
    required String email,
    required String code,
    required String password,
  }) async {
    resets.add({'email': email, 'code': code, 'password': password});
    if (error != null) throw error!;
    return _ok({'token': 'sesion-nueva', 'name': 'ana torres'});
  }
}

DioException _fails([int? status, Object? body]) => DioException(
      requestOptions: RequestOptions(),
      response: status == null
          ? null
          : Response(requestOptions: RequestOptions(), statusCode: status, data: body),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _FakeAuthService server;
  late AuthController auth;

  setUp(() async {
    // Un teléfono sin Face ID ni huella.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/local_auth'), (_) async => false);
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
        appName: 'Power Stack', packageName: '', version: '9.8.7', buildNumber: '1', buildSignature: '');
    server = _FakeAuthService();
    auth = AuthController(server);
    Get.put<AuthController>(auth);
    await auth.checkAuth();
  });
  tearDown(Get.reset);

  Future<void> open(WidgetTester tester, Widget screen, {bool dark = false}) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(Obx(() => GetMaterialApp(
          theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
          home: auth.isAuthenticated.value ? const Scaffold(body: Text('Inicio')) : screen,
        )));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.byWidgetPredicate(
      (w) => w is TextField && (w.decoration?.hintText ?? '') == label);
  final email = field('ejemplo@correo.com');
  final code = field('000000');
  final password = field('Mínimo 8 caracteres');

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  testWidgets('del correo al código y, con la contraseña nueva, a Inicio', (tester) async {
    await open(tester, const LoginScreen());
    await tester.enterText(email, ' $_email ');
    await tap(tester, '¿Olvidaste tu contraseña?');

    // Ya viene escrito lo que puso al intentar entrar.
    await tap(tester, 'Enviar código');
    expect(server.codesSentTo, [_email]);
    expect(find.text('Revisa tu correo'), findsOneWidget);
    expect(find.textContaining(_email, findRichText: true), findsWidgets);

    // Un código pegado con espacios vale, y al completarlo pasa a la contraseña.
    await tester.enterText(code, '123 456');
    await tester.pump();
    expect(tester.widget<TextField>(password).focusNode!.hasFocus, isTrue);
    await tester.enterText(password, 'nueva12345');
    await tap(tester, 'Guardar y entrar');

    expect(server.resets, [
      {'email': _email, 'code': '123456', 'password': 'nueva12345'}
    ]);
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Listo, tu nueva contraseña quedó guardada.'), findsOneWidget);
    expect(auth.userName.value, 'Ana Torres');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth_token'), 'sesion-nueva');
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('un correo mal escrito no se envía, y los espacios sobrantes no molestan', (tester) async {
    await open(tester, const ForgotPasswordScreen(email: 'ana@'));
    await tap(tester, 'Enviar código');
    expect(find.text('Escribe un correo válido'), findsOneWidget);
    expect(server.codesSentTo, isEmpty);

    // El teclado del teléfono suele dejar un espacio al completar el correo.
    await tester.enterText(email, '$_email ');
    await tap(tester, 'Enviar código');
    expect(server.codesSentTo, [_email]);
  });

  testWidgets('un código o una contraseña cortos no se envían', (tester) async {
    await open(tester, const ResetPasswordScreen(email: _email));
    await tester.enterText(code, '123');
    await tester.enterText(password, 'corta12');
    await tap(tester, 'Guardar y entrar');
    expect(find.text('Escribe los 6 dígitos del código'), findsOneWidget);
    expect(find.text('Usa al menos 8 caracteres'), findsOneWidget);
    expect(server.resets, isEmpty);
  });

  testWidgets('si el código no sirve lo dice y deja corregirlo', (tester) async {
    await open(tester, const ResetPasswordScreen(email: _email));
    await tester.enterText(code, '111111');
    await tester.enterText(password, 'nueva12345');
    server.error = _fails(422, {
      'message': 'El código no es correcto o ya venció.',
      'errors': {'code': ['El código no es correcto o ya venció.']},
    });
    await tap(tester, 'Guardar y entrar');
    expect(find.text('El código no es correcto o ya venció.'), findsOneWidget);
    expect(find.text('Inicio'), findsNothing);
    expect(auth.isLoading.value, isFalse);

    server.error = null;
    await tester.enterText(code, '222222');
    await tap(tester, 'Guardar y entrar');
    expect(server.resets.last, {'email': _email, 'code': '222222', 'password': 'nueva12345'});
    expect(find.text('Inicio'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('si no se pudo enviar el código explica por qué y no avanza', (tester) async {
    await open(tester, const ForgotPasswordScreen(email: _email));
    const noMail = 'Ahora no podemos enviar correos. Escríbenos a contacto@mdcm-solutions.com y te ayudamos.';
    const offline = 'No pudimos conectar. Revisa tu internet e intenta de nuevo.';
    for (final (error, message) in [
      (_fails(503, {'message': noMail}), noMail),
      (_fails(429, {'message': 'Ya te enviamos varios códigos.'}), 'Ya te enviamos varios códigos.'),
      (_fails(), offline),
      (_fails(500, {'message': 'Server Error'}), offline),
      (_fails(503, '<html>'), offline),
    ]) {
      server.error = error;
      await tap(tester, 'Enviar código');
      expect(find.text(message), findsOneWidget);
      expect(find.text('Revisa tu correo'), findsNothing);
    }
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('se puede pedir otro código después de esperar', (tester) async {
    await open(tester, const ResetPasswordScreen(email: _email, resendAfter: Duration(milliseconds: 300)));
    expect(find.text('Pedir otro código en 0:01'), findsOneWidget);
    await tap(tester, 'Pedir otro código en 0:01');
    expect(server.codesSentTo, isEmpty);

    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 350)));
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(code, '111111');
    await tap(tester, 'Pedir otro código');
    expect(server.codesSentTo, [_email]);
    expect(find.text('Te enviamos otro código. El anterior ya no sirve.'), findsOneWidget);
    expect(find.text('111111'), findsNothing);
    expect(find.text('Pedir otro código en 0:01'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('la espera para pedir otro código es de un minuto', (tester) async {
    await open(tester, const ResetPasswordScreen(email: _email));
    expect(find.textContaining(RegExp(r'^Pedir otro código en (1:00|0:5\d)$')), findsOneWidget);
  });

  testWidgets('para eliminar la cuenta vale la palabra con o sin mayúsculas', (tester) async {
    await open(tester, Builder(builder: (context) {
      return Scaffold(
        body: TextButton(onPressed: () => showDeleteAccountDialog(context), child: const Text('abrir')),
      );
    }));
    await tap(tester, 'abrir');
    ElevatedButton confirm() => tester.widget(find.byType(ElevatedButton));
    for (final (typed, enabled) in [('borrar', false), ('ELIMINAR', true), ('', false), ('Eliminar ', true), ('eliminar', true)]) {
      await tester.enterText(find.byType(TextField), typed);
      await tester.pump();
      expect(confirm().onPressed != null, enabled, reason: '«$typed»');
    }
  });

  group('los textos se leen en los dos temas:', () {
    setUpAll(loadAppFont);

    final screens = <String, Widget Function()>{
      'recuperar': () => const ForgotPasswordScreen(),
      'código': () => const ResetPasswordScreen(email: _email),
      'soporte': () => const SupportScreen(),
      'privacidad': () => const PrivacyScreen(),
    };
    for (final MapEntry(key: name, value: screen) in screens.entries) {
      for (final dark in [false, true]) {
        testWidgets('$name ${dark ? 'oscuro' : 'claro'}', (tester) async {
          await open(tester, screen(), dark: dark);
          // De arriba abajo, por tramos.
          final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
          while (true) {
            expect(await illegibleTexts(tester), isEmpty);
            if (scroll.pixels >= scroll.maxScrollExtent) break;
            scroll.jumpTo((scroll.pixels + 500).clamp(0, scroll.maxScrollExtent));
            await tester.pumpAndSettle();
          }
          if (name == 'soporte') expect(find.text('Power Stack 9.8.7'), findsOneWidget);
        });
      }
    }
  });
}
