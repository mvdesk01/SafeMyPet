
import 'package:dio/dio.dart';

import 'api_client.dart';

class PetdetailsUpdate{

  PetdetailsUpdate._internal();
  static final PetdetailsUpdate _instance = PetdetailsUpdate._internal();
  factory PetdetailsUpdate() => _instance;

  final Dio _dio = ApiClient().dio;

  ///pet registration
  Future<Map<String, dynamic>> updatepetdetails({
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
//   final payload = {
//     "PetID": petid,
//     "OwnerID": ownerid,
//     "PetName": petname,
//     "SpeciesID": speciesID,
//     "BreedID": breedID,
//     "Gender": gender,
//     "DateOfBirth": dob,
//     "Color": color,
//     "Photo": photo,
//     "Microchip":microchip,
//     "MicrochipDate":microchipdate,
//     "DoctorID":doctorID,
//     "Status":status,
//     "Flag":flag,
//   };
//   try {
//     final resp = await _dio.post('/PetRegistration', data: payload);
//     if (resp.statusCode == 200 || resp.statusCode == 201) {
//       if (resp.data is Map<String, dynamic>) return Map<String, dynamic>.from(resp.data);
//       // some APIs return string or other; normalize
//       logger.i("response data: ${resp.data}");
//       return {"OutPutResult": resp.data.toString()};
//     } else {
//       throw DioException(
//           requestOptions: resp.requestOptions,
//           response: resp,
//           message: 'Unexpected status code ${resp.statusCode}');
//     }
//   } on DioException catch (e) {
//     // rethrow to let UI handle messaging
//     rethrow;
//   } catch (e) {
//     rethrow;
//   }
// }


}