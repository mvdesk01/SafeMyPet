import 'package:dio/dio.dart';
import 'package:pet_alert/api/app_logger.dart';
import 'package:pet_alert/service/log_file_manager.dart';

import 'api_client.dart';

class VaccineListService {///
  final Dio _dio = ApiClient().dio;

  Future<List<Map<String, dynamic>>> getVaccineList(int speciesId) async {
    try {
      final response = await _dio.post(
        "/VaccinationDetails",
        data: {"SpeciesCode": speciesId},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List data = response.data;
        logger.i("vaccinelist:${response.data}");
        LogFileManager.writeLog("vaccinelist ${response.statusCode}");
        return data.map((e) => e as Map<String, dynamic>).toList();

      } else {
        LogFileManager.writeLog("vaccinelist API error");
        throw Exception("Failed to load breeds");
      }
    } catch (e) {
      LogFileManager.writeLog("vaccinelist API error: $e");
      throw Exception("vaccinelist API error: $e");
    }
  }
}
