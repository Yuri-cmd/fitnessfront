import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:fit_tracker_app/features/stats/data/models/stats_models.dart';
import 'package:fit_tracker_app/features/stats/data/services/stats_service.dart';
import 'package:fit_tracker_app/features/stats/presentation/controllers/stats_controller.dart';
import 'package:fit_tracker_app/features/stats/presentation/screens/achievements_screen.dart';

class _FakeStatsService implements StatsService {
  bool online = true;

  @override
  Future<Response> getAchievements() async {
    if (!online) throw DioException(requestOptions: RequestOptions());
    return Response(requestOptions: RequestOptions(), statusCode: 200, data: [
      {
        'id': 1, 'name': 'Principiante de Hierro', 'description': 'Completa tu primera rutina.',
        'icon': 'fa-solid fa-medal', 'type': 'routine_count', 'threshold': 1,
        'progress': null, 'earned_at': '2027-01-15T03:00:00Z',
      },
      {
        'id': 4, 'name': 'Maestro del Volumen',
        'description': 'Levanta 10 000 kg en un entrenamiento, sumando peso × reps de cada serie.',
        'icon': 'fa-solid fa-dumbbell', 'type': 'session_volume', 'threshold': 10000,
        'progress': 7200, 'earned_at': null,
      },
      {
        'id': 9, 'name': 'De una versión más nueva', 'description': null, 'icon': null,
        'type': 'otro', 'threshold': 5, 'progress': 1.5, 'earned_at': null,
      },
    ]);
  }

  // Lo demás de Estadísticas no se usa aquí.
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<Response>.error('sin red');
}

void main() {
  setUpAll(() async {
    // Con la tipografía real, para que los tamaños sean los del teléfono.
    final inter = File('assets/fonts/Inter-Variable.ttf').readAsBytes();
    await (FontLoader('Inter')..addFont(inter.then((b) => ByteData.sublistView(b)))).load();
  });

  test('el avance se dice en las unidades de cada logro', () {
    String? label(String type, num progress, num threshold) =>
        Achievement(name: '', type: type, progress: progress, threshold: threshold)
            .progressLabel
            ?.replaceAll('\u00A0', ' ');
    expect(label('session_volume', 7200, 10000), 'Tu récord: 7 200 de 10 000 kg');
    expect(label('session_volume', 9999.9, 10000), 'Tu récord: 9 999 de 10 000 kg');
    expect(label('streak', 2, 7), 'Racha actual: 2 de 7 días');
    expect(label('water_daily', 1250, 2000), 'Hoy: 1 250 de 2 000 ml');
    expect(label('routine_count', 6, 10), '6 de 10 entrenamientos');
    expect(label('routine_count', 0, 1), '0 de 1 entrenamiento');
    expect(label('otro', 1, 5), isNull);
  });

  test('cada tipo de logro tiene su ícono', () {
    final icons = ['fa-medal', 'fa-fire', 'fa-droplet', 'fa-dumbbell', 'fa-shield-halved']
        .map((icon) => StatsController.resolveIcon('fa-solid $icon'));
    expect(icons.toSet(), hasLength(5));
    expect(icons, isNot(contains('🏆')));
  });

  group('la pantalla', () {
    late _FakeStatsService service;
    setUp(() => Get.put(StatsController(service = _FakeStatsService())));
    tearDown(Get.reset);

    Future<void> pump(WidgetTester tester, {Size size = const Size(390, 844), double scale = 1}) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = size;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(fontFamily: 'Inter'),
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
          child: const AchievementsScreen(),
        ),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('separa los conseguidos de los que faltan', (tester) async {
      await pump(tester);
      expect(find.text('1 de 3'), findsOneWidget);
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      final order = ['Conseguidos', 'Principiante de Hierro', 'Por conseguir', 'Maestro del Volumen'];
      expect(order.map(top).toList(), order.map(top).toList()..sort());

      // El conseguido lleva su fecha en la hora del teléfono; el que falta, su barra.
      expect(find.text('${DateTime.utc(2027, 1, 15, 3).toLocal().day} ene 2027'), findsOneWidget);
      final bar = tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
      expect(bar.value, closeTo(0.72, 0.001));
    });

    testWidgets('cabe en un teléfono pequeño con letra grande', (tester) async {
      await pump(tester, size: const Size(320, 568), scale: 2);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.text('De una versión más nueva'), 200);
      expect(tester.takeException(), isNull);
    });

    testWidgets('si no hay conexión se puede reintentar', (tester) async {
      service.online = false;
      await pump(tester);
      expect(find.text('No pudimos cargar tus logros'), findsOneWidget);
      expect(find.text('1 de 3'), findsNothing);

      service.online = true;
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();
      expect(find.text('Maestro del Volumen'), findsOneWidget);
    });
  });
}
