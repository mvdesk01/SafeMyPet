import 'package:dio/dio.dart';
import 'api_client.dart';
import 'app_logger.dart';

class DoctorAppointmentScheduleService {
  final Dio _dio = ApiClient().dio;

  /// Fetch doctor's appointment slots (already split by duration)
  Future<List<DoctorAppointmentSlot>> getDoctorAppointmentSchedule({
    required String doctorId,
    required String workingDay,
    required String appdate
  }) async {
    try {
      final response = await _dio.post(
        "/DoctorAppointmentSchedule",
        data: {
          "DoctorID": doctorId,
          "WorkingDay": workingDay,
          "Appdate":appdate
// ✅ REQUIRED
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List data = response.data;

        return data
            .map(
              (e) => DoctorAppointmentSlot.fromJson(
            Map<String, dynamic>.from(e),
          ),
        )
            .toList();
      } else {
        throw Exception("Failed to load doctor appointment schedule");
      }
    } catch (e) {
      logger.e("DoctorAppointmentSchedule API error: $e");
      rethrow;
    }
  }
}
class DoctorAppointmentSlot {
  final int doctorId;
  final String workingDay;
  final String appdate;//
  final String scheduletype;// Monday, Tuesday, etc.
  final String fromTime;   // HH:mm
  final String toTime;     // HH:mm

  DoctorAppointmentSlot({
    required this.doctorId,
    required this.workingDay,
    required this.appdate,
    required this.scheduletype,
    required this.fromTime,
    required this.toTime,
  });

  factory DoctorAppointmentSlot.fromJson(Map<String, dynamic> json) {
    return DoctorAppointmentSlot(
      doctorId: json['DoctorID'],
      workingDay: json['WorkingDay'],
      appdate: json["AppDate"],
      scheduletype: json["ScheduleType"],
      fromTime: json['FromTime'],
      toTime: json['ToTime'],
    );
  }
}
