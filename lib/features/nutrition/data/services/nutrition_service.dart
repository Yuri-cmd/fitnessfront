import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fit_tracker_app/core/constants/app_constants.dart';
import 'package:fit_tracker_app/core/network/dio_client.dart';

class NutritionService {
  final Dio _dio;

  NutritionService(DioClient dioClient) : _dio = dioClient.dio;

  /// La IA tarda bastante más que el resto de la API.
  Options get _slow => Options(
        sendTimeout: const Duration(seconds: 60),
        receiveTimeout: const Duration(seconds: 140),
      );

  Future<Response> getPlan() => _dio.get('/diet/plan');

  Future<Response> generatePlan(Map<String, dynamic> data) =>
      _dio.post('/diet/plan', data: data, options: _slow);

  /// La receta de un plato del menú. Con [another], otra forma de prepararlo.
  Future<Response> getRecipe(
          {required int planId, required int day, required int meal, bool another = false}) =>
      _dio.post(
        '/diet/recipe',
        data: {'plan_id': planId, 'day': day, 'meal': meal, 'another': another},
        options: _slow,
      );

  Future<Response> getAdjustment() => _dio.get('/diet/adjustment');

  Future<Response> applyAdjustment() => _dio.post('/diet/adjustment');

  Future<Response> getDay(String date) =>
      _dio.get('/diet/day', queryParameters: {'date': date});

  Future<Response> addMeal({
    required String mealType,
    required String date,
    String? description,
    XFile? photo,
  }) async {
    final form = FormData.fromMap({
      'meal_type': mealType,
      'date': date,
      if (description != null && description.isNotEmpty) 'description': description,
      if (photo != null)
        'photo': await MultipartFile.fromFile(photo.path, filename: photo.name),
    });
    return _dio.post(
      '/diet/meals',
      data: form,
      options: _slow.copyWith(contentType: 'multipart/form-data'),
    );
  }

  Future<Response> getQuickMeals() => _dio.get('/diet/quick-meals');

  Future<Response> logQuickMeal(
          {required int id, required bool favorite, required String mealType, required String date}) =>
      _dio.post('/diet/quick-meals', data: {
        favorite ? 'favorite_id' : 'meal_id': id,
        'meal_type': mealType,
        'date': date,
      });

  Future<Response> addFavorite(int mealId) =>
      _dio.post('/diet/favorites', data: {'meal_id': mealId});

  Future<Response> removeFavorite(int id) => _dio.delete('/diet/favorites/$id');

  Future<Response> deleteMeal(int id) => _dio.delete('/diet/meals/$id');

  Future<Response> review(String date, String? question) => _dio.post(
        '/diet/review',
        data: {
          'date': date,
          if (question != null && question.isNotEmpty) 'question': question,
        },
        options: _slow,
      );

  static String photoUrl(int id) => '${AppConstants.baseUrl}/diet/meals/$id/photo';
}
