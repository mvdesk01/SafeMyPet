import 'package:dio/dio.dart';
import 'package:pet_alert/api/app_logger.dart';

import 'api_client.dart';

class SpeciesService {///


  final Dio _dio = ApiClient().dio;  // 🔥 Uses your base URL setup

  Future<List<Map<String, dynamic>>> getSpeciesList() async {
    try {
      final response = await _dio.post("/SpeciesDetails");

      if (response.statusCode == 200||response.statusCode == 201 ) {
        final List data = response.data;
        logger.i("response data: ${response.data}");

        return data.map((e) => e as Map<String, dynamic>).toList();
      } else {
        throw Exception("Failed to load species: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Error fetching species: $e");
    }
  }
}
