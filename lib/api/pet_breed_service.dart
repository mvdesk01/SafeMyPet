import 'package:dio/dio.dart';
import 'package:pet_alert/api/app_logger.dart';

import 'api_client.dart';

class BreedService {///
  final Dio _dio = ApiClient().dio;

  Future<List<Map<String, dynamic>>> getBreeds(String speciesId) async {
    try {
      final response = await _dio.post(
        "/BreedDetails",
        data: {"SpeciesID": speciesId},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List data = response.data;
        logger.i("breed:${response.data}");
        return data.map((e) => e as Map<String, dynamic>).toList();
      } else {
        throw Exception("Failed to load breeds");
      }
    } catch (e) {
      throw Exception("Breed API error: $e");
    }
  }
}
