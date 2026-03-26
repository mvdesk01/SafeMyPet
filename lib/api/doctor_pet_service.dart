import 'package:dio/dio.dart';
///
class DoctorPetService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: "https://m-techinnovations.co.in/AnimalTagAPI/API/",
      headers: {"Content-Type": "application/json"},
    ),
  );

  Future<List<Map<String, dynamic>>> getDoctorPets({
    required int doctorId,
    required int ownerId,
  }) async {
    try {
      final response = await _dio.post(
        "/DoctorPetInfo",
        data: {
          "DoctorID": doctorId,
          "OwnerID": ownerId,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return List<Map<String, dynamic>>.from(response.data);
      } else {
        throw Exception("Unexpected response");
      }
    } catch (e) {
      rethrow;
    }
  }
}
