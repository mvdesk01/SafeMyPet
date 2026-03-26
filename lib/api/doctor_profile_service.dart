import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'api_client.dart';
///
class DoctorProfileService {
  DoctorProfileService._internal();
  static final DoctorProfileService _instance =
  DoctorProfileService._internal();
  factory DoctorProfileService() => _instance;

  final Dio _dio = ApiClient().dio;

  /// 🔍 Fetch doctor profile by email
  Future<Map<String, dynamic>?> getDoctorByEmail({
    required String email,
  }) async {
    final payload = {
      "EmailID": email,
    };

    try {
      final response = await _dio.post(
        '/DoctorInfo', // 🔴 replace with actual endpoint if name differs
        data: jsonEncode(payload),
        options: Options(
          headers: {
            "Content-Type": "application/json; charset=UTF-8",
          },
          responseType: ResponseType.json,
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;

        // API returns LIST
        if (data is List && data.isNotEmpty) {
          return Map<String, dynamic>.from(data.first);
        }

        return null; // no doctor found
      } else {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          message: "Unexpected status code ${response.statusCode}",
        );
      }
    } on DioException catch (e) {
      debugPrint(
          "DoctorProfileService ERROR: ${e.response?.data ?? e.message}");
      rethrow;
    }
  }
}
