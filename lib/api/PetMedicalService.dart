import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'api_client.dart';

class PetMedicalService {
  PetMedicalService._internal();
  static final PetMedicalService _instance =
  PetMedicalService._internal();
  factory PetMedicalService() => _instance;

  final Dio _dio = ApiClient().dio;

  /// 🐾 Insert / Update Pet Medical Details
  /// 🐾 Insert / Update Pet Medical Details
  Future<String?> savePetMedicalDetails({
    required int petId,
    required String treatmentDate, // dd/MM/yyyy
    required String remark,
    required String prescriptionBase64,
    required String flag, // "I" or "U"
    required String diagnosis,
    required int doctorId,
  }) async {
    final payload = {
      "PetID": petId,
      "TreatmentDate": treatmentDate,
      "Remark": remark,
      "Prescription": prescriptionBase64,
      "Flag": flag,
      "Diagnosis": diagnosis,
      "DoctorID": doctorId,
    };

    try {
      final response = await _dio.post(
        '/PetMedicalDetails',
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

        if (data is Map && data.containsKey("OutputResult")) {
          return data["OutputResult"];
        }
        return null;
      } else {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          message: "Unexpected status code ${response.statusCode}",
        );
      }
    } on DioException catch (e) {
      debugPrint(
        "PetMedicalService SAVE ERROR: ${e.response?.data ?? e.message}",
      );
      rethrow;
    }
  }


  /// 📜 Get Pet Medical History
  Future<List<Map<String, dynamic>>> getPetMedicalHistory({
    required int petId,
  }) async {
    final payload = {"PetID": petId};

    try {
      final response = await _dio.post(
        '/PetMedicalHistory',
        data: jsonEncode(payload),
        options: Options(
          headers: {
            "Content-Type": "application/json; charset=UTF-8",
          },
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;

        // ✅ CASE 1: API returns LIST
        if (data is List) {
          return List<Map<String, dynamic>>.from(data);
        }

        // ✅ CASE 2: API returns SINGLE OBJECT
        if (data is Map<String, dynamic>) {
          return [data]; // 👈 wrap in list
        }
      }//

      return [];
    } on DioException catch (e) {
      debugPrint(
          "PetMedicalService HISTORY ERROR: ${e.response?.data ?? e.message}");
      rethrow;
    }
  }

}
