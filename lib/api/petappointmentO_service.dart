import 'package:dio/dio.dart';
import 'api_client.dart';
import 'app_logger.dart';

class PetAppointmentService {
  final Dio _dio = ApiClient().dio;

  Future<String> submitAppointment({
    required String ownerId,
    required String petId,
    required String doctorId,
    required String appointmentDate,
    required String appointmentTime,
    required String totime,
    required int appointmentid,
    required String flag, // I = Insert, C = Cancel
  }) async {
    try {
      final response = await _dio.post(
        "/PetAppointment",
        data: {
          "OwnerID": ownerId,
          "PetID": petId,
          "DoctorID": doctorId,
          "AppointmentDate": appointmentDate,
          "AppointmentTime": appointmentTime,
          "ToTime":totime,
          "AppointmentID":appointmentid,
          "Flag": flag,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;

        // ✅ API RETURNS LIST
        if (data is List && data.isNotEmpty) {
          return data.first['OutPutResult'].toString();
        }

        if (data is Map && data['OutPutResult'] != null) {
          return data['OutPutResult'].toString();
        }

        throw Exception("Unexpected appointment response format");
      }

      throw Exception("Appointment request failed");
    } catch (e) {
      logger.e("PetAppointment API error: $e");
      rethrow;
    }
  }
}

//  }
//}
