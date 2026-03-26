import 'package:dio/dio.dart';
import 'api_client.dart';
import 'app_logger.dart';

class DoctorSearchService {
  DoctorSearchService._internal();
  static final DoctorSearchService _instance =
  DoctorSearchService._internal();
  factory DoctorSearchService() => _instance;

  final Dio _dio = ApiClient().dio;

  Future<List<Map<String, String>>> searchDoctors({
    required String searchBy,
    CancelToken? cancelToken,   // ✅ passed from UI
  }) async {
    final payload = {
      "SearchBy": searchBy,
    };

    try {
      final resp = await _dio.post(
        '/DoctorSearch',
        data: payload,
        cancelToken: cancelToken,   // ✅ use it here
      );

      logger.i(
          'DoctorSearch raw response (status ${resp.statusCode}): ${resp.data}');

      if (!(resp.statusCode == 200 || resp.statusCode == 201)) {
        throw DioException(
          requestOptions: resp.requestOptions,
          response: resp,
          message: 'Unexpected status code ${resp.statusCode}',
        );
      }

      final data = resp.data;

      if (data == null || data is! List) {
        throw Exception(
            'DoctorSearch: unexpected response shape: $data');
      }

      String _getStr(Map map, List<String> keys) {
        for (final k in keys) {
          if (map.containsKey(k) && map[k] != null) {
            return map[k].toString();
          }
        }
        return '';
      }

      return data.whereType<Map>().map<Map<String, String>>((item) {
        return {
          'doctorId': _getStr(item, ['DoctorID', 'doctorId']),
          'doctorName': _getStr(item, ['DoctorName', 'name']),
          'gender': _getStr(item, ['Gender']),
          'mobileNo': _getStr(item, ['MobileNo', 'mobile']),
          'email': _getStr(item, ['EmailID', 'email']),
          'phonenumber': _getStr(item, ['PhoneNumber', 'phoneNumber']),
          'clinicAddress': _getStr(item, ['ClinicAddress', 'address']),
          'zipCode': _getStr(item, ['ZipCode', 'zip']),
          'city': _getStr(item, ['City']),
          'state': _getStr(item, ['State']),
          'experience': _getStr(item, ['Experience']),
          'latitude': _getStr(item, ['Latitude', 'latitude']),
          'longitude': _getStr(item, ['Longitude', 'longitude']),
          'photo': _getStr(item, ['Photo', 'photo']),
        };
      }).toList();

    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        logger.i("DoctorSearch cancelled");
        rethrow;   // ✅ do NOT return []
      }

      logger.e(
          'DoctorSearch DioException: ${e.message}  resp:${e.response?.data}');
      rethrow;

    } catch (e) {
      logger.e('DoctorSearch unexpected error: $e');
      rethrow;
    }
  }
}