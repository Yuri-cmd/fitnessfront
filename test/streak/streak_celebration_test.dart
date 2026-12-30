import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fit_tracker_app/core/bindings/core_binding.dart';
import 'package:fit_tracker_app/core/network/dio_client.dart';
import 'package:fit_tracker_app/core/theme/theme_controller.dart';
import 'package:fit_tracker_app/features/auth/data/services/auth_service.dart';
import 'package:fit_tracker_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:fit_tracker_app/features/streak/data/services/streak_service.dart';
import 'package:fit_tracker_app/features/streak/presentation/controllers/streak_controller.dart';
import 'package:fit_tracker_app/features/workout/bindings/workout_binding.dart';
import 'package:fit_tracker_app/features/workout/domain/lifted_weight.dart';
import 'package:fit_tracker_app/features/workout/domain/streak_milestones.dart';
import 'package:fit_tracker_app/features/workout/presentation/screens/streak_celebration_screen.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/fire_motion.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/fire_painter.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/lifted_card.dart';

class _FakeStreakService extends StreakService {
  _FakeStreakService() : super(DioClient());

  @override
  Future<Response> getStreaks() async {
    final now = DateTime.now();
    return Response(
      requestOptions: RequestOptions(),
      statusCode: 200,
      data: {
        'workout_streak': 6,
        'water_streak': 0,
        'best_workout_streak': 9,
        'best_water_streak': 0,
        'last_workout_date':
            DateFormat('yyyy-MM-dd').format(DateTime(now.year, now.month, now.day - 2)),
        'training_days': [1, 3, 5],
        'recover_until': null,
      },
    );
  }
}

/// Lunes, y hoy miércoles.
const _week = [true, false, true, false, false, false, false];

StreakCelebrationScreen _screen({
  Key? key,
  int from = 10,
  int streak = 11,
  int? goal = 4,
  double lifted = 7240,
  String userName = 'Ana Torres',
}) =>
    StreakCelebrationScreen(
      key: key,
      from: from,
      streak: streak,
      best: 12,
      trainedDaysThisWeek: _week,
      weeklyGoal: goal,
      today: 3,
      lifted: lifted,
      userName: userName,
    );

void main() {
  setUpAll(() async {
    // Con la tipografía real, para que los tamaños sean los del teléfono.
    final inter = File('assets/fonts/Inter-Variable.ttf').readAsBytes();
    await (FontLoader('Inter')..addFont(inter.then((b) => ByteData.sublistView(b)))).load();
  });

  Future<void> open(
    WidgetTester tester,
    StreakCelebrationScreen screen, {
    Size size = const Size(390, 844),
    FakeViewPadding padding = const FakeViewPadding(top: 47, bottom: 34),
    double textScale = 1,
    bool still = false,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size
      ..padding = padding;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(fontFamily: 'Inter'),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale), disableAnimations: still),
        child: child!,
      ),
      home: screen,
    ));
    await tester.pump();
  }

  /// Avanza cuadro a cuadro, como en el teléfono.
  Future<void> play(WidgetTester tester, double seconds) async {
    for (var i = 0; i < seconds * 60; i++) {
      await tester.pump(const Duration(microseconds: 16667));
    }
  }

  group('las metas de racha', () {
    test('van creciendo y después del año se repiten cada año', () {
      final reached = [for (var day = 0; day <= 1100; day++) if (isMilestone(day)) day];
      expect(reached, [3, 7, 14, 21, 30, 60, 100, 180, 365, 730, 1095]);
      expect(nextMilestone(0), 3);
      expect(nextMilestone(7), 14);
      expect(nextMilestone(365), 730);
    });

    test('dicen cuánto falta y qué se gana', () {
      expect(milestoneText(10), 'Te faltan 4 días para tu meta de 14');
      expect(milestoneText(29), 'Te falta 1 día para encender la llama azul');
      expect(milestoneText(98), 'Te faltan 2 días para encender la llama violeta');
    });

    test('la llama cambia de color el mismo día que lo anuncia', () {
      String phrase(int streak) => streakPhrase(streak, counted: true, best: false);
      expect(FlameColors.forStreak(29), FlameColors.orange);
      expect(FlameColors.forStreak(30), FlameColors.blue);
      expect(phrase(30), '¡Encendiste la llama azul!');
      expect(FlameColors.forStreak(99), FlameColors.blue);
      expect(FlameColors.forStreak(100), FlameColors.violet);
      expect(phrase(100), '¡Encendiste la llama violeta!');
    });

    test('la frase solo presume lo que es cierto', () {
      expect(streakPhrase(1, counted: true, best: false), '¡Encendiste tu racha!');
      expect(streakPhrase(14, counted: true, best: true), '¡Meta de 14 días cumplida!');
      expect(streakPhrase(14, counted: false, best: true), '¡Doble entrenamiento hoy!');
      final others = [for (var s = 1; s < 200; s++) streakPhrase(s, counted: true, best: false)];
      expect(others, isNot(contains('¡Es tu mejor racha!')));
      expect(streakPhrase(12, counted: true, best: true), '¡Es tu mejor racha!');
    });
  });

  group('los kilos movidos', () {
    test('suman peso por repeticiones de cada serie', () {
      expect(
          liftedKg([
            {'weight_kg': 60.0, 'reps_done': 10},
            {'weight_kg': 62.5, 'reps_done': 8},
            {'weight_kg': 0.0, 'reps_done': 15},
          ]),
          1100);
      expect(liftedKg([]), 0);
      expect(kilos(7240.4), '7\u00A0240\u00A0kg');
      expect(kilos(640), '640\u00A0kg');
    });

    test('se comparan con algo que de verdad pesa menos', () {
      expect(lighterThan(99), isNull);
      expect(lighterThan(100)!.name, 'un panda');
      expect(lighterThan(5999)!.name, 'un rinoceronte');
      expect(lighterThan(6000)!.name, 'un elefante');
      expect(lighterThan(500000)!.name, 'una ballena jorobada');
    });
  });

  group('el fuego', () {
    test('arde bajo hasta el golpe, se aviva y vuelve a su sitio', () {
      final fire = FireMotion(embers: 0.4);
      fire.advance(0.9);
      expect(fire.power, closeTo(0.4, 0.01));
      fire
        ..advance(FireMotion.impact)
        ..blow()
        ..advance(FireMotion.impact + 0.25);
      expect(fire.power, greaterThan(1.2));
      fire.advance(FireMotion.impact + 5);
      expect(fire.power, closeTo(1, 0.001));
      expect(fire.blows, isEmpty);
    });

    test('sin racha previa empieza apagado, y no crece sin fin al tocarlo', () {
      expect((FireMotion(embers: 0)..advance(0.9)).power, 0);
      final fire = FireMotion(embers: 0.4)..advance(3);
      for (var i = 0; i < 50; i++) {
        fire.blow();
      }
      fire.advance(3.2);
      expect(fire.power, lessThan(2));
    });
  });

  group('la pantalla', () {
    testWidgets('muestra la racha anterior, y sobre ella cae la nueva', (tester) async {
      await open(tester, _screen());
      await play(tester, 0.6);
      expect(find.text('10'), findsOneWidget);
      expect(tester.widget<Opacity>(find.ancestor(
          of: find.text('11'), matching: find.byType(Opacity)).first).opacity, 0);

      await play(tester, 6);
      expect(find.text('10'), findsNothing);
      expect(find.text('11'), findsOneWidget);
      expect(find.text('días de racha'), findsOneWidget);
      expect(find.text('Te faltan 3 días para tu meta de 14'), findsOneWidget);
      expect(find.text('2 / 4 días esta semana'), findsOneWidget);
      expect(find.text(kilos(7240)), findsOneWidget);
      expect(find.text('Hoy moviste más que un elefante'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('entra completa en un iPhone normal', (tester) async {
      for (final size in const [Size(390, 844), Size(402, 874), Size(440, 956)]) {
        await open(tester, _screen(key: ValueKey(size)), size: size, still: true);
        final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
        expect(scroll.position.maxScrollExtent, 0, reason: '$size');
      }
    });

    testWidgets('en teléfonos pequeños o con letra grande se desplaza, con los botones a la vista',
        (tester) async {
      for (final (size, scale) in const [
        (Size(320, 568), 1.0),
        (Size(320, 568), 1.5),
        (Size(375, 667), 1.5),
        (Size(390, 844), 2.0),
      ]) {
        await open(
          tester,
          _screen(
              key: ValueKey((size, scale)),
              from: 119,
              streak: 120,
              lifted: 128400,
              userName: 'Maximiliano Torres'),
          size: size,
          textScale: scale,
          still: true,
        );
        expect(tester.takeException(), isNull, reason: '$size x$scale');
        await tester.ensureVisible(find.text('Hoy moviste más que una ballena jorobada'));
        final button = tester.getRect(find.byType(ElevatedButton));
        expect(button.bottom, lessThan(size.height));
        // El nombre largo entra en una sola línea dentro del botón.
        final label = tester.getRect(find.text('¡Vamos, Maximiliano!'));
        expect(label.width, lessThanOrEqualTo(button.width), reason: '$size x$scale');
        expect(label.height, lessThanOrEqualTo(24 * scale), reason: '$size x$scale');
      }
    });

    testWidgets('con «Reducir movimiento» aparece terminada y quieta', (tester) async {
      await open(tester, _screen(), still: true);
      await tester.pump();
      expect(find.text('10'), findsNothing);
      expect(find.text(kilos(7240)), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('vibra con el golpe, con el día de hoy, con los kilos y al tocar el fuego',
        (tester) async {
      final felt = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform,
          (call) async {
        if (call.method == 'HapticFeedback.vibrate') felt.add('${call.arguments}'.split('.').last);
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));

      await open(tester, _screen());
      await play(tester, 0.9);
      await tester.tap(find.text('11'));
      expect(felt, isEmpty, reason: 'antes del golpe no hay fuego que avivar');
      await play(tester, 0.2);
      expect(felt, ['heavyImpact']);
      await play(tester, 5);
      expect(felt, ['heavyImpact', 'mediumImpact', 'lightImpact']);

      final fire = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((paint) => paint.painter)
          .whereType<FirePainter>()
          .single
          .fire;
      expect(fire.power, closeTo(1, 0.01));
      await tester.tap(find.text('11'));
      await play(tester, 0.2);
      expect(felt, hasLength(4));
      expect(fire.power, greaterThan(1.2));
    });

    testWidgets('suelta confeti solo si cumple una meta', (tester) async {
      final confetti = paints
        ..something((method, args) => method == #drawRRect && (args.first as RRect).width == 8);
      Future<void> check(StreakCelebrationScreen screen, Matcher matcher, String reason) async {
        await tester.pumpWidget(const SizedBox());
        await open(tester, screen);
        await play(tester, 3);
        expect(find.byType(StreakCelebrationScreen), matcher, reason: reason);
      }

      await check(_screen(), isNot(confetti), 'un día como cualquiera');
      await check(_screen(goal: 2), confetti as Matcher, 'completa la semana');
      await check(_screen(from: 13, streak: 14), confetti as Matcher, 'llega a una meta');
      await check(_screen(from: 14, streak: 14, goal: 2), isNot(confetti),
          'el segundo entrenamiento del día no cumple nada nuevo');
    });

    testWidgets('al compartir a media animación, la escena se completa primero', (tester) async {
      await open(tester, _screen());
      await play(tester, 1.8);
      expect(find.text(kilos(7240)), findsNothing);
      await tester.tap(find.byIcon(Icons.ios_share));
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.text(kilos(7240)), findsOneWidget);
    });

    testWidgets('se lee como una sola frase', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester, _screen(), still: true);
      expect(find.bySemanticsLabel('11 días de racha. ¡Así se construye!'), findsOneWidget);
      expect(find.bySemanticsLabel('Compartir'), findsOneWidget);
      semantics.dispose();
    });
  });

  testWidgets('al terminar de entrenar se abre con los datos de la sesión', (tester) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(Get.reset);
    final dio = DioClient();
    CoreBinding.init(ThemeController(), dio);
    Get.put(AuthController(AuthService(dio))).userName.value = 'Ana Torres';
    WorkoutBinding.init();
    Get.put(StreakController(_FakeStreakService()));
    await tester.pumpWidget(GetMaterialApp(
      home: TextButton(
        onPressed: () => showStreakCelebration([
          {'weight_kg': 60.0, 'reps_done': 10},
          {'weight_kg': 80.0, 'reps_done': 5},
        ]),
        child: const Text('Terminar'),
      ),
    ));
    await tester.pump();
    await tester.tap(find.text('Terminar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final shown = tester.widget<StreakCelebrationScreen>(find.byType(StreakCelebrationScreen));
    expect((shown.from, shown.streak, shown.best), (6, 7, 9));
    expect((shown.weeklyGoal, shown.today), (3, DateTime.now().weekday));
    expect(shown.trainedDaysThisWeek[shown.today - 1], isTrue);
    expect(shown.lifted, 1000);
    expect(shown.userName, 'Ana Torres');

    await play(tester, 1);
    await tester.tap(find.text('¡Vamos, Ana!'));
    await play(tester, 1);
    expect(find.byType(StreakCelebrationScreen), findsNothing);
  });
}
