import 'package:dio/dio.dart';
import '../api/api_client.dart';
import '../api/app_logger.dart';

class DoctorLeaveService {
  final Dio _dio = ApiClient().dio;

  Future<void> markDoctorNotAvailable({
    required String doctorId,
    required String fromDate,
    required String toDate,
    required String flag, // I = Insert, U = Update
    String? transactionId, // Required only for Update
  }) async {
    try {
      final Map<String, dynamic> data = {
        "DoctorID": doctorId,
        "FromDate": fromDate,
        "ToDate": toDate,
        "Flag": flag,
      };

      /// ✅ If Update → add TransactionID
      if (flag == "U") {
        if (transactionId == null || transactionId.isEmpty) {
          throw Exception("TransactionID required for update");
        }

        data["TransactionID"] = transactionId;
      }

      final response = await _dio.post(
        "/DoctorNotAvailable",
        data: data,
      );

      if (response.statusCode == 200 ||
          response.statusCode == 201) {
        logger.i("✅ Doctor leave ${flag == "I" ? "inserted" : "updated"} successfully");
      } else {
        throw Exception("Failed to process doctor leave");
      }

    } catch (e) {
      logger.e("❌ Error marking doctor leave: $e");
      rethrow;
    }
  }
}