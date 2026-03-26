import 'package:dio/dio.dart';
import '../api/api_client.dart';
import '../api/app_logger.dart';

class DoctorLeaveCheckService {
  final Dio _dio = ApiClient().dio;

  Future<bool> checkDoctorNotAvailable({
    required String doctorId,
    required String appDate,
  }) async {
    final response = await _dio.post(
      "/DoctorNotAvailableCheck",
      data: {
        "DoctorID": doctorId,
        "AppDate": appDate,
      },
    );

    if ((response.statusCode == 200 ||
        response.statusCode == 201) &&
        response.data is List &&
        response.data.isNotEmpty) {

      final data = response.data[0];

      final bool isOnLeave = data["Status"] == true;

      return isOnLeave; // TRUE = leave applied
    }

    return false;
  }
}