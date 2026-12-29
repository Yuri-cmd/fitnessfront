import 'package:dio/dio.dart' show Response, RequestOptions;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fit_tracker_app/core/network/dio_client.dart';
import 'package:fit_tracker_app/core/services/health_service.dart';
import 'package:fit_tracker_app/features/workout/data/models/exercise_model.dart';
import 'package:fit_tracker_app/features/workout/data/models/routine_model.dart';
import 'package:fit_tracker_app/features/workout/data/models/training_models.dart';
import 'package:fit_tracker_app/features/workout/data/services/workout_service.dart';
import 'package:fit_tracker_app/features/workout/presentation/controllers/training_session_controller.dart';
import 'package:fit_tracker_app/features/workout/presentation/controllers/workout_controller.dart';

class _FakeService extends WorkoutService {
  _FakeService() : super(DioClient());

  @override
  Future<Response> getLastSessions(List<int> exerciseIds) async => Response(
        requestOptions: RequestOptions(),
        statusCode: 200,
        data: <String, dynamic>{
          for (final id in exerciseIds)
            '$id': <String, dynamic>{
              'date': '2026-12-26T18:00:00Z',
              'sets': [
                for (var i = 1; i <= 2; i++)
                  <String, dynamic>{
                    'set_number': i,
                    'reps': 12,
                    'reps_tracked': true,
                    'weight_kg': id * 10,
                  },
              ],
            },
        },
      );
}

class _FakeWorkoutController extends WorkoutController {
  _FakeWorkoutController(super.service, super.health);

  // Sin sesión ni red en la prueba.
  @override
  // ignore: must_call_super
  void onInit() {}
}

const _pivot = ExercisePivot(sets: 2, reps: 8, repsMax: 12);
const _routine = Routine(id: 1, name: 'Empuje', exercises: [
  Exercise(id: 5, name: 'Press de banca', pivot: _pivot),
  Exercise(id: 6, name: 'Press militar', pivot: _pivot),
]);

Future<TrainingSessionController> _start(WidgetTester tester) async {
  final c = Get.put(TrainingSessionController(routine: _routine));
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pump(const Duration(milliseconds: 200));
  return c;
}

/// Quita los avisos y temporizadores pendientes antes de terminar.
Future<void> _finish(WidgetTester tester) async {
  Get.delete<TrainingSessionController>();
  await tester.pump(const Duration(seconds: 5));
  await tester.pump(const Duration(seconds: 5));
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    // Ningún plugin nativo existe en las pruebas.
    messenger.allMessagesHandler = (channel, handler, message) async =>
        handler != null
            ? handler(message)
            : channel.startsWith('flutter/')
                ? null
                : const StandardMethodCodec().encodeSuccessEnvelope(null);
    Get.put<WorkoutService>(_FakeService());
    Get.put<WorkoutController>(
        _FakeWorkoutController(Get.find<WorkoutService>(), HealthService()));
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.allMessagesHandler = null;
    Get.reset();
  });

  testWidgets('guarda el esfuerzo y no envía las series saltadas', (tester) async {
    await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));
    final c = await _start(tester);
    expect(c.controllers[0][0].text, '52.5');

    c.setRir(2);
    await c.completeSet();
    c.skipRest();
    await tester.pump(const Duration(milliseconds: 100));
    c.skipSet();
    await tester.pump(const Duration(milliseconds: 100));

    final sets = c.collectSetData();
    expect(sets, hasLength(1));
    expect(sets.single['rir'], 2);
    expect(sets.single['exercise_id'], 5);
    expect(c.totalVolume, 52.5 * 8);
    await _finish(tester);
  });

  testWidgets('tocar el mismo esfuerzo lo quita', (tester) async {
    await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));
    final c = await _start(tester);
    c.setRir(1);
    expect(c.currentRir, 1);
    c.setRir(1);
    expect(c.currentRir, isNull);
    await _finish(tester);
  });

  testWidgets('cambia el ejercicio, sugiere su propia carga y se restaura', (tester) async {
    await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));
    var c = await _start(tester);
    await c.swapExercise(const Exercise(id: 9, name: 'Press con mancuernas'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(c.currentEx!.name, 'Press con mancuernas');
    expect(c.currentEx!.pivot!.sets, 2);
    expect(c.controllers[0][0].text, '92.5');

    c.setRir(0);
    await c.completeSet();
    expect(c.canSwapExercise, isFalse);
    await tester.pump(const Duration(milliseconds: 100));
    Get.delete<TrainingSessionController>();
    await tester.pump();

    c = await _start(tester);
    expect(c.exercises.first.id, 9);
    expect(c.sets[0][0]['done'], isTrue);
    expect(c.collectSetData().single['rir'], 0);
    await _finish(tester);
  });

  testWidgets('en semana de descarga precarga menos peso', (tester) async {
    await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));
    Get.find<WorkoutController>().trainingStatus.value =
        TrainingStatus(deloadUntil: DateTime(2027));
    final c = await _start(tester);
    expect(c.controllers[0][0].text, '42.5');
    await _finish(tester);
  });
}
