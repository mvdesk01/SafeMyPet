import 'package:dio/dio.dart';

import '../network/api_error_handler.dart';
import '../network/dio_client1.dart';
import '../service/log_file_manager.dart';
import 'app_logger.dart';

class DeactivateUserService {

  final Dio _dio = DioClient.dio;

  Future<String> deactivateUser({
    required String type,
    required String emailId,
  }) async {

    final payload = {
      "type": type,
      "emailid": emailId,
    };

    try {
      final Response response = await _dio.post(
        "/deactivateuser",
        data: payload,
      );

      logger.i(
        "Deactivate User raw response (status: ${response.statusCode}) : ${response.data}",
      );

      if (response.statusCode == 200 || response.statusCode == 201) {

        if (response.data is List && response.data.isNotEmpty) {
          final result = response.data[0]["OutputResult"]?.toString() ?? "Unknown response";
          return result;
        } else {
          throw Exception("Invalid deactivate user response format");
        }

      } else {
        throw Exception("Failed to deactivate user");
      }

    } on DioException catch (e) {
      ApiErrorHandler.getMessage(e);
      rethrow;
    } catch (e) {
      logger.e("Error while deactivating user $e");
      LogFileManager.writeLog("Error while deactivating user $e");
      rethrow;
    }
  }
}