import 'package:dio/dio.dart';
import 'api_client.dart';
import 'app_logger.dart';

class OwnerDetailsService   {
  OwnerDetailsService._internal();
  static final OwnerDetailsService _instance = OwnerDetailsService._internal();
  factory OwnerDetailsService() => _instance;

  final Dio _dio = ApiClient().dio;

  Future<Map<String, String>> getOwnerDetails({required String email}) async {
    final payload = {"EmailID": email};

    try {
      final resp = await _dio.post('/OwnerDetails', data: payload);

      logger.i('OwnerDetails raw response (status ${resp.statusCode}): ${resp.data}');

      if (!(resp.statusCode == 200 || resp.statusCode == 201)) {
        throw DioException(
            requestOptions: resp.requestOptions,
            response: resp,
            message: 'Unexpected status code ${resp.statusCode}');
      }

      final data = resp.data;

      // Helper to convert a Map-like object to Map<String, dynamic>
      Map<String, dynamic>? _toMap(dynamic d) {
        if (d == null) return null;
        if (d is Map<String, dynamic>) return d;
        if (d is Map) return Map<String, dynamic>.from(d);
        return null;
      }

      Map<String, dynamic>? map;
      if (data is List && data.isNotEmpty) {
        map = _toMap(data.first);
      } else {
        map = _toMap(data);
      }

      if (map == null) {
        throw Exception('OwnerDetails: unexpected response shape: $data');
      }

      // normalize keys (case variations)
      String _getStr(List<String> keys) {
        for (final k in keys) {
          if (map!.containsKey(k) && map[k] != null) {
            return map[k].toString();
          }
        }
        return '';
      }

      final normalized = <String, String>{
        'fullName': _getStr(['FullName', 'full_name', 'fullname', 'Name']),
        'address': _getStr(['Address', 'address']),
        'zipCode': _getStr(['ZipCode', 'zip', 'zipcode']),
        'mobileNo': _getStr(['MobileNo', 'mobile', 'phone']),
        'city': _getStr(['City', 'city']),
        'state': _getStr(['State', 'state']),
        'email': _getStr(['EmailID', 'Email', 'email']),
        'password': _getStr(['Password', 'password']),
        'gender': _getStr(['Gender', 'gender']),
        // ⭐ ADD THIS ⭐
        'OwnerID': _getStr(['OwnerID', 'ownerID', 'ownerId', 'OwnerId']),

        'Photo': _getStr(['Photo', 'photo', 'Image']),
      };


      return normalized;
    } on DioException catch (e) {
      logger.e('OwnerService DioException: ${e.message}  resp:${e.response?.data}');
      rethrow;
    } catch (e) {
      logger.e('OwnerService unexpected error: $e');
      rethrow;
    }
  }
}
