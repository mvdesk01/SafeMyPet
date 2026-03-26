

import 'package:dio/dio.dart';
import 'package:pet_alert/api/api_client.dart';

import 'app_logger.dart';

class PetRegistration{

  PetRegistration._internal();
  static final PetRegistration _instance = PetRegistration._internal();
  factory PetRegistration() => _instance;

  final Dio _dio = ApiClient().dio;

  ///pet registration
  Future<Map<String, dynamic>> registerpet({
    required int petid,
    required int ownerid,
    required String petname,
    required int speciesID,
    required int breedID,
    required String gender,
    required String dob,
    required String color,
    required String photo,
    required String microchip,
    required String microchipdate,
    required int doctorID,
    required String status,
    required String flag,
    required double weight,
  }) async {
    final payload = {
      "PetID": petid,
      "OwnerID": ownerid,
      "PetName": petname,
      "SpeciesID": speciesID,
      "BreedID": breedID,
      "Gender": gender,
      "DateOfBirth": dob,
      "Color": color,
      "Photo": photo,
      "Microchip": microchip,
      "MicrochipDate": microchipdate,
      "DoctorID": doctorID,
      "Status": status,
      "Flag": flag,
      "Weight": weight,
    };

    try {
      final resp = await _dio.post('/PetRegistration', data: payload);

      if (resp.statusCode == 200 || resp.statusCode == 201) {
        final data = resp.data;

        if (data is List && data.isNotEmpty && data.first is Map) {
          return Map<String, dynamic>.from(data.first);
        }

        if (data is Map<String, dynamic>) {
          return data;
        }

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