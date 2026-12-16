import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzData;
import 'package:timezone/timezone.dart' as tz;

import '../../models/reminder_model.dart';

enum ReminderPermissionStatus {
  granted,
  notificationDenied,
  exactAlarmDenied,
}

class NotificationService {

  static final NotificationService instance = NotificationService._();

  NotificationService._();

  final FlutterLocalNotificationsPlugin notifications = FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    debugPrint("========== NotificationService.initialize ==========");

    const android = AndroidInitializationSettings('@mipmap/logo');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const settings = InitializationSettings(
      android: android,
      iOS: ios,
    );

    await notifications.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) {
        debugPrint("Notification tapped");
        debugPrint("Payload : ${response.payload}");
      },
    );

    debugPrint("Plugin initialized");

    await _configureTimezone();

    debugPrint("Timezone initialized");

    await _requestPermission();

    debugPrint("Permissions requested");

    debugPrint("====================================================");
  }

  Future<void> scheduleReminder(ReminderModel reminder,) async {

    print('--------------------------------');
    print('Scheduling Reminder');
    print('ID : ${reminder.id}');
    print('Title : ${reminder.title}');
    print('Enabled : ${reminder.enabled}');
    print('Repeat : ${reminder.repeatType}');
    print('Time : ${reminder.time}');
    print('--------------------------------');

    await cancelReminder(reminder.id);

    if (!reminder.enabled) {
      print('Reminder disabled. Nothing scheduled.');
      return;
    }

    final android = notifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    final exactAlarmAllowed = await android?.canScheduleExactNotifications();

    print(
      'Exact alarm permission at schedule time: '
          '$exactAlarmAllowed',
    );

    if (exactAlarmAllowed == false) {
      print('ERROR: Exact alarms are not permitted.');

      throw Exception(
        'Exact alarm permission is required.',
      );
    }

    switch (reminder.repeatType) {

      case RepeatType.daily:
        print('Scheduling DAILY reminder');
        await _scheduleDaily(reminder);
        break;

      case RepeatType.weekly:
        print('Scheduling WEEKLY reminder');
        await _scheduleWeekly(reminder);
        break;

      case RepeatType.monthly:
        print('Scheduling MONTHLY reminder');
        await _scheduleMonthly(reminder);
        break;

      case RepeatType.yearly:
        print('Scheduling YEARLY reminder');
        await _scheduleYearly(reminder);
        break;

      case RepeatType.once:
        print('Scheduling ONCE reminder');
        await _scheduleOnce(reminder);
        break;
    }

    print('Reminder scheduling finished');
  }

  Future<void> _scheduleDaily(ReminderModel reminder,) async {

    final firstSchedule = _nextInstance(reminder.time);

    print('========== DAILY SCHEDULE ==========');
    print('Reminder ID: ${reminder.id}');
    print('Reminder: ${reminder.title}');
    print('Current time: ${tz.TZDateTime.now(tz.local)}');
    print('Requested time: ${reminder.time}');
    print('Scheduled time: $firstSchedule');
    print('Timezone: ${tz.local}');
    print('====================================');

    await notifications.zonedSchedule(
      reminder.id,
      reminder.title,
      "It's time for ${reminder.title.toLowerCase()}",
      firstSchedule,
      _notificationDetails(),
      androidScheduleMode:
      AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents:
      DateTimeComponents.time,
    );

    print(
      'First daily notification scheduled successfully. '
          'ID=${reminder.id}',
    );

    if (reminder.secondTime != null) {

      final secondSchedule =
      _nextInstance(reminder.secondTime!);

      print(
        'Second notification scheduled at: '
            '$secondSchedule',
      );

      await notifications.zonedSchedule(
        reminder.id + 1000,
        reminder.title,
        "It's time for ${reminder.title.toLowerCase()}",
        secondSchedule,
        _notificationDetails(),
        androidScheduleMode:
        AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents:
        DateTimeComponents.time,
      );

      print(
        'Second daily notification scheduled successfully.',
      );
    }
  }

  Future<void> _scheduleWeekly(ReminderModel reminder,) async {

    if (reminder.weekDays.isEmpty) {
      print('No weekdays selected.');
      return;
    }

    print('========== WEEKLY SCHEDULE ==========');
    print('Reminder ID: ${reminder.id}');
    print('Reminder: ${reminder.title}');
    print('Selected days: ${reminder.weekDays}');
    print('Time: ${reminder.time}');
    print('Timezone: ${tz.local}');
    print('=====================================');

    for (final day in reminder.weekDays) {

      final scheduledDate = _nextWeeklyInstance(
        reminder.time,
        day,
      );

      final notificationId =
      _weeklyNotificationId(reminder.id, day);

      print(
        'Scheduling weekday $day '
            'with notification ID $notificationId '
            'at $scheduledDate',
      );

      await notifications.zonedSchedule(
        notificationId,
        reminder.title,
        _body(reminder),
        scheduledDate,
        _notificationDetails(),
        androidScheduleMode:
        AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents:
        DateTimeComponents.dayOfWeekAndTime,
      );
    }

    await printPendingNotifications();

    print('Weekly scheduling completed.');
  }

  Future<void> _scheduleMonthly(
      ReminderModel reminder,
      ) async {

    if (reminder.startDate == null) {
      print('Monthly reminder requires a start date.');
      return;
    }

    final now = tz.TZDateTime.now(tz.local);

    var scheduled = _monthlyDate(
      reminder.startDate!,
      reminder.time,
    );

    // If this month's date/time has already passed,
    // schedule the next month.
    if (!scheduled.isAfter(now)) {
      scheduled = _nextMonthlyInstance(
        scheduled,
        reminder.repeatInterval,
      );
    }

    print('========== MONTHLY SCHEDULE ==========');
    print('Reminder ID: ${reminder.id}');
    print('Reminder: ${reminder.title}');
    print('Start date: ${reminder.startDate}');
    print('Day of month: ${reminder.startDate!.day}');
    print('Time: ${reminder.time}');
    print('Current time: $now');
    print('Scheduled time: $scheduled');
    print('Repeat interval: ${reminder.repeatInterval} month(s)');
    print('Timezone: ${tz.local}');
    print('======================================');

    await notifications.zonedSchedule(
      reminder.id,
      reminder.title,
      _body(reminder),
      scheduled,
      _notificationDetails(),

      androidScheduleMode:
      AndroidScheduleMode.exactAllowWhileIdle,

      matchDateTimeComponents:
      DateTimeComponents.dayOfMonthAndTime,
    );

    print(
      'Monthly notification scheduled successfully. '
          'ID=${reminder.id}',
    );

    await printPendingNotifications();
  }

  Future<void> _scheduleYearly(
      ReminderModel reminder,
      ) async {

    if (reminder.startDate == null) {
      print('Yearly reminder requires a start date.');
      return;
    }

    final now = tz.TZDateTime.now(tz.local);

    print('========== YEARLY SCHEDULE ==========');
    print('Reminder ID: ${reminder.id}');
    print('Reminder: ${reminder.title}');
    print('Start date: ${reminder.startDate}');
    print('Time: ${reminder.time}');
    print('Current time: $now');
    print('Timezone: ${tz.local}');
    print('=====================================');

    const yearsToSchedule = 5;

    for (int i = 0; i < yearsToSchedule; i++) {

      final year = now.year + i;

      var scheduled = _yearlyDate(
        year,
        reminder.startDate!,
        reminder.time,
      );

      // If this year's occurrence has already passed,
      // don't schedule it.
      if (!scheduled.isAfter(now)) {
        continue;
      }

      final notificationId =
      _yearlyNotificationId(reminder.id, i);

      print(
        'Scheduling yearly occurrence '
            '${i + 1}: $scheduled '
            'ID: $notificationId',
      );

      await notifications.zonedSchedule(
        notificationId,
        reminder.title,
        _body(reminder),
        scheduled,
        _notificationDetails(),
        androidScheduleMode:
        AndroidScheduleMode.exactAllowWhileIdle,
      );
    }

    await printPendingNotifications();

    print('Yearly scheduling completed.');
  }

  Future<void> _scheduleOnce(
      ReminderModel reminder,
      ) async {

    if (reminder.startDate == null) {
      print('Once reminder requires a start date.');
      return;
    }

    final now = tz.TZDateTime.now(tz.local);

    final scheduled = tz.TZDateTime(
      tz.local,
      reminder.startDate!.year,
      reminder.startDate!.month,
      reminder.startDate!.day,
      reminder.time.hour,
      reminder.time.minute,
    );

    print('========== ONCE SCHEDULE ==========');
    print('Reminder ID: ${reminder.id}');
    print('Reminder: ${reminder.title}');
    print('Start date: ${reminder.startDate}');
    print('Time: ${reminder.time}');
    print('Current time: $now');
    print('Scheduled time: $scheduled');
    print('Timezone: ${tz.local}');
    print('===================================');

    if (!scheduled.isAfter(now)) {
      print(
        'Once reminder date/time is in the past. '
            'Nothing scheduled.',
      );
      return;
    }

    await notifications.zonedSchedule(
      reminder.id,
      reminder.title,
      _body(reminder),
      scheduled,
      _notificationDetails(),
      androidScheduleMode:
      AndroidScheduleMode.exactAllowWhileIdle,
    );

    print(
      'Once notification scheduled successfully. '
          'ID=${reminder.id}',
    );

    await printPendingNotifications();
  }

  tz.TZDateTime _monthlyDate(
      DateTime date,
      TimeOfDay time,
      ) {

    // Find the last day of the selected month.
    final lastDayOfMonth = DateTime(
      date.year,
      date.month + 1,
      0,
    ).day;

    // Protect against dates like 31st.
    final day = date.day > lastDayOfMonth
        ? lastDayOfMonth
        : date.day;

    return tz.TZDateTime(
      tz.local,
      date.year,
      date.month,
      day,
      time.hour,
      time.minute,
    );
  }

  tz.TZDateTime _nextMonthlyInstance(
      tz.TZDateTime current,
      int interval,
      ) {

    final monthsToAdd =
    interval < 1 ? 1 : interval;

    final targetMonth = DateTime(
      current.year,
      current.month + monthsToAdd,
      1,
    );

    final lastDayOfTargetMonth = DateTime(
      targetMonth.year,
      targetMonth.month + 1,
      0,
    ).day;

    final day = current.day > lastDayOfTargetMonth
        ? lastDayOfTargetMonth
        : current.day;

    return tz.TZDateTime(
      tz.local,
      targetMonth.year,
      targetMonth.month,
      day,
      current.hour,
      current.minute,
    );
  }

  tz.TZDateTime _nextWeeklyInstance(
      TimeOfDay time,
      int weekday,
      ) {
    final now = tz.TZDateTime.now(tz.local);

    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );

    while (scheduled.weekday != weekday ||
        !scheduled.isAfter(now)) {

      scheduled = scheduled.add(
        const Duration(days: 1),
      );
    }

    return scheduled;
  }

  int _weeklyNotificationId(
      int reminderId,
      int weekday,
      ) {
    return (reminderId * 10) + weekday;
  }

  tz.TZDateTime _yearlyDate(
      int year,
      DateTime originalDate,
      TimeOfDay time,
      ) {

    int day = originalDate.day;

    // Handle February 29.
    final lastDayOfMonth = DateTime(
      year,
      originalDate.month + 1,
      0,
    ).day;

    if (day > lastDayOfMonth) {
      day = lastDayOfMonth;
    }

    return tz.TZDateTime(
      tz.local,
      year,
      originalDate.month,
      day,
      time.hour,
      time.minute,
    );
  }

  int _yearlyNotificationId(
      int reminderId,
      int occurrence,
      ) {
    return (reminderId * 100) + 50 + occurrence;
  }

  Future<void> printPendingNotifications() async {
    final pending = await notifications.pendingNotificationRequests();

    debugPrint("Pending notifications: ${pending.length}");

    for (final item in pending) {
      debugPrint("${item.id} -> ${item.title}");
    }
  }

  Future<void> scheduleAll(List<ReminderModel> reminders,) async {
    for (final reminder in reminders) {
      await scheduleReminder(reminder);
    }
  }

  Future<void> cancelReminder(int id) async {

    // Daily
    await notifications.cancel(id);

    // Second daily reminder
    await notifications.cancel(id + 1000);

    // Weekly
    for (int day = 1; day <= 7; day++) {

      await notifications.cancel(
        _weeklyNotificationId(id, day),
      );
    }

    // Yearly
    for (int occurrence = 0; occurrence < 5; occurrence++) {

      await notifications.cancel(
        _yearlyNotificationId(id, occurrence),
      );
    }
  }

  NotificationDetails _notificationDetails() {
    return const NotificationDetails(

      android: AndroidNotificationDetails(

        "pet_reminders",

        "Pet Reminders",

        channelDescription:
        "Daily pet care reminders",

        importance: Importance.max,

        priority: Priority.high,

      ),

      iOS: DarwinNotificationDetails(),

    );
  }

  tz.TZDateTime _nextInstance(TimeOfDay time) {
    final now = tz.TZDateTime.now(tz.local);

    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );

    final difference = scheduled.difference(now);

    // If selected time is already passed
    // OR is too close to current time,
    // schedule it for tomorrow.
    if (!scheduled.isAfter(now) ||
        difference < const Duration(minutes: 1)) {
      scheduled = scheduled.add(
        const Duration(days: 1),
      );
    }

    debugPrint("Current time   : $now");
    debugPrint("Requested time : $time");
    debugPrint("Difference     : $difference");
    debugPrint("Final schedule : $scheduled");

    return scheduled;
  }

  String _body(ReminderModel reminder) {

    switch (reminder.type) {

      case ReminderType.feeding:
        return "Time to feed your pet.";

      case ReminderType.water:
        return "Time to refill your pet's water.";

      case ReminderType.walking:
        return "It's time for a walk.";

      case ReminderType.medicine:
        return reminder.medicineName.isEmpty
            ? "Medicine reminder."
            : "Give ${reminder.medicineName}.";

      case ReminderType.healthCheck:
        return "Time for your pet's health check.";

      case ReminderType.custom:
        return reminder.notes.isEmpty
            ? "You have a pet reminder."
            : reminder.notes;
    }
  }

  Future<void> _configureTimezone() async {
    debugPrint("Configuring timezone...");

    tzData.initializeTimeZones();

    final timezone = await FlutterTimezone.getLocalTimezone();

    debugPrint("Device timezone : $timezone");

    String timezoneName = timezone;

    // Android may return the old alias.
    // timezone package uses Asia/Kolkata.
    if (timezone == "Asia/Calcutta") {
      timezoneName = "Asia/Kolkata";
    }

    debugPrint("Using timezone : $timezoneName");

    try {
      final location = tz.getLocation(timezoneName);

      tz.setLocalLocation(location);

      debugPrint(
        "Timezone configured successfully: ${tz.local}",
      );

    } catch (e) {

      debugPrint(
        "Failed to configure timezone: $e",
      );

      // Safe fallback for India.
      tz.setLocalLocation(
        tz.getLocation("Asia/Kolkata"),
      );

      debugPrint(
        "Fallback timezone configured: ${tz.local}",
      );
    }
  }

  Future<void> _requestPermission() async {
    print('========== Notification permissions ==========');

    final android = notifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    final notificationGranted =
    await android?.requestNotificationsPermission();

    print('Android notification permission: $notificationGranted');

    final exactAlarmAllowed = await android?.canScheduleExactNotifications();

    print('Exact alarm permission before request: ' '$exactAlarmAllowed',);

    if (exactAlarmAllowed != true) {
      print('Requesting exact alarm permission...');

      final result = await android?.requestExactAlarmsPermission();

      print('Exact alarm permission request result: $result',);
    }

    final exactAlarmAllowedAfterRequest = await android?.canScheduleExactNotifications();

    print('Exact alarm permission after request: ' '$exactAlarmAllowedAfterRequest',);

    final ios = notifications
        .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();

    final iosGranted = await ios?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );

    print('iOS notification permission: $iosGranted');

    print('==============================================');
  }

  Future<void> requestReminderPermission() async {
    debugPrint(
      '========== REQUEST REMINDER PERMISSION ==========',
    );

    if (Platform.isIOS) {
      final ios = notifications
          .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();

      if (ios == null) {
        debugPrint('iOS notification plugin unavailable.');
        return;
      }

      final result = await ios.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );

      debugPrint(
        'iOS notification permission result: $result',
      );

      return;
    }

    if (Platform.isAndroid) {
      final android = notifications
          .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

      final notificationGranted =
      await android?.requestNotificationsPermission();

      debugPrint(
        'Android notification permission: $notificationGranted',
      );

      final exactAlarmAllowed =
      await android?.canScheduleExactNotifications();

      debugPrint(
        'Android exact alarm before request: '
            '$exactAlarmAllowed',
      );

      if (exactAlarmAllowed != true) {
        final result =
        await android?.requestExactAlarmsPermission();

        debugPrint(
          'Android exact alarm request result: $result',
        );
      }
    }

    debugPrint(
      '================================================',
    );
  }

  Future<bool> ensureReminderPermissions() async {
    debugPrint(
      '========== ENSURE REMINDER PERMISSIONS ==========',
    );

    // ============================================================
    // iOS
    // ============================================================

    if (Platform.isIOS) {
      final ios = notifications
          .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();

      if (ios == null) {
        return false;
      }

      var settings = await ios.checkPermissions();

      debugPrint(
        'iOS notifications enabled: ${settings?.isEnabled}',
      );

      debugPrint(
        'iOS alerts enabled: ${settings?.isAlertEnabled}',
      );

      debugPrint(
        'iOS sounds enabled: ${settings?.isSoundEnabled}',
      );

      if (settings?.isEnabled != true) {
        debugPrint(
          'iOS notifications not enabled. Requesting...',
        );

        await ios.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );

        // Check again AFTER requesting.
        settings = await ios.checkPermissions();
      }

      final granted = settings?.isEnabled == true;

      debugPrint(
        'FINAL iOS notification permission: $granted',
      );

      return granted;
    }

    // ============================================================
    // Android
    // ============================================================

    if (Platform.isAndroid) {
      final android = notifications
          .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

      if (android == null) {
        return false;
      }

      var notificationGranted =
      await android.areNotificationsEnabled();

      debugPrint(
        'Android notifications enabled: '
            '$notificationGranted',
      );

      if (notificationGranted != true) {
        notificationGranted =
            await android.requestNotificationsPermission() ??
                false;
      }

      if (notificationGranted != true) {
        debugPrint(
          'Android notification permission denied.',
        );

        return false;
      }

      var exactAlarmAllowed =
      await android.canScheduleExactNotifications();

      debugPrint(
        'Android exact alarm allowed: '
            '$exactAlarmAllowed',
      );

      if (exactAlarmAllowed != true) {
        await android.requestExactAlarmsPermission();

        exactAlarmAllowed =
        await android.canScheduleExactNotifications();
      }

      final granted =
          notificationGranted == true &&
              exactAlarmAllowed == true;

      debugPrint(
        'FINAL Android reminder permission: $granted',
      );

      return granted;
    }

    return false;
  }

  Future<ReminderPermissionStatus> checkReminderPermissions() async {
    // iOS
    final ios = notifications
        .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();

    if (ios != null) {
      final settings = await ios.checkPermissions();

      if (settings?.isEnabled != true) {
        return ReminderPermissionStatus.notificationDenied;
      }

      return ReminderPermissionStatus.granted;
    }

    // Android
    final android = notifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (android != null) {
      final notificationGranted =
      await android.areNotificationsEnabled();

      if (notificationGranted != true) {
        return ReminderPermissionStatus.notificationDenied;
      }

      final exactAlarmAllowed =
      await android.canScheduleExactNotifications();

      if (exactAlarmAllowed != true) {
        return ReminderPermissionStatus.exactAlarmDenied;
      }

      return ReminderPermissionStatus.granted;
    }

    return ReminderPermissionStatus.notificationDenied;
  }
}