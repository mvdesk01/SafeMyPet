import 'package:dio/dio.dart';

import 'api_client.dart';
import 'app_logger.dart';

class InsuranceService {
  final Dio _dio = ApiClient().dio;

  Future<List<Map<String, String>>> getInsuranceList() async {
    try {
      final response = await _dio.post("/InsuranceDetails");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List data = response.data;
        logger.i("Insurance response: $data");

        return data.map<Map<String, String>>((e) {
          return {
            "InsuranceID": e["InsuranceID"].toString(),
            "InsuranceName": e["InsuranceName"].toString(),
          };
        }).toList();
      } else {
        throw Exception("Failed to load insurance details");
      }
    } catch (e) {
      logger.e("Insurance API error: $e");
      rethrow;
    }
  }
}
