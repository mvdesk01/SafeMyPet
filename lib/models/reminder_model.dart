import 'package:flutter/material.dart';

enum ReminderType {
  feeding,
  water,
  walking,
  medicine,
  healthCheck,
  custom,
}

enum RepeatType {
  once,
  daily,
  weekly,
  monthly,
  yearly,
}

class ReminderModel {
  final int id;
  final ReminderType type;
  final String title;
  final IconData icon;

  bool enabled;

  TimeOfDay time;
  TimeOfDay? secondTime;

  RepeatType repeatType;

  DateTime? startDate;

  List<int> weekDays;

  int repeatInterval;

  String medicineName;
  String notes;

  ReminderModel({
    required this.id,
    required this.type,
    required this.title,
    required this.icon,
    required this.time,
    this.secondTime,
    this.repeatType = RepeatType.daily,
    this.startDate,
    List<int>? weekDays,
    this.repeatInterval = 1,
    this.medicineName = "",
    this.notes = "",
    this.enabled = false,
  }) : weekDays = weekDays != null
      ? List<int>.from(weekDays)
      : <int>[];

  Map<String, dynamic> toJson() {
    return {
      "id": id,
      "enabled": enabled,
      "hour": time.hour,
      "minute": time.minute,
      "secondHour": secondTime?.hour,
      "secondMinute": secondTime?.minute,

      // Store enum as a String.
      "repeatType": repeatType.name,

      "startDate": startDate?.toIso8601String(),
      "weekDays": weekDays,
      "repeatInterval": repeatInterval,
      "medicineName": medicineName,
      "notes": notes,
    };
  }

  void fromJson(Map<String, dynamic> json) {
    enabled = json["enabled"] ?? false;

    time = TimeOfDay(
      hour: json["hour"] ?? 8,
      minute: json["minute"] ?? 0,
    );

    if (json["secondHour"] != null &&
        json["secondMinute"] != null) {
      secondTime = TimeOfDay(
        hour: json["secondHour"],
        minute: json["secondMinute"],
      );
    } else {
      secondTime = null;
    }

    // Supports both old values such as "Daily"
    // and new values such as "daily".
    final storedRepeatType = json["repeatType"];

    if (storedRepeatType is String) {
      repeatType = RepeatType.values.firstWhere(
            (e) => e.name == storedRepeatType.toLowerCase(),
        orElse: () => RepeatType.daily,
      );
    } else {
      repeatType = RepeatType.daily;
    }

    if (json["startDate"] != null) {
      startDate = DateTime.parse(json["startDate"]);
    } else {
      startDate = null;
    }

    weekDays = List<int>.from(
      json["weekDays"] ?? [],
    );

    repeatInterval = json["repeatInterval"] ?? 1;

    medicineName = json["medicineName"] ?? "";

    notes = json["notes"] ?? "";
  }

  String get apiReminderType {

    switch (type) {

      case ReminderType.feeding:
        return "Feeding";

      case ReminderType.water:
        return "Water";

      case ReminderType.walking:
        return "Walking";

      case ReminderType.medicine:
        return "Medicine";

      case ReminderType.healthCheck:
        return "Health Check";

      case ReminderType.custom:
        return "Custom";
    }
  }

  String get apiReminderFrequency {

    switch (repeatType) {

      case RepeatType.once:
        return "Once";

      case RepeatType.daily:
        return "Daily";

      case RepeatType.weekly:
        return "Weekly";

      case RepeatType.monthly:
        return "Monthly";

      case RepeatType.yearly:
        return "Yearly";
    }
  }

  String get apiReminderTime {

    return "${time.hour.toString().padLeft(2, '0')}:"
        "${time.minute.toString().padLeft(2, '0')}";
  }

  String get apiReminderDate {

    if (startDate == null) {
      return "";
    }

    return "${startDate!.year.toString().padLeft(4, '0')}-"
        "${startDate!.month.toString().padLeft(2, '0')}-"
        "${startDate!.day.toString().padLeft(2, '0')}";
  }

  String get apiReminderDays {

    if (weekDays.isEmpty) {
      return "";
    }

    const days = [
      "Mon",
      "Tue",
      "Wed",
      "Thu",
      "Fri",
      "Sat",
      "Sun",
    ];

    return weekDays
        .where((day) => day >= 1 && day <= 7)
        .map((day) => days[day - 1])
        .join(",");
  }
}