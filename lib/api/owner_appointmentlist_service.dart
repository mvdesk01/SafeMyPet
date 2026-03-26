import 'package:dio/dio.dart';
import 'api_client.dart';
import 'app_logger.dart';

class OwnerAppointmentService {
  final Dio _dio = ApiClient().dio;

  /// Fetch all appointments for an owner
  Future<List<OwnerAppointment>> getAppointmentsByOwner({
    required String ownerId,
  }) async {
    try {
      final response = await _dio.post(
        "/PetAppointmentInfo", // ⚠️ confirm endpoint name
        data: {
          "OwnerID": ownerId,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;

        if (data is! List) {
          throw Exception("Unexpected appointment response format");
        }

        final appointments = data
            .map(
              (e) => OwnerAppointment.fromJson(
            Map<String, dynamic>.from(e),
          ),
        )
            .where((a) => a.isValid) // 🛡 safety filter
            .toList();

        logger.i(
          "OwnerAppointmentService: owner=$ownerId, total=${appointments.length}",
        );

        return appointments;
      }

      throw Exception("Unexpected status code: ${response.statusCode}");
    } on DioException catch (e) {
      logger.e(
        "OwnerAppointmentService DioException: ${e.response?.data ?? e.message}",
      );
      rethrow;
    } catch (e) {
      logger.e("OwnerAppointmentService error: $e");
      rethrow;
    }
  }
}
class OwnerAppointment {
  final int ownerId;
  final int appointmentId;
  final int petId;
  final int doctorId;

  final String petName;
  final String doctorName;
  final String appointmentDate;
  final String appointmentTime;
  final String experience;

  OwnerAppointment({
    required this.ownerId,
    required this.appointmentId,
    required this.petId,
    required this.doctorId,
    required this.petName,
    required this.doctorName,
    required this.appointmentDate,
    required this.appointmentTime,
    required this.experience
  });

  factory OwnerAppointment.fromJson(Map<String, dynamic> json) {
    return OwnerAppointment(
      ownerId: json['OwnerID'] ?? 0,
      appointmentId: json['AppointmentID'] ?? 0,
      petId: json['PetID'] ?? 0,
      doctorId: json['DoctorID'] ?? 0,
      petName: (json['PetName'] ?? '').toString(),
      doctorName: (json['DoctorName'] ?? '').toString(),
      appointmentDate: (json['AppointmentDate'] ?? '').toString(),
      appointmentTime: (json['AppointmentTime'] ?? '').toString(),
      experience:  (json['Experience'] ?? '').toString(),
    );
  }

  bool get isValid =>
      petId != 0 &&
          doctorId != 0 &&
          appointmentDate.isNotEmpty &&
          appointmentTime.isNotEmpty;
}
