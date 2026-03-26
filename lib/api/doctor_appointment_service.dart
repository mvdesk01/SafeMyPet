
import 'package:dio/dio.dart';
import 'package:pet_alert/network/api_error_handler.dart';
import 'package:pet_alert/network/dio_client1.dart';
import 'package:pet_alert/service/log_file_manager.dart';

import 'app_logger.dart';

class DoctorAppointmentApi {

  final Dio _dio = DioClient.dio;

  Future<List<Map<String, dynamic>>> fetchSchedule (String doctorId, String Workingday) async {
    final payload = {
      "DoctorID": doctorId,
      "Workingday": Workingday
    };

    try {
    final Response response = await _dio.post(
      "/DoctorAppointmentSchedule",
      data: payload
    );

    logger.i("Doctor Appointment Schedule raw response (status: ${response.statusCode}) : ${response.data}");
    if(response.statusCode == 200 || response.statusCode == 201) {
      List<dynamic> rawList = response.data;
      List<Map<String, dynamic>> data = rawList.map((e) => e as Map<String, dynamic>).toList();

      return data;
    } else {
      throw Exception("Failed to fetch doctor appointment schedule");
    }
    // return data;
  } on DioException catch (e) {
  ApiErrorHandler.getMessage(e);
  rethrow;
  } catch (e){
  logger.e("Error while fetching doctor appointment schedule $e");
  LogFileManager.writeLog("Error while fetching doctor appointment schedule $e");
  rethrow;
  }
  }


  Future<List<Map<String, dynamic>>> fetchBookings (String doctorId, String fromDate, String toDate) async {
    List<Map<String, dynamic>> data = [];
    final payload = {
      "DoctorID": doctorId,
      "FromDate": fromDate,
      "ToDate":  toDate
    };

    try {
      final Response response = await _dio.post(
          "/DoctorAppointmentInfo",
          data: payload
      );

      logger.i("Doctor Appointment Fetch booking raw data (status ${response.statusCode}: ${response.data}");
      if(response.statusCode == 200 || response.statusCode == 201){
        List<dynamic> rawList = response.data;

        List<Map<String, dynamic>> data =
        rawList.map((e) => e as Map<String, dynamic>).toList();

        return data;
      } else {
        throw Exception("Failed to fetch doctor appointment bookings");
      }
      // return data;
    } on DioException catch (e) {
      ApiErrorHandler.getMessage(e);
      rethrow;
    } catch (e){
      logger.e("Error while fetching doctor appointment bookings $e");
      LogFileManager.writeLog("Error while fetching doctor appointment bookings $e");
      rethrow;
    }
  }

  }

