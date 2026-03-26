import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../Api/api_client.dart';
import 'app_logger.dart';   // adjust path if needed

class ChangePasswordService {
  ChangePasswordService._internal();
  static final ChangePasswordService _instance =
  ChangePasswordService._internal();

  factory ChangePasswordService() => _instance;

  final Dio _dio = ApiClient().dio;

  /// Change Password API
  Future<String> changePassword({
    required String appId,
    required String type,
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final payload = {
        "AppID": appId,
        "Type": type, // "O" for Owner
        "OldPassword": oldPassword,
        "NewPassword": newPassword,
      };

      final response = await _dio.post(
        "/ChangePassword",  // 🔥 replace with your actual endpoint
        data: payload,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;

        if (data is List && data.isNotEmpty) {
          final result = data.first["OutPutResult"]?.toString() ?? "";
          logger.i("not changes"+result);
          return result;
        }

        throw Exception("Unexpected response format");
      }

      throw Exception("Failed with status code ${response.statusCode}");
    } on DioException catch (e) {
      logger.i("not changed$e");

      debugPrint("ChangePassword Dio Error: ${e.response?.data}");
      rethrow;
    } catch (e) {
      logger.i("not changesd $e");

      debugPrint("ChangePassword Unexpected Error: $e");
      rethrow;
    }
  }
}