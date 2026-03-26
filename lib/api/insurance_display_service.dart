
import 'package:dio/dio.dart';

import 'api_client.dart';
import 'app_logger.dart';

class PetInsuranceInfoService {
  final Dio _dio = ApiClient().dio;

  Future<List<Map<String, dynamic>>> getPetInsuranceInfo({
    required int petId,
  }) async {
    try {
      final response = await _dio.post(
        "/PetInsuranceInfo",
        data: {
          "PetID": petId,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List data = response.data;
        logger.i("PetInsuranceInfo response: $data");

        return data.map<Map<String, dynamic>>((e) {
          return {
            "PetID": e["PetID"],
            "InsuranceID": e["InsuranceID"],
            "InsuranceName": e["InsuranceName"],
            "Insurance": e["Insurance"], // hex (may be empty)
            "InsuranceExpiryDate": e["InsuranceExpiryDate"],
            "Flag": e["Flag"],
          };
        }).toList();
      } else {
        throw Exception("Failed to load pet insurance info");
      }
    } catch (e) {
      logger.e("PetInsuranceInfo API error: $e");
      rethrow;
    }
  }
}
