import 'package:dio/dio.dart';

import '../api/api_client.dart';
import '../api/app_logger.dart';

class DoctorWorkingScheduleService {
  final Dio _dio = ApiClient().dio;

  Future<List<Map<String, dynamic>>> getDoctorWorkingSchedule({
    required String doctorId,
  }) async {
    try {
      final response = await _dio.post(
        "/DoctorWorkingSchedule",
        data: {
          "DoctorID": doctorId,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        logger.i("✅ Doctor working schedule fetched");

        return List<Map<String, dynamic>>.from(
          (response.data as List).map(
                (e) => Map<String, dynamic>.from(e),
          ),
        );
      } else {
        throw Exception("Failed to fetch doctor working schedule");
      }
    } catch (e) {
      logger.e("❌ Error fetching doctor working schedule: $e");
      rethrow;
    }
  }
}

