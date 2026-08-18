import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../models/reminder_model.dart';

class ReminderStorage {
  static const String key = "pet_reminders";

  static Future<void> save( List<ReminderModel> reminders,) async {

    final pref = await SharedPreferences.getInstance();

    final data = reminders
        .map((e) => jsonEncode(e.toJson()))
        .toList();

    await pref.setStringList(key, data);
  }

  static Future<List<Map<String, dynamic>>> load() async {

    final pref = await SharedPreferences.getInstance();

    final list = pref.getStringList(key) ?? [];

    return list
        .map((e) => jsonDecode(e))
        .cast<Map<String, dynamic>>()
        .toList();
  }

}