import 'package:dio/dio.dart';
import 'package:fit_tracker_app/core/network/dio_client.dart';

class WorkoutService {
  final Dio _dio;

  WorkoutService(DioClient dioClient) : _dio = dioClient.dio;

  Future<Response> getRoutines() async {
    return await _dio.get('/routines');
  }

  Future<Response> completeRoutine(
    int routineId, [
    List<Map<String, dynamic>>? sets,
  ]) async {
    return await _dio.post(
      '/routines/$routineId/complete',
      data: sets != null && sets.isNotEmpty ? {'sets': sets} : null,
    );
  }

  Future<Response> getExercises() async {
    return await _dio.get('/exercises');
  }

  Future<Response> createExercise(Map<String, dynamic> data) async {
    return await _dio.post('/exercises', data: data);
  }

  Future<Response> updateExercise(int id, Map<String, dynamic> data) async {
    return await _dio.put('/exercises/$id', data: data);
  }

  Future<Response> createRoutine(String name, List<Map<String, dynamic>> exercises) async {
    return await _dio.post('/routines', data: {
      'name': name,
      'exercises': exercises,
    });
  }

  Future<Response> updateRoutine(int id, String name, List<Map<String, dynamic>> exercises) async {
    return await _dio.put('/routines/$id', data: {
      'name': name,
      'exercises': exercises,
    });
  }

  Future<Response> deleteRoutine(int id) async {
    return await _dio.delete('/routines/$id');
  }

  Future<Response> archiveRoutine(int id) async {
    return await _dio.post('/routines/$id/archive');
  }

  Future<Response> unarchiveRoutine(int id) async {
    return await _dio.post('/routines/$id/unarchive');
  }

  Future<Response> getArchivedRoutines() async {
    return await _dio.get('/routines/archived');
  }

  Future<Response> getWeeklyProgress() async {
    return await _dio.get('/workouts/weekly-progress');
  }

  Future<Response> getWorkoutHistory() async {
    return await _dio.get('/workouts/history');
  }

  Future<Response> getPrograms() => _dio.get('/training/programs');

  Future<Response> addProgram(String key) => _dio.post('/training/programs/$key');

  Future<Response> getTrainingStatus() => _dio.get('/training/status');

  Future<Response> startDeload() => _dio.post('/training/deload');

  Future<Response> endDeload() => _dio.delete('/training/deload');

  Future<Response> getLastSessions(List<int> exerciseIds) async {
    return await _dio.get(
      '/exercises/last-sessions',
      queryParameters: {'ids[]': exerciseIds},
    );
  }

  Future<Response> getLastWeights(List<int> exerciseIds) async {
    return await _dio.get(
      '/exercises/last-weights',
      queryParameters: {'ids[]': exerciseIds},
    );
  }
}
