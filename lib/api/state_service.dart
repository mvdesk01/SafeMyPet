import 'package:dio/dio.dart';
import 'api_client.dart';
import 'app_logger.dart';

class StateService {
  final Dio _dio = ApiClient().dio;

  Future<List<String>> getStates() async {
    try {
      final response = await _dio.post("/State");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List data = response.data;
        logger.i("State response: $data");

        // extract StateName directly
        return data
            .map((e) => e['StateName'].toString())
            .toList();
      } else {
        throw Exception("Failed to load states");
      }
    } catch (e) {
      logger.e("State API error: $e");
      rethrow;
    }
  }
}
