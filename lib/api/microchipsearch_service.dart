import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'api_client.dart';
///
class MicrochipSearchService {
  MicrochipSearchService._internal();
  static final MicrochipSearchService _instance =
  MicrochipSearchService._internal();
  factory MicrochipSearchService() => _instance;

  final Dio _dio = ApiClient().dio;

  /// 🔍 Fetch doctor profile by email
  Future<Map<String, dynamic>?> getmicrochipdetails({
    required String microchipnumber,
  }) async {
    final payload = {
      "MicrochipNo": microchipnumber,
    };

    try {
      final response = await _dio.post(
        '/MicrochipInfo', // 🔴 replace with actual endpoint if name differs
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
          "MicrochipSearchService ERROR: ${e.response?.data ?? e.message}");
      rethrow;
    }
  }
}


