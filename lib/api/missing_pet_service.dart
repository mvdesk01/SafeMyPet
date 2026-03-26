import 'package:dio/dio.dart';
import 'api_client.dart';
import 'app_logger.dart';

class MissingPetService {
  MissingPetService._internal();
  static final MissingPetService _instance = MissingPetService._internal();
  factory MissingPetService() => _instance;

  final Dio _dio = ApiClient().dio;

  Future<dynamic> getMissingPetDetails({int? petID}) async {
    final Map<String, dynamic>? payload =
    petID == null ? null : {"PetID": petID};

    try {
      final response = await _dio.post(
        "/LostDetails",
        data: payload,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        logger.i("MissingPetService response => ${response.data}");
        return response.data; // Can be Map OR List
      }

      throw Exception("Unexpected status code: ${response.statusCode}");
    } on DioException catch (e) {
      logger.e(
        "MissingPetService DioException: ${e.response?.data ?? e.message}",
      );
      rethrow;
    } catch (e) {
      logger.e("MissingPetService unknown error: $e");
      rethrow;
    }
  }
}
