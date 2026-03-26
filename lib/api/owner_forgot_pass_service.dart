// lib/api/owner_auth_service.dart
import 'package:dio/dio.dart';
import 'api_client.dart';
import 'app_logger.dart';

class OwnerForgotPassService {
  final Dio _dio = ApiClient().dio;

  /// Calls GetOTP
  /// Returns a map: { success: bool, message: String }
  Future<Map<String, dynamic>> sendOtp(String email) async {
    try {
      final body = {"EmailID": email};
      final response = await _dio.post("/GetOTP", data: body);

      // response.data may be a Map or string based on API; handle both
      final data = response.data;
      String message = "Unknown response";

      if (data is Map && data.containsKey("OutPutResult")) {
        message = data["OutPutResult"]?.toString() ?? message;
      } else if (data is String) {
        message = data;
      } else if (data is List && data.isNotEmpty) {
        // maybe returns list with map
        final first = data.first;
        if (first is Map && first.containsKey("OutPutResult")) {
          message = first["OutPutResult"]?.toString() ?? message;
        }
      }

      final success = message.toLowerCase().contains("otp sent");

      logger.i('GetOTP response: $message');
      return {"success": success, "message": message};
    } on DioError catch (e) {
      logger.e('GetOTP error: ${e.message} ${e.response?.data}');
      final msg = e.response?.data?.toString() ?? e.message;
      return {"success": false, "message": msg};
    } catch (e) {
      logger.e('GetOTP unexpected error: $e');
      return {"success": false, "message": e.toString()};
    }
  }

  /// Calls ForgotPassword
  /// body: { EmailID, Password, OTP }
  /// Returns { success: bool, message: String }
  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String password,
    required String otp,
  }) async {
    try {
      final body = {"EmailID": email, "Password": password, "OTP": otp};
      final response = await _dio.post("/ForgotPassword", data: body);

      final data = response.data;
      String message = "Unknown response";

      if (data is Map && data.containsKey("OutPutResult")) {
        message = data["OutPutResult"]?.toString() ?? message;
      } else if (data is String) {
        message = data;
      } else if (data is List && data.isNotEmpty) {
        final first = data.first;
        if (first is Map && first.containsKey("OutPutResult")) {
          message = first["OutPutResult"]?.toString() ?? message;
        }
      }

      // decide success: if message contains "success" or similar
      final success =
          message.toLowerCase().contains("success") || response.statusCode == 200;

      logger.i('ForgotPassword response: $message');
      return {"success": success, "message": message};
    } on DioError catch (e) {
      logger.e('ForgotPassword error: ${e.message} ${e.response?.data}');
      final msg = e.response?.data?.toString() ?? e.message;
      return {"success": false, "message": msg};
    } catch (e) {
      logger.e('ForgotPassword unexpected error: $e');
      return {"success": false, "message": e.toString()};
    }
  }

  /// Existing authenticate method you already have (kept if present elsewhere)
  Future<bool> authenticate({
    required String emailOrPhone,
    required String password,
  }) async {
    // keep your existing login code here if you have it; placeholder:
    try {
      final resp = await _dio.post('/Login', data: {
        "emailOrPhone": emailOrPhone,
        "password": password,
      });
      // parse resp as per your server
      return resp.statusCode == 200;
    } catch (e) {
      logger.e('authenticate error: $e');
      return false;
    }
  }
}
