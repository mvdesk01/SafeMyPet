import 'package:dio/dio.dart';
import 'api_client.dart';
import 'app_logger.dart';

class CityService {
  final Dio _dio = ApiClient().dio;

  Future<List<String>> getCities({required String stateName}) async {
    try {
      final response = await _dio.post(
        "/City",
        data: {
          "StateName": stateName, // ✅ REQUIRED
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List data = response.data;
        return data.map((e) => e['CityName'].toString()).toList();
      } else {
        throw Exception("Failed to load cities");
      }
    } catch (e) {
      logger.e("City API error: $e");
      rethrow;
    }
  }
}

