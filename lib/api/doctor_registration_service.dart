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
  /// "I" → Insert
  /// "U" → Update
  Future<List<dynamic>> registerDoctor({
    int? doctorId,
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
    required String devicetoken,

    /// NEW FIELDS
    required String registrationNo,
    String licence = "",

    String flag = "I",
  }) async {
    final payload = {
      if (flag == "U") "DoctorID": doctorId,

      "DoctorName": doctorName,
      "MobileNo": mobileNo,
      "PhoneNumber": phoneNo,
      "EmailID": email,
      "Gender": gender,
      "ClinicAddress": clinicAddress,
      "ZipCode": zipCode,
      "City": city,
      "State": state,
      "Photo": photo,
      "Experience": experience,
      "Password": password,
      "Latitude": latitude,
      "Longitude": longitude,
      "Flag": flag,
      "DeviceToken": devicetoken,

      /// NEW
      "RegistrationNo": registrationNo,

      /// Insert → send image
      /// Update → send ""
      //"Licence": flag == "U" ? "" : licence,
      "Licence": licence,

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

  /// UPDATE DOCTOR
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
    required String devicetoken,

    String registrationNo = "",
    String licence = "",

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
      latitude: latitude,
      longitude: longitude,
      devicetoken: devicetoken,

      /// NEW
      registrationNo: registrationNo,

      /// Don't update licence
      licence: "",

      flag: "U",
    );
  }
}