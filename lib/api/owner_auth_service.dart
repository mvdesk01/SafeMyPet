import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import 'app_logger.dart';

class OwnerAuthService {
  OwnerAuthService._internal();
  static final OwnerAuthService _instance = OwnerAuthService._internal();
  factory OwnerAuthService() => _instance;

  final Dio _dio = ApiClient().dio;

  /// 🔐 Authenticate user and return:
  /// {
  ///   "success": bool,
  ///   "flag": "O" | "D" | null
  /// }
  Future<Map<String, dynamic>> authenticate({
    required String emailOrPhone,
    required String password,
    required String devicetoken,
  }) async {
    final payload = {
      "EmailID": emailOrPhone,
      "Password": password,
      "DeviceToken":devicetoken
    };

    try {
      final resp = await _dio.post('/UserAuthentication', data: payload);

      final ok = resp.statusCode == 200 || resp.statusCode == 201;
      final data = resp.data;

      logger.i('Auth raw response (status ${resp.statusCode}): $data');

      if (!ok) {
        throw DioException(
          requestOptions: resp.requestOptions,
          response: resp,
          message: 'Unexpected status code ${resp.statusCode}',
        );
      }

      // ---------------- BOOLEAN EXTRACTION ----------------
      bool? _boolFromMap(Map m) {
        const keys = [
          'OutPutResult',
          'OutputResult',
          'outPutResult',
          'outPutresult',
          'result',
          'OutPutresult',
        ];
        for (final k in keys) {
          if (m.containsKey(k)) {
            final v = m[k];
            if (v is bool) return v;
            if (v is num) return v != 0;
            if (v is String) {
              final s = v.toLowerCase().trim();
              if (s == 'true' || s == '1') return true;
              if (s == 'false' || s == '0') return false;
            }
          }
        }
        return null;
      }

      bool success = false;
      String? flag;

      // ---------------- RESPONSE PARSING ----------------
      if (data is List && data.isNotEmpty && data.first is Map) {
        final first = Map<String, dynamic>.from(data.first);
        success = _boolFromMap(first) ?? false;
        flag = first['Flag']?.toString();
      } else if (data is Map) {
        final map = Map<String, dynamic>.from(data);
        success = _boolFromMap(map) ?? false;
        flag = map['Flag']?.toString();
      } else if (data is bool) {
        success = data;
      }

      // ---------------- SAVE DATA ON SUCCESS ----------------
      if (success) {
        final prefs = await SharedPreferences.getInstance();

        // ✅ Save email
        await prefs.setString('ownerEmail', emailOrPhone);

        // ✅ Save role flag (O / D)
        if (flag != null && flag.isNotEmpty) {
          await prefs.setString('userFlag', flag);
        }

        logger.i(
          "📌 Saved to SharedPreferences → email: $emailOrPhone | flag: $flag",
        );
      }

      return {
        'success': success,
        'flag': flag,
      };
    } on DioException {
      rethrow;
    } catch (e) {
      logger.e('AuthService unexpected error: $e');
      rethrow;
    }
  }
}
