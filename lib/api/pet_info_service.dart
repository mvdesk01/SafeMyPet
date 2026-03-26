// lib/api/pet_list_service.dart
import 'package:dio/dio.dart';
import 'api_client.dart';
import 'app_logger.dart';

class PetListService {
  PetListService._internal();
  static final PetListService _instance = PetListService._internal();
  factory PetListService() => _instance;

  final Dio _dio = ApiClient().dio;

  Future<List<Map<String, dynamic>>> getPetsByOwnerID(int ownerID) async {
    final payload = {"OwnerID": ownerID};

    try {
      final response = await _dio.post("/PetInfo", data: payload);

      if (response.statusCode == 200 || response.statusCode == 201) {
        List<Map<String, dynamic>> pets = [];

        if (response.data is List) {
          pets = List<Map<String, dynamic>>.from(response.data);
        } else if (response.data is Map && response.data['data'] is List) {
          pets = List<Map<String, dynamic>>.from(response.data['data']);
        } else {
          throw Exception(
            "Unexpected response type: ${response.data.runtimeType}",
          );
        }

        // ✅ ALLOW STATUS: Y (Active) & L (Lost)
        final allowedStatuses = {"Y", "L"};

        final activePets = pets.where((pet) {
          final status = pet["Status"]?.toString().toUpperCase();
          return allowedStatuses.contains(status);
        }).toList();

        logger.i(
          "PetListService: total=${pets.length}, allowed=${activePets.length}",
        );

        return activePets;
      }

      throw Exception("Unexpected status code: ${response.statusCode}");
    } on DioException catch (e) {
      logger.e("PetListService DioException: ${e.response?.data ?? e.message}");
      rethrow;
    } catch (e) {
      logger.e("PetListService unknown error: $e");
      rethrow;
    }
  }

}
