import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/app_logger.dart';

class DoctorScheduleService {
  final Dio _dio = ApiClient().dio;

  Future<void> saveDoctorSchedule({
    required String doctorId,
    required String workingDay,

    // Morning Session
     TimeOfDay? fromTime,
     TimeOfDay? toTime,

    // Evening Session (Optional)
    TimeOfDay? eFromTime,
    TimeOfDay? eToTime,

    required int duration,
    required String flag,
  }) async {
    try {
      final response = await _dio.post(
        "/DoctorsWorkingDays",
        data: {
          "DoctorID": doctorId,
          "WorkingDays": _mapDay(workingDay),

          // Morning
          "FromTime": fromTime != null ?_formatTime(fromTime): "",
          "ToTime": toTime != null ?_formatTime(toTime): "",

          // Evening (only if provided)
          "EFromTime": eFromTime != null ? _formatTime(eFromTime) : "",
          "EToTime": eToTime != null ? _formatTime(eToTime) : "",

          "Duration": duration.toString(),
          "Flag": flag,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        logger.i("✅ $workingDay $flag success");
      } else {
        throw Exception("Failed for $workingDay");
      }
    } catch (e) {
      logger.e("❌ Error saving $workingDay: $e");
      rethrow;
    }
  }

  // ---- HELPERS ----

  String _formatTime(TimeOfDay t) {
    final hour = t.hour.toString().padLeft(2, '0');
    final min = t.minute.toString().padLeft(2, '0');
    return "$hour:$min";
  }

  String _mapDay(String day) {
    const map = {
      "Mon": "Monday",
      "Tue": "Tuesday",
      "Wed": "Wednesday",
      "Thu": "Thursday",
      "Fri": "Friday",
      "Sat": "Saturday",
      "Sun": "Sunday",
    };
    return map[day] ?? day;
  }
}
