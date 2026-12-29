import 'package:get/get.dart';
import 'package:fit_tracker_app/core/network/dio_client.dart';
import 'package:fit_tracker_app/features/nutrition/data/services/nutrition_service.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/controllers/nutrition_controller.dart';

class NutritionBinding {
  static void init() {
    Get.put<NutritionController>(
      NutritionController(NutritionService(Get.find<DioClient>())),
      permanent: true,
    );
  }
}
