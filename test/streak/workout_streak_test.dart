import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:fit_tracker_app/core/network/dio_client.dart';
import 'package:fit_tracker_app/features/streak/data/services/streak_service.dart';
import 'package:fit_tracker_app/features/streak/presentation/controllers/streak_controller.dart';
import 'package:fit_tracker_app/features/streak/presentation/widgets/recover_workout_hint.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/week_activity_card.dart';

class _FakeStreakService extends StreakService {
  final int streak;
  final DateTime? lastWorkout;
  DateTime? recoverUntil;

  _FakeStreakService(this.streak, this.lastWorkout) : super(DioClient());

  @override
  Future<Response> getStreaks() async => Response(
        requestOptions: RequestOptions(),
        statusCode: 200,
        data: {
          'workout_streak': streak,
          'water_streak': 0,
          'best_workout_streak': streak,
          'best_water_streak': 0,
          'last_workout_date':
              lastWorkout == null ? null : DateFormat('yyyy-MM-dd').format(lastWorkout!),
          'training_days': [1, 3, 5],
          'recover_until':
              recoverUntil == null ? null : DateFormat('yyyy-MM-dd').format(recoverUntil!),
        },
      );
}

Future<StreakController> _load(int streak, DateTime? lastWorkout) async {
  final c = StreakController(_FakeStreakService(streak, lastWorkout));
  await c.load();
  return c;
}

void main() {
  test('el entrenamiento de hoy suma a la racha una sola vez', () async {
    final now = DateTime.now();
    expect((await _load(4, DateTime(now.year, now.month, now.day - 3))).afterWorkout, 5);
    expect((await _load(5, now)).afterWorkout, 5);
    expect((await _load(0, null)).afterWorkout, 1);
    expect((await _load(4, now)).trainingDays, [1, 3, 5]);
  });

  test('dice hasta cuándo puede recuperar el entrenamiento que se saltó', () async {
    await initializeDateFormatting('es_ES');
    final thursday = DateTime(2027, 1, 7, 23, 50);
    expect(recoverWorkoutText(DateTime(2027, 1, 7), thursday),
        'Te faltó un entrenamiento. Recupéralo hoy y mantienes tu racha.');
    expect(recoverWorkoutText(DateTime(2027, 1, 8), thursday), contains('Recupéralo hasta mañana y'));
    expect(recoverWorkoutText(DateTime(2027, 1, 10), thursday), contains('Recupéralo hasta el domingo y'));
    expect(recoverWorkoutText(DateTime(2027, 1, 6), thursday), isNull);
  });

  testWidgets('el aviso para recuperarlo desaparece al entrenar', (tester) async {
    final service = _FakeStreakService(5, null)..recoverUntil = DateTime.now();
    final c = Get.put(StreakController(service));
    addTearDown(Get.reset);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: RecoverWorkoutHint())));
    await tester.pump();
    expect(find.textContaining('Recupéralo hoy'), findsOneWidget);

    service.recoverUntil = null;
    await c.load();
    await tester.pump();
    expect(find.byType(Text), findsNothing);
  });

  group('la semana se mide contra los días elegidos', () {
    Future<void> pump(WidgetTester tester, int trained, int? goal) => tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: WeekActivityCard(
              trainedDays: [for (var i = 0; i < 7; i++) i < trained],
              goal: goal,
              today: trained,
            ),
          ),
        ));

    testWidgets('en curso', (tester) async {
      await pump(tester, 2, 3);
      expect(find.text('2 / 3 días esta semana'), findsOneWidget);
      expect(find.text('1 más para completar tu semana 🏆'), findsOneWidget);
    });

    testWidgets('completa, también con días extra', (tester) async {
      for (final trained in [3, 4]) {
        await pump(tester, trained, 3);
        expect(find.text('$trained días esta semana'), findsOneWidget);
        expect(find.text('¡Semana completa! 🏆'), findsOneWidget);
      }
    });

    testWidgets('sin días elegidos no exige ninguno', (tester) async {
      await pump(tester, 1, null);
      expect(find.text('1 día esta semana'), findsOneWidget);
      expect(find.textContaining('semana 🏆'), findsNothing);
    });
  });
}
