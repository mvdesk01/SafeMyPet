import 'dart:io';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'api_client.dart';

class OwnerRegistrationService {
  OwnerRegistrationService._internal();

  static final OwnerRegistrationService _instance =
      OwnerRegistrationService._internal();

  factory OwnerRegistrationService() => _instance;

  final Dio _dio = ApiClient().dio;

  String bytesToHex(List<int> bytes) {
    final StringBuffer buffer = StringBuffer();
    for (final b in bytes) {
      buffer.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString().toUpperCase(); // backend-friendly
  }

  /// Register or update owner
  /// Flag:
  /// "I" → Insert
  /// "U" → Update
  Future<dynamic> registerOwner({
    required String fullName,
    String? gender,
    required String address,
    required String zipCode,
    required String mobileNo,
    required String city,
    required String state,
    required String email,
    required String password,
    required String devicetoken,
    File? Photo,
    String flag = "I",
  }) async {
    try {
      final payload = {
        "FullName": fullName,
        "Address": address,
        "Gender": gender ?? "M",
        "ZipCode": zipCode,
        "MobileNo": mobileNo,
        "City": city,
        "State": state,
        "EmailID": email,
        "Password": password,
        "Flag": flag,
        "DeviceToken":devicetoken,

        // ✅ HEX IMAGE
        "Photo": Photo != null ? bytesToHex(Photo.readAsBytesSync()) : "",
      };

      final resp = await _dio.post(
        '/OwnerRegistration',
        data: jsonEncode(payload),
        options: Options(headers: {"Content-Type": "application/json"}),
      );

      if (resp.statusCode == 200 || resp.statusCode == 201) {
        return resp.data;
      }

      throw Exception("Unexpected response ${resp.statusCode}");
    } on DioException catch (e) {
      debugPrint("OWNER REG ERROR: ${e.response?.data}");
      rethrow;
    }
  }

  /// 🔁 Update owner (Flag = "U")
  Future<dynamic> updateOwner({
    required String fullName,
    String? gender,
    required String address,
    required String zipCode,
    required String mobileNo,
    required String city,
    required String state,
    required String email,
    required String password,
    required String devicetoken,
    File? Photo,
  }) {
    return registerOwner(
      fullName: fullName,
      gender: gender,
      address: address,
      zipCode: zipCode,
      mobileNo: mobileNo,
      city: city,
      state: state,
      email: email,
      password: password,
      Photo: Photo,
      devicetoken: devicetoken,
      // can be null
      flag: "U",
    );
  }
}
