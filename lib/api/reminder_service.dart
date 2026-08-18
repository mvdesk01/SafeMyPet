import 'dart:convert';

import 'package:http/http.dart' as http;

class PetReminderApi {

  static const String _baseUrl =
      "https://m-techinnovations.co.in/AnimalTagAPI/API";

  /// Save / create reminder
  static Future<bool> saveReminder({
    required int petId,
    required String reminderType,
    required String reminderFrequency,
    required String reminderDays,
    required String reminderDate,
    required String reminderTime,
    required String entryBy,
  }) async {

    final url = Uri.parse(
      "$_baseUrl/PetReminders",
    );

    final body = {
      "PetID": petId,
      "ReminderType": reminderType,
      "ReminderFrequency": reminderFrequency,
      "ReminderDays": reminderDays,
      "ReminderDate": reminderDate,
      "ReminderTime": reminderTime,
      "Status": "Y",
      "EntryBy": entryBy,
      "Flag": "I",
    };

    print("========== SAVE REMINDER API ==========");
    print("URL: $url");
    print("Request: ${jsonEncode(body)}");

    try {

      final response = await http.post(
        url,
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode(body),
      );

      print("Status Code: ${response.statusCode}");
      print("Response: ${response.body}");
      print("=======================================");

      if (response.statusCode == 200) {

        final data = jsonDecode(response.body);

        return data["OutPutResult"] ==
            "Reminder set successfully";
      }

      return false;

    } catch (e, stackTrace) {

      print("Pet reminder API error: $e");
      print(stackTrace);

      return false;
    }
  }


  /// Get reminder information
  static Future<Map<String, dynamic>?> getReminder({
    required int petId,
    required String reminderType,
  }) async {

    final url = Uri.parse(
      "$_baseUrl/PetRemindersInfo",
    );

    final body = {
      "PetID": petId.toString(),
      "ReminderType": reminderType,
    };

    print("========== GET REMINDER API ==========");
    print("URL: $url");
    print("Request: ${jsonEncode(body)}");

    try {

      final response = await http.post(
        url,
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode(body),
      );

      print("Status Code: ${response.statusCode}");
      print("Response: ${response.body}");
      print("=====================================");

      if (response.statusCode != 200) {
        return null;
      }

      final data = jsonDecode(response.body);

      if (data is Map<String, dynamic>) {
        return data;
      }

      return null;

    } catch (e, stackTrace) {

      print("Get reminder API error: $e");
      print(stackTrace);

      return null;
    }
  }
}