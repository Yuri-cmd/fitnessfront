import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fit_tracker_app/core/constants/app_constants.dart';
import 'package:fit_tracker_app/core/network/dio_client.dart';
import 'package:fit_tracker_app/features/checkin/data/checkin_models.dart';

class CheckinService {
  final Dio _dio;

  CheckinService(DioClient client) : _dio = client.dio;

  Options get _slow => Options(
        sendTimeout: const Duration(seconds: 90),
        receiveTimeout: const Duration(seconds: 140),
      );

  Future<CheckinStatus> getStatus() async {
    final response = await _dio.get('/progress/checkins');
    return CheckinStatus.fromJson(response.data as Map<String, dynamic>);
  }

  Future<double> readScale(XFile photo) async {
    final response = await _dio.post(
      '/progress/scale',
      data: FormData.fromMap({'photo': await _file(photo)}),
      options: _slow.copyWith(contentType: 'multipart/form-data'),
    );
    return ((response.data as Map<String, dynamic>)['weight'] as num).toDouble();
  }

  Future<Checkin> create(double weight, Map<PhotoView, XFile> photos) async {
    final response = await _dio.post(
      '/progress/checkins',
      data: FormData.fromMap({
        'weight': weight,
        for (final e in photos.entries) e.key.name: await _file(e.value),
      }),
      options: _slow.copyWith(contentType: 'multipart/form-data'),
    );
    return Checkin.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> analyze(int id) =>
      _dio.post('/progress/checkins/$id/analyze', options: _slow);

  Future<void> delete(int id) => _dio.delete('/progress/checkins/$id');

  Future<MultipartFile> _file(XFile f) => MultipartFile.fromFile(f.path, filename: f.name);

  static String photoUrl(int id, PhotoView view) =>
      '${AppConstants.baseUrl}/progress/checkins/$id/photo/${view.name}';
}
