import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:fit_tracker_app/features/streak/data/services/streak_service.dart';
import 'package:fit_tracker_app/features/streak/presentation/controllers/streak_controller.dart';
import 'package:fit_tracker_app/features/water/data/services/water_service.dart';
import 'package:fit_tracker_app/features/water/presentation/controllers/water_controller.dart';
import 'package:fit_tracker_app/features/water/presentation/widgets/water_motion.dart';
import 'package:fit_tracker_app/features/water/presentation/widgets/water_section.dart';
import 'package:fit_tracker_app/features/water/presentation/widgets/water_tank.dart';

/// Lleva la cuenta como el servidor. Con [hold], cada respuesta espera a [release].
class _FakeWaterService implements WaterService {
  int saved;
  int goal;
  bool online = true;
  bool hold = false;
  final sent = <String>[];
  final _held = <Completer<void>>[];

  _FakeWaterService({this.saved = 0, this.goal = 8});

  Future<void> release() async {
    _held.removeAt(0).complete();
    await pumpEventQueue();
  }

  Future<Response> _answer(String request, int change) async {
    sent.add(request);
    if (hold) {
      final held = Completer<void>();
      _held.add(held);
      await held.future;
    }
    if (!online) throw DioException(requestOptions: RequestOptions());
    saved += change;
    return Response(requestOptions: RequestOptions(), data: {'glasses': saved, 'goal_glasses': goal});
  }

  @override
  Future<Response> getTodayWater() => _answer('ver', 0);
  @override
  Future<Response> logGlasses(int glasses) => _answer('+$glasses', glasses);
  @override
  Future<Response> removeLastGlass() => _answer('-1', -1);
}

class _FakeStreakService implements StreakService {
  int asked = 0;

  @override
  Future<Response> getStreaks() async {
    asked++;
    return Response(requestOptions: RequestOptions(), statusCode: 503);
  }
}

void main() {
  group('los vasos', () {
    test('se ven al tocar y se guardan de a uno, en orden', () async {
      final service = _FakeWaterService(saved: 3);
      final c = WaterController(service);
      await c.loadTodayWater();
      service
        ..sent.clear()
        ..hold = true;

      final changes = [c.addGlass(), c.addGlass(), c.removeGlass()];
      expect(c.glasses.value, 4);
      await pumpEventQueue();
      expect(service.sent, ['+1']);

      await service.release();
      expect(service.sent, ['+1', '+1']);
      expect(c.glasses.value, 4, reason: 'la respuesta no borra lo que falta guardar');
      await service.release();
      await service.release();
      expect(service.sent, ['+1', '+1', '-1']);
      expect(await Future.wait(changes), everyElement(isTrue));
      expect((c.glasses.value, service.saved), (4, 4));
    });

    test('un vaso agregado mientras carga el día no se pierde', () async {
      final service = _FakeWaterService(saved: 5)..hold = true;
      final c = WaterController(service);
      final loading = c.loadTodayWater();
      final adding = c.addGlass();
      expect(c.glasses.value, 1);
      await pumpEventQueue();
      await service.release();
      expect(c.glasses.value, 6);
      await service.release();
      await Future.wait([loading, adding]);
      expect(c.glasses.value, 6);
    });

    test('sin conexión se descuentan', () async {
      final service = _FakeWaterService(saved: 2);
      final c = WaterController(service);
      await c.loadTodayWater();
      service.online = false;
      final adding = c.addGlass();
      expect(c.glasses.value, 3);
      expect(await adding, isFalse);
      expect(c.glasses.value, 2);
      expect(await c.removeGlass(), isFalse);
      expect(c.glasses.value, 2);
    });

    test('al cumplir la meta se actualiza la racha de agua', () async {
      final streaks = _FakeStreakService();
      Get.put(StreakController(streaks));
      addTearDown(Get.reset);
      final c = WaterController(_FakeWaterService(saved: 6));
      await c.loadTodayWater();
      expect(streaks.asked, 1, reason: 'solo la carga inicial');
      await c.addGlass();
      expect(streaks.asked, 1);
      await Future.wait([c.addGlass(), c.addGlass()]);
      expect((c.glasses.value, streaks.asked), (9, 2));
    });

    test('el mensaje acompaña el avance', () async {
      Future<String> at(int glasses, {int goal = 8}) async {
        final c = WaterController(_FakeWaterService(saved: glasses, goal: goal));
        await c.loadTodayWater();
        return c.statusText;
      }

      expect(await at(0), 'Empieza con un vaso');
      expect(await at(3), '¡Buen comienzo! Te faltan 5 vasos');
      expect(await at(4), '¡Vas muy bien! Te faltan 4 vasos');
      expect(await at(7), '¡Solo te falta un vaso!');
      expect(await at(8), contains('¡Meta cumplida!'));
      expect(await at(10), contains('¡Meta cumplida!'));
      expect(await at(0, goal: 1), 'Empieza con un vaso');
    });

    test('el volumen se escribe en ml o en litros', () {
      expect([0, 750, 1000, 1250, 2500].map(waterVolume).map((v) => v.replaceAll('\u00A0', ' ')),
          ['0 ml', '750 ml', '1 L', '1,25 L', '2,5 L']);
    });
  });

  group('el agua', () {
    double settle(WaterMotion water) {
      while (!water.isCalm) {
        water.advance(water.now + 1 / 60);
        expect(water.now, lessThan(12), reason: 'el agua tiene que calmarse sola');
      }
      return water.level;
    }

    test('sube cuando la gota toca la superficie y se calma en su nivel', () {
      final water = WaterMotion()..pour(0.5);
      water.advance(WaterMotion.fallTime - 0.01);
      expect((water.level, water.swell), (0, 0));
      water
        ..advance(WaterMotion.fallTime)
        ..advance(WaterMotion.fallTime + 0.2);
      expect(water.level, inExclusiveRange(0, 0.5));
      expect(water.swell, greaterThan(0.8));
      expect(settle(water), moreOrLessEquals(0.5, epsilon: 0.01));
    });

    test('con varias gotas seguidas llega al último nivel', () {
      final water = WaterMotion()..pour(0.25);
      water
        ..advance(0.1)
        ..pour(0.375)
        ..advance(0.2)
        ..pour(0.5);
      expect(settle(water), moreOrLessEquals(0.5, epsilon: 0.01));
    });

    test('las olas no dan saltos al agitarla de nuevo', () {
      final water = WaterMotion()
        ..fillTo(0.5)
        ..advance(1);
      const size = Size(300, 124);
      final before = [for (var x = 0.0; x < 300; x += 20) water.surfaceAt(x, size)];
      water.stir(water.swell);
      final after = [for (var x = 0.0; x < 300; x += 20) water.surfaceAt(x, size)];
      for (final (i, y) in before.indexed) {
        expect(after[i], moreOrLessEquals(y, epsilon: 0.001));
      }
    });
  });

  group('la tarjeta', () {
    late _FakeWaterService service;
    tearDown(Get.reset);

    Future<WaterMotion> pump(
      WidgetTester tester, {
      int glasses = 3,
      int goal = 8,
      Size size = const Size(390, 700),
      double scale = 1,
      bool still = false,
    }) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = size;
      addTearDown(tester.view.reset);
      Get.put(WaterController(service = _FakeWaterService(saved: glasses, goal: goal)));
      await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale), disableAnimations: still),
          child: child!,
        ),
        home: Scaffold(
          body: ListView(children: const [WaterSection(), SizedBox(height: 900)]),
        ),
      ));
      await tester.pumpAndSettle();
      return tester.widget<WaterTank>(find.byType(WaterTank)).water;
    }

    testWidgets('al agregar un vaso sube el agua y después queda quieta', (tester) async {
      final water = await pump(tester);
      expect(water.level, moreOrLessEquals(3 / 8, epsilon: 0.01));
      expect(find.bySemanticsLabel('3 de 8 vasos'), findsOneWidget);

      await tester.tap(find.text('Agregar vaso'));
      await tester.pump();
      expect(find.bySemanticsLabel('4 de 8 vasos'), findsOneWidget);
      expect(find.text('¡Vas muy bien! Te faltan 4 vasos'), findsOneWidget);
      expect(water.drops, hasLength(1));

      await tester.pumpAndSettle();
      expect(water.level, moreOrLessEquals(0.5, epsilon: 0.01));
      expect(tester.binding.transientCallbackCount, 0, reason: 'no debe seguir gastando batería');
      expect(service.sent, ['ver', '+1']);
    });

    testWidgets('celebra al cumplir la meta, no al abrir ni después', (tester) async {
      final water = await pump(tester, glasses: 7);
      Future<double?> partyAfterTap() async {
        await tester.tap(find.text('Agregar vaso'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 100));
        final party = water.party;
        await tester.pumpAndSettle();
        return party;
      }

      expect(water.party, isNull);
      expect(await partyAfterTap(), isNotNull);
      expect(water.party, isNull);
      expect(await partyAfterTap(), isNull);
      expect(find.bySemanticsLabel('9 de 8 vasos'), findsOneWidget);
    });

    testWidgets('si no se guarda, baja el agua y lo dice', (tester) async {
      final water = await pump(tester);
      service.online = false;
      await tester.tap(find.text('Agregar vaso'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.textContaining('No se pudo guardar'), findsOneWidget);
      expect(find.bySemanticsLabel('3 de 8 vasos'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(water.level, moreOrLessEquals(3 / 8, epsilon: 0.01));
    });

    testWidgets('quitar un vaso, y sin vasos no se puede', (tester) async {
      await pump(tester, glasses: 1);
      await tester.tap(find.byIcon(Icons.remove_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Empieza con un vaso'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.remove_rounded));
      await tester.pumpAndSettle();
      expect(service.sent, ['ver', '-1']);
    });

    testWidgets('se mece al desplazar la pantalla', (tester) async {
      final water = await pump(tester);
      expect(water.swell, lessThan(0.01));
      await tester.drag(find.byType(ListView), const Offset(0, -60));
      await tester.pump();
      expect(water.swell, greaterThan(0.1));
      await tester.pumpAndSettle();
    });

    testWidgets('con menos movimiento cambia de una vez', (tester) async {
      final water = await pump(tester, still: true);
      await tester.tap(find.text('Agregar vaso'));
      await tester.pump();
      expect(water.level, moreOrLessEquals(0.5, epsilon: 0.01));
      expect(water.drops, isEmpty);
      expect(water.swell, 0);
      await tester.pumpAndSettle();
    });

    testWidgets('cabe en un teléfono pequeño con letra grande', (tester) async {
      await pump(tester, glasses: 12, goal: 20, size: const Size(320, 640), scale: 2);
      expect(tester.takeException(), isNull);
      expect(find.text('¡Vas muy bien! Te faltan 8 vasos'), findsOneWidget);
    });
  });
}
