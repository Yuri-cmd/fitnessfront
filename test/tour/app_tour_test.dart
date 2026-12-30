import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fit_tracker_app/core/bindings/core_binding.dart';
import 'package:fit_tracker_app/core/network/dio_client.dart';
import 'package:fit_tracker_app/core/theme/app_theme.dart';
import 'package:fit_tracker_app/core/theme/theme_controller.dart';
import 'package:fit_tracker_app/features/auth/data/services/auth_service.dart';
import 'package:fit_tracker_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:fit_tracker_app/features/checkin/bindings/checkin_binding.dart';
import 'package:fit_tracker_app/features/home/presentation/screens/main_screen.dart';
import 'package:fit_tracker_app/features/metrics/bindings/metrics_binding.dart';
import 'package:fit_tracker_app/features/nutrition/bindings/nutrition_binding.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/controllers/nutrition_controller.dart';
import 'package:fit_tracker_app/features/report/report_controller.dart';
import 'package:fit_tracker_app/features/stats/bindings/stats_binding.dart';
import 'package:fit_tracker_app/features/streak/bindings/streak_binding.dart';
import 'package:fit_tracker_app/features/tour/app_tour.dart';
import 'package:fit_tracker_app/features/water/bindings/water_binding.dart';
import 'package:fit_tracker_app/features/workout/bindings/workout_binding.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es_ES', null);
    // Con la tipografía real, para que los tamaños sean los del teléfono.
    final inter = File('assets/fonts/Inter-Variable.ttf').readAsBytes();
    await (FontLoader('Inter')..addFont(inter.then((b) => ByteData.sublistView(b)))).load();
  });

  tearDown(Get.reset);

  /// Abre la app con la sesión iniciada, con las pantallas reales y sin red.
  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double textScale = 1,
    bool seen = false,
  }) async {
    SharedPreferences.setMockInitialValues({if (seen) 'app_tour_seen': true});
    final dio = DioClient();
    CoreBinding.init(ThemeController(), dio);
    final auth = AuthService(dio);
    Get.put<AuthService>(auth);
    Get.put<AuthController>(AuthController(auth)).userName.value = 'Ana Torres';
    MetricsBinding.init();
    WorkoutBinding.init();
    StatsBinding.init();
    WaterBinding.init();
    StreakBinding.init();
    NutritionBinding.init();
    CheckinBinding.init();
    ReportController.init();

    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(GetMaterialApp(
      theme: AppTheme.lightTheme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const MainScreen(),
    ));
    await _settle(tester);
  }

  Future<bool> seen() async =>
      (await SharedPreferences.getInstance()).getBool('app_tour_seen') ?? false;

  testWidgets('la primera vez recorre las cinco secciones y vuelve a Inicio', (tester) async {
    await open(tester);
    final nav = Get.find<MainNavController>();
    expect(find.text('Te damos la bienvenida, Ana'), findsOneWidget);

    await tester.tap(find.text('Ver recorrido'));
    await _settle(tester);
    for (final (title, tab, target) in [
      ('Todo en cinco secciones', MainNavController.home, TourTargets.navBar),
      ('Arma tu rutina', MainNavController.train, TourTargets.newRoutine),
      ('Registra tu comida con una foto', MainNavController.nutrition, TourTargets.addMeal),
      ('Mira cuánto avanzas', MainNavController.progress, TourTargets.photosTab),
      ('Completa tus datos', MainNavController.profile, TourTargets.profile),
    ]) {
      expect(find.text(title), findsOneWidget);
      expect(nav.currentIndex.value, tab, reason: title);
      // La tarjeta explica lo señalado sin taparlo.
      final target_ = tester.getRect(find.byKey(target));
      final card = tester.getRect(find.ancestor(of: find.text(title), matching: find.byType(SingleChildScrollView)).first);
      expect(card.overlaps(target_), isFalse, reason: title);
      await tester.tap(find.text(title == 'Completa tus datos' ? 'Listo' : 'Siguiente'));
      await _settle(tester);
    }

    expect(find.text('Completa tus datos'), findsNothing);
    expect(nav.currentIndex.value, MainNavController.home);
    expect(await seen(), isTrue);
    await _close(tester);
  });

  testWidgets('se puede saltar y no vuelve a aparecer', (tester) async {
    await open(tester);
    await tester.tap(find.text('Ahora no'));
    await _settle(tester);
    expect(find.text('Te damos la bienvenida, Ana'), findsNothing);
    expect(await seen(), isTrue);
    await _close(tester);
  });

  testWidgets('quien ya lo vio entra directo', (tester) async {
    await open(tester, seen: true);
    expect(find.text('Ver recorrido'), findsNothing);
    await _close(tester);
  });

  testWidgets('sin perfil termina ofreciendo completar los datos', (tester) async {
    await open(tester);
    await tester.tap(find.text('Ver recorrido'));
    await _settle(tester);
    Get.find<NutritionController>().missingProfile.assignAll(['height']);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('Siguiente'));
      await _settle(tester);
    }
    await tester.tap(find.text('Completar ahora'));
    await _settle(tester);
    expect(find.byType(BottomSheet), findsOneWidget);
    await _close(tester);
  });

  testWidgets('cabe en un iPhone pequeño con letra grande', (tester) async {
    await open(tester, size: const Size(320, 568), textScale: 1.6);
    for (final button in ['Ver recorrido', for (var i = 0; i < 4; i++) 'Siguiente']) {
      await tester.ensureVisible(find.text(button));
      await tester.pump();
      await tester.tap(find.text(button));
      await _settle(tester);
    }
    expect(find.text('Completa tus datos'), findsOneWidget);
    await _close(tester);
  });
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

/// Desmonta la app y deja vencer los temporizadores de red pendientes.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 30));
}
