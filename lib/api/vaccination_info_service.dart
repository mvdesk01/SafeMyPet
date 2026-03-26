import 'package:dio/dio.dart';

import 'api_client.dart';
import 'app_logger.dart';

class PetVaccinationService {
  final Dio _dio = ApiClient().dio;

  Future<List<Map<String, dynamic>>> getPetVaccinations(int petId) async {
    try {
      final response = await _dio.post(
        "/PetVaccinationInfo",
        data: {
          "PetID": petId,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List data = response.data;
        logger.i("PetVaccination response: $data");

        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception("Failed to load pet vaccination info");
      }
    } catch (e) {
      logger.e("PetVaccination API error: $e");
      rethrow;
    }
  }
}

