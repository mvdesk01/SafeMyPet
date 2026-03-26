import 'package:dio/dio.dart';

import 'api_client.dart';
import 'app_logger.dart';

class Vaccinationregistration{

  Vaccinationregistration._internal();
  static final Vaccinationregistration _instance = Vaccinationregistration._internal();
  factory Vaccinationregistration() => _instance;

  final Dio _dio = ApiClient().dio;

  ///pet registration
  Future<Map<String, dynamic>> vaccinedocument({
    required int petid,
    required int ownerid,
    required String petname,
    required String vaccinationPhotoHex,
    required String vaccinationdate,
    required String flag,
    required int vaccinationId,
    required int VaccinationBy,
    required String VaccinationExpiryDate
  }) async {
    final payload = {
      "PetID": petid,
      "OwnerID": ownerid,
      "PetName": petname,
      "VaccinationPhoto": vaccinationPhotoHex,
      "VaccinationDate": vaccinationdate,
      "Flag": flag,
      "VaccinationID":vaccinationId,
      "VaccinationBy":VaccinationBy,
      "VaccinationexpiryDate":VaccinationExpiryDate
    };

    try {
      final resp = await _dio.post('/PetVaccination', data: payload);

      if (resp.statusCode == 200 || resp.statusCode == 201) {
        final data = resp.data;
        logger.i("response vaccine data: ${resp.data}");

        // Case: response = [{"OutPutResult": "..."}]
        if (data is List && data.isNotEmpty && data.first is Map) {
          return Map<String, dynamic>.from(data.first);
        }

        // Case: response = {"OutPutResult": "..."}
        if (data is Map<String, dynamic>) {
          return data;
        }

        // fallback
        return {"OutPutResult": data.toString()};
      } else {
        throw DioException(
          requestOptions: resp.requestOptions,
          response: resp,
          message: "Unexpected Status ${resp.statusCode}",
        );
      }
    } catch (e) {
      rethrow;
    }
  }
}