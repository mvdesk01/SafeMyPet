import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'api_client.dart';

class DoctorRegistrationService {
  DoctorRegistrationService._internal();
  static final DoctorRegistrationService _instance =
  DoctorRegistrationService._internal();
  factory DoctorRegistrationService() => _instance;

  final Dio _dio = ApiClient().dio;

  /// Register / Update Doctor
  /// Flag:
  /// "I" → New Registration
  /// "U" → Update Existing Doctor
  Future<List<dynamic>> registerDoctor({
    int? doctorId, // required only for update
    required String doctorName,
    required String mobileNo,
    required String phoneNo, // ✅ NEW PARAM
    required String email,
    required String gender, // M / F / O
    required String clinicAddress,
    required String zipCode,
    required String city,
    required String state,
    required String photo,
    required String experience, // send as string "2.5"
    required String password,
    required String latitude,
    required String longitude,
    required String devicetoken,
    String flag = "I",
  }) async {
    final payload = {
      if (flag == "U") "DoctorID": doctorId, // only for update
      "DoctorName": doctorName,
      "MobileNo": mobileNo.toString(),
      "PhoneNumber": phoneNo.toString(),
      "EmailID": email,
      "Gender": gender,
      "ClinicAddress": clinicAddress,
      "ZipCode": zipCode.toString(),
      "City": city,
      "State": state,
      "Photo": photo,
      "Experience": experience.toString(),
      "Password": password,
      "Latitude":latitude,
      "Longitude":longitude,
      "Flag": flag,
      "DeviceToken":devicetoken
    };

    try {
      final resp = await _dio.post(
        '/DoctorRegistration',
        data: jsonEncode(payload),
        options: Options(
          headers: {
            "Content-Type": "application/json; charset=UTF-8",
          },
          responseType: ResponseType.json,
        ),
      );

      if (resp.statusCode == 200 || resp.statusCode == 201) {
        if (resp.data is List) {
          return resp.data as List<dynamic>;
        } else {
          throw Exception("Unexpected response format: ${resp.data}");
        }
      } else {
        throw DioException(
          requestOptions: resp.requestOptions,
          response: resp,
          message: "Unexpected status code ${resp.statusCode}",
        );
      }
    } on DioException catch (e) {
      debugPrint("DOCTOR REG STATUS: ${e.response?.statusCode}");
      debugPrint("DOCTOR REG DATA: ${e.response?.data}");
      debugPrint("DOCTOR REG ERROR: ${e.message}");
      rethrow;
    }
  }

  /// 🔁 Update Doctor (Flag = "U")
  Future<List<dynamic>> updateDoctor({
    required int doctorId,
    required String doctorName,
    required String mobileNo,
    required String phoneNo,
    required String email,
    required String gender,
    required String clinicAddress,
    required String zipCode,
    required String city,
    required String state,
    required String photo,
    required String experience,
    required String password,
    required String latitude,
    required String longitude,
    required String devicetoken
  }) {
    return registerDoctor(
      doctorId: doctorId,
      doctorName: doctorName,
      mobileNo: mobileNo,
      phoneNo: phoneNo,
      email: email,
      gender: gender,
      clinicAddress: clinicAddress,
      zipCode: zipCode,
      city: city,
      state: state,
      photo: photo,
      experience: experience,
      password: password,
      latitude: latitude ,
      longitude: longitude,
      devicetoken: devicetoken,
      flag: "U",
    );
  }
}
