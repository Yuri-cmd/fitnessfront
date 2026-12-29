import 'package:get/get.dart';
import 'package:fit_tracker_app/core/network/dio_client.dart';
import 'package:fit_tracker_app/features/checkin/data/checkin_service.dart';
import 'package:fit_tracker_app/features/checkin/presentation/checkin_controller.dart';

class CheckinBinding {
  static void init() {
    Get.put<CheckinController>(
      CheckinController(CheckinService(Get.find<DioClient>())),
      permanent: true,
    );
  }
}
