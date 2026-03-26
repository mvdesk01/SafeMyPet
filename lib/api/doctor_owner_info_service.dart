import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
///
import 'api_client.dart';

class DoctorOwnerInfoService {
  DoctorOwnerInfoService._internal();
  static final DoctorOwnerInfoService _instance =
  DoctorOwnerInfoService._internal();
  factory DoctorOwnerInfoService() => _instance;

  final Dio _dio = ApiClient().dio;

  /// Fetches owners for the given doctor
  Future<List<Map<String, dynamic>>> getOwnersByDoctor({
    required int doctorId,
  }) async {
    final payload = {
      "DoctorID": doctorId,
    };

    try {
      final resp = await _dio.post(
        '/DoctorOwnerInfo',
        data: jsonEncode(payload),
        options: Options(
          headers: {
            "Content-Type": "application/json; charset=UTF-8",
          },
          responseType: ResponseType.json,
        ),
      );

      if (resp.statusCode == 200 || resp.statusCode == 201) {
        final data = resp.data;
        if (data is List) {
          // Safely convert to List<Map<String, dynamic>>
          return List<Map<String, dynamic>>.from(data);
        } else {
          throw Exception("Unexpected response format: $data");
        }
      } else {
        throw DioException(
          requestOptions: resp.requestOptions,
          response: resp,
          message: "Unexpected status code ${resp.statusCode}",
        );
      }
    } on DioException catch (e) {
      debugPrint("DoctorOwnerInfo ERROR: ${e.response?.data ?? e.message}");
      rethrow;
    }
  }
}
