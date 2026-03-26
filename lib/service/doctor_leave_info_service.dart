import 'package:dio/dio.dart';
import '../api/api_client.dart';
import '../api/app_logger.dart';

class DoctorLeaveInfoService {
  final Dio _dio = ApiClient().dio;

  Future<List<Map<String, dynamic>>> getDoctorLeaveInfo({
    required String doctorId,
    required String fromDate,
    required String toDate,
  }) async {
    try {
      final response = await _dio.post(
        "/DoctorNotAvailableInfo",
        data: {
          "DoctorID": doctorId,
          "FromDate": fromDate,
          "ToDate": toDate,
        },
      );

      if (response.statusCode == 200 ||
          response.statusCode == 201) {

        logger.i("✅ Leave info fetched successfully");

        if (response.data is List) {
          return List<Map<String, dynamic>>.from(response.data);
        } else {
          return [];
        }

      } else {
        throw Exception("Failed to fetch leave info");
      }

    } catch (e) {
      logger.e("❌ Error fetching leave info: $e");
      rethrow;
    }
  }
}