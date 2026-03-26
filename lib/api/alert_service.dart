import 'package:dio/dio.dart';
import 'api_client.dart';
import 'app_logger.dart';

class AlertService {
  final Dio _dio = ApiClient().dio;

  Future<List<AlertModel>> getAlerts({required String ownerID}) async {
    try {
      final response = await _dio.post(
        "/ALert",
        data: {
          "ownerID": ownerID,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List list = response.data;

        return list
            .map((e) => AlertModel.fromJson(e))
            .toList();
      } else {
        throw Exception("Failed to load alerts");
      }
    } catch (e) {
      logger.e("Alert API error: $e");
      rethrow;
    }
  }
}
// class AlertModel {
//   final int ownerId;
//   final String petName;
//   final String remark;
//
//   AlertModel({
//     required this.ownerId,
//     required this.petName,
//     required this.remark,
//   });
//
//   factory AlertModel.fromJson(Map<String, dynamic> json) {
//     return AlertModel(
//       ownerId: int.tryParse(json["OwnerID"].toString()) ?? 0,
//       petName: json["PetName"]?.toString() ?? "",
//       remark: json["Remark"]?.toString() ?? "",
//     );
//   }
// }
class AlertModel {
  final String petName;
  final String remark;

  AlertModel({
    required this.petName,
    required this.remark,
  });

  factory AlertModel.fromJson(Map<String, dynamic> json) {
    return AlertModel(
      petName: (json['PetName'] ?? '').toString(),
      remark: (json['Remark'] ?? '').toString(),
    );
  }
}

