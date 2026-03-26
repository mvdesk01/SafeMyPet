import 'package:dio/dio.dart';
import 'api_client.dart';
import 'app_logger.dart';

class DoctorWorkingScheduleService {
  final Dio _dio = ApiClient().dio;

  /// Fetch doctor's working schedule
  Future<List<DoctorWorkingSchedule>> getDoctorWorkingSchedule({
    required String doctorId,
  }) async {
    try {
      final response = await _dio.post(
        "/DoctorWorkingSchedule",
        data: {
          "DoctorID": doctorId, // ✅ REQUIRED
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List data = response.data;

        return data
            .map(
              (e) => DoctorWorkingSchedule.fromJson(
            Map<String, dynamic>.from(e),
          ),
        )
            .toList();
      } else {
        throw Exception("Failed to load doctor working schedule");
      }
    } catch (e) {
      logger.e("DoctorWorkingSchedule API error: $e");
      rethrow;
    }
  }
}

class DoctorWorkingSchedule {
  final int doctorId;
  final String workingDay;
  final String fromTime; // HH:mm
  final String toTime;   // HH:mm
  final String duration; // minutes

  DoctorWorkingSchedule({
    required this.doctorId,
    required this.workingDay,
    required this.fromTime,
    required this.toTime,
    required this.duration,
  });

  factory DoctorWorkingSchedule.fromJson(Map<String, dynamic> json) {
    return DoctorWorkingSchedule(
      doctorId: json['DoctorID'],
      workingDay: json['WorkingDays'],
      fromTime: json['FromTime'],
      toTime: json['ToTime'],
      duration: json['Duration'],
    );
  }
}
