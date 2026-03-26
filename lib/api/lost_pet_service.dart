// lib/api/lost_pet_service.dart
import 'package:dio/dio.dart';
import '../api/api_client.dart';
import '../api/app_logger.dart';

class LostPetService {
  LostPetService._internal();
  static final LostPetService _instance = LostPetService._internal();
  factory LostPetService() => _instance;

  final Dio _dio = ApiClient().dio;

  /// Report a lost pet.
  /// The API expects:
  /// {
  ///   "PetID":1,
  ///   "OwnerID":1,
  ///   "LostDateTime":"08/12/2025 15:30:45",
  ///   "Description":"I have lost my pet near my home"
  /// }
  ///
  /// Returns the parsed response map on success or a map with an 'error' key on failure.
  Future<Map<String, dynamic>> reportLostPet({
    required int petID,
    required int ownerID,
    required DateTime lostDateTime,
    required String description,
  }) async {
    // format DateTime as dd/MM/yyyy HH:mm:ss
    String _fmt(DateTime dt) {
      final dd = dt.day.toString().padLeft(2, '0');
      final MM = dt.month.toString().padLeft(2, '0');
      final yyyy = dt.year.toString();
      final HH = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      final ss = dt.second.toString().padLeft(2, '0');
      return '$dd/$MM/$yyyy $HH:$mm:$ss';
    }

    final payload = {
      "PetID": petID,
      "OwnerID": ownerID,
      "LostDateTime": _fmt(lostDateTime),
      "Description": description,
    };

    try {
      logger.i('LostPetService: POST /LostPet payload: $payload');
      final response = await _dio.post('/LostPet', data: payload);

      // inside LostPetService.reportLostPet after receiving `response`
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        // If it's already a Map
        if (data is Map<String, dynamic>) {
          logger.i('LostPetService success: $data');
          return Map<String, dynamic>.from(data);
        }

        // If it's a List and first item is a Map, return that first map
        if (data is List && data.isNotEmpty) {
          final first = data.first;
          if (first is Map<String, dynamic>) {
            logger.i('LostPetService success (list->first): $first');
            return Map<String, dynamic>.from(first);
          } else {
            // first element isn't a map — return its string form
            logger.w('LostPetService: list response but first element not a Map');
            return {"OutPutResult": first?.toString() ?? 'OK'};
          }
        }

        // If it's a plain string/number/other
        logger.w('LostPetService: unexpected response shape: ${data.runtimeType}');
        return {"OutPutResult": data?.toString() ?? 'OK'};
      }
      else {
        logger.e('LostPetService unexpected status: ${response.statusCode} ${response.statusMessage}');
        return {
          "error": "Unexpected status ${response.statusCode}",
          "statusCode": response.statusCode
        };
      }
    } on DioException catch (e) {
      logger.e('LostPetService DioException: ${e.response?.data ?? e.message}');
      return {
        "error": "Network error",
        "message": e.response?.data ?? e.message,
      };
    } catch (e, st) {
      logger.e('LostPetService unknown error: $e\n$st');
      return {
        "error": "Unknown error",
        "message": e.toString(),
      };
    }
  }
}
