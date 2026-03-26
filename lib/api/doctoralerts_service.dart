
import 'package:dio/dio.dart';
import 'api_client.dart';
import 'app_logger.dart';

class DoctorAlertService {
  final Dio _dio = ApiClient().dio;

  Future<List<AlertModel>> getdoctorAlerts({required String doctorID}) async {
    try {
      final response = await _dio.post(
        "/DoctorsAlert",
        data: {
          "doctorID": doctorID,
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
  final int ownerid;
  final int doctorid;

  AlertModel({
    required this.petName,
    required this.remark,
    required this.ownerid,
    required this.doctorid
  });

  factory AlertModel.fromJson(Map<String, dynamic> json) {
    return AlertModel(
      // ownerid:(json['OwnerID'] ?? ''),
      // doctorid:(json['DoctorID'] ?? ''),
      // petName: (json['PetName'] ?? '').toString(),
      // remark: (json['Remark'] ?? '').toString(),
      ownerid: int.tryParse(json["OwnerID"].toString()) ?? 0,
      doctorid: int.tryParse(json["DoctorID"].toString()) ?? 0,
      petName: json["PetName"]?.toString() ?? "",
      remark: json["Remark"]?.toString() ?? "",
    );
  }
}