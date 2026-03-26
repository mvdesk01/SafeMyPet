import 'package:dio/dio.dart';

import 'api_client.dart';
import 'app_logger.dart';

class PetInsuranceService {
  final Dio _dio = ApiClient().dio;

  Future<void> savePetInsurance({
    required int petId,
    required int insuranceId,
    required String insuranceHex,
    required String insuranceExpiryDate,
    required String flag, // "I" / "U"
  }) async {
    try {
      final response = await _dio.post(
        "/PetInsurance",
        data: {
          "PetID": petId,
          "InsuranceID": insuranceId,
          "Insurance": insuranceHex,
          "InsuranceExpiryDate": insuranceExpiryDate,
          "Flag": flag,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        logger.i("PetInsurance saved successfully");
      } else {
        throw Exception("Failed to save pet insurance");
      }
    } catch (e) {
      logger.e("PetInsurance API error: $e");
      rethrow;
    }
  }
}
