import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../core/service/notification_service.dart';
import '../core/storage/reminder_storage.dart';
import '../models/reminder_model.dart';
import '../theme_notifier.dart';

class PetReminderScreen extends StatefulWidget {
  const PetReminderScreen({super.key});

  @override
  State<PetReminderScreen> createState() => _PetReminderScreenState();
}

class _PetReminderScreenState extends State<PetReminderScreen> {
  final List<String> days = const [
    "Mon",
    "Tue",
    "Wed",
    "Thu",
    "Fri",
    "Sat",
    "Sun",
  ];

  final List<ReminderModel> reminders = [
    ReminderModel(
      id: 1,
      type: ReminderType.feeding,
      title: "Feeding Reminder",
      icon: Icons.restaurant,
      enabled: true,
      time: const TimeOfDay(hour: 8, minute: 0),
    ),
    ReminderModel(
      id: 2,
      type: ReminderType.water,
      title: "Water Reminder",
      icon: Icons.water_drop,
      enabled: false,
      time: const TimeOfDay(hour: 11, minute: 0),
    ),
    ReminderModel(
      id: 3,
      type: ReminderType.walking,
      title: "Walking Reminder",
      icon: Icons.directions_walk,
      enabled: false,
      time: const TimeOfDay(hour: 18, minute: 30),
    ),
    ReminderModel(
      id: 4,
      type: ReminderType.medicine,
      title: "Medicine Reminder",
      icon: Icons.medication,
      enabled: false,
      time: const TimeOfDay(hour: 21, minute: 0),
    ),
    ReminderModel(
      id: 5,
      type: ReminderType.healthCheck,
      title: "Health Check",
      icon: Icons.monitor_heart,
      enabled: false,
      time: const TimeOfDay(hour: 10, minute: 0),
    ),
  ];

  late final FlutterLocalNotificationsPlugin notifications;

  @override
  void initState() {
    super.initState();
    notifications = FlutterLocalNotificationsPlugin();
    _loadReminderSettings();
  }

  Future<void> _loadReminderSettings() async {
    final local = await ReminderStorage.load();
    if (local.isEmpty) return;

    for (final json in local) {
      final index = reminders.indexWhere((e) => e.id == json["id"]);
      if (index != -1) {
        reminders[index].fromJson(json);
      }
    }
    setState(() {});
  }

  Future<void> _saveReminder(
      ReminderModel reminder,
      ) async {
    try {
      // ==========================================================
      // REMINDER ENABLED
      // ==========================================================

      if (reminder.enabled) {
        final permissionGranted = await _ensureReminderPermission();

        if (!permissionGranted) {
          debugPrint(
            'Reminder NOT saved because permission is denied.',
          );

          return;
        }
      }

      // ==========================================================
      // SAVE
      // ==========================================================

      await ReminderStorage.save(reminders);

      // ==========================================================
      // SCHEDULE / CANCEL
      // ==========================================================

      if (reminder.enabled) {
        await NotificationService.instance
            .scheduleReminder(reminder);
      } else {
        await NotificationService.instance
            .cancelReminder(reminder.id);
      }

      // ==========================================================
      // SUCCESS
      // ==========================================================

      if (!mounted) {
        return;
      }

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Reminder updated successfully',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );

      setState(() {});
    } catch (e, stackTrace) {
      debugPrint(
        'Reminder save error: $e',
      );

      debugPrint(
        'StackTrace:\n$stackTrace',
      );

      if (!mounted) {
        return;
      }
      Fluttertoast.showToast(msg: "Could not schedule reminder: $e");
      // ScaffoldMessenger.of(context).showSnackBar(
      //   SnackBar(
      //     content: Text(
      //       'Could not schedule reminder: $e',
      //     ),
      //     behavior: SnackBarBehavior.floating,
      //   ),
      // );
    }
  }
  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);
    final isDark = themeNotifier.isDark;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 180.0,
            floating: false,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              centerTitle: true,
              title: const Text(
                "Pet Reminders",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [Shadow(blurRadius: 10, color: Colors.black26)],
                ),
              ),
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Center(
                  child: Opacity(
                    opacity: 0.2,
                    child: Icon(
                      Icons.pets_rounded,
                      size: 150,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16.0),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _buildSectionHeader("Daily Care", Icons.wb_sunny_outlined),
                ...reminders.take(4).map(_buildReminderCard),
                const SizedBox(height: 24),
                _buildSectionHeader("Health Care", Icons.favorite_outline),
                ...reminders.skip(4).map(_buildReminderCard),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        children: [
          Icon(icon, size: 24, color: Colors.blueGrey),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReminderCard(ReminderModel reminder) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _showReminderSheet(reminder),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    reminder.icon,
                    color: Colors.blue.shade700,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reminder.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _buildSubtitleText(reminder),
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: reminder.enabled,
                  activeColor: Colors.blue.shade400,
                  onChanged: (value) async {
                    // User is disabling the reminder
                    if (!value) {
                      setState(() {
                        reminder.enabled = false;
                      });

                      await ReminderStorage.save(reminders);

                      await NotificationService.instance.cancelReminder(
                        reminder.id,
                      );

                      return;
                    }

                    // User is enabling the reminder.
                    // Check notification/exact-alarm permission FIRST.
                    final permissionGranted =
                    await _ensureReminderPermission();

                    if (!permissionGranted) {
                      // Permission denied.
                      // Do NOT enable the switch.
                      return;
                    }

                    if (!mounted) return;

                    // Permission is available.
                    setState(() {
                      reminder.enabled = true;
                    });

                    try {
                      await ReminderStorage.save(reminders);

                      await NotificationService.instance.scheduleReminder(
                        reminder,
                      );
                    } catch (e, stackTrace) {
                      debugPrint(
                        'Reminder toggle error: $e',
                      );

                      debugPrint(
                        'StackTrace:\n$stackTrace',
                      );

                      if (!mounted) return;

                      setState(() {
                        reminder.enabled = false;
                      });

                      await ReminderStorage.save(reminders);

                      Fluttertoast.showToast(
                        msg: 'Could not enable reminder: $e',
                      );
                    }
                  },
                ),              ],
            ),
          ),
        ),
      ),
    );
  }

  String _buildSubtitleText(ReminderModel reminder) {
    String timeStr = reminder.time.format(context);
    if (reminder.secondTime != null) {
      timeStr += " & ${reminder.secondTime!.format(context)}";
    }

    String frequency = _repeatTypeLabel(reminder.repeatType);
    if (reminder.repeatType == RepeatType.weekly && reminder.weekDays.isNotEmpty) {
      final selected = reminder.weekDays.map((e) => days[e - 1]).join(", ");
      return "$frequency ($selected) at $timeStr";
    }

    return "$frequency at $timeStr";
  }

  void _showReminderSheet(ReminderModel reminder) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ReminderEditSheet(
        reminder: reminder,
        days: days,
        onSave: _saveReminder,
      ),
    );
  }

  String _repeatTypeLabel(RepeatType type) {
    switch (type) {
      case RepeatType.once: return "Once";
      case RepeatType.daily: return "Daily";
      case RepeatType.weekly: return "Weekly";
      case RepeatType.monthly: return "Monthly";
      case RepeatType.yearly: return "Yearly";
    }
  }

  Future<bool> _ensureReminderPermission() async {
    final service = NotificationService.instance;

    // ------------------------------------------------------------
    // First check current permission
    // ------------------------------------------------------------

    final status =
    await service.checkReminderPermissions();

    if (status == ReminderPermissionStatus.granted) {
      debugPrint(
        'Reminder permission already granted.',
      );

      return true;
    }

    // ------------------------------------------------------------
    // Try requesting permission
    // ------------------------------------------------------------

    debugPrint(
      'Reminder permission not granted. Requesting...',
    );

    final granted =
    await service.ensureReminderPermissions();

    if (granted) {
      debugPrint(
        'Reminder permission granted.',
      );

      return true;
    }

    // ------------------------------------------------------------
    // Permission still denied
    // ------------------------------------------------------------

    if (!mounted) {
      return false;
    }

    final shouldOpenSettings =
    await _showNotificationPermissionDialog(
      status,
    );

    if (shouldOpenSettings) {
      await openAppSettings();
    }

    return false;
  }

  Future<bool> _showNotificationPermissionDialog(ReminderPermissionStatus status,) async {
    final isExactAlarm =
        status == ReminderPermissionStatus.exactAlarmDenied;

    return await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        String title;
        String message;

        if (isExactAlarm) {
          title = "Allow Exact Alarms";

          message =
          "Exact alarm permission is required to deliver "
              "your pet reminders at the selected time. "
              "Please enable it in Settings.";
        } else {
          title = "Allow Notifications";

          if (Platform.isIOS) {
            message =
            "SafeMyPet needs notification permission to "
                "send your pet reminders. Please enable "
                "Notifications, Sounds and Badges in Settings.";
          } else {
            message =
            "SafeMyPet needs notification permission to "
                "send your pet reminders. Please enable "
                "notifications in Settings.";
          }
        }

        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text("Not Now"),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text("Open Settings"),
            ),
          ],
        );
      },
    ) ??
        false;
  }

}

class _ReminderEditSheet extends StatefulWidget {
  final ReminderModel reminder;
  final List<String> days;
  final Function(ReminderModel) onSave;

  const _ReminderEditSheet({
    required this.reminder,
    required this.days,
    required this.onSave,
  });

  @override
  State<_ReminderEditSheet> createState() => _ReminderEditSheetState();
}

class _ReminderEditSheetState extends State<_ReminderEditSheet> {
  late ReminderModel tempReminder;

  @override
  void initState() {
    super.initState();
    // Copy the reminder to avoid immediate state changes in the parent
    tempReminder = widget.reminder;
  }

  Future<bool> _ensureReminderPermission() async {
    final service = NotificationService.instance;

    // ------------------------------------------------------------
    // First check current permission
    // ------------------------------------------------------------

    final status =
    await service.checkReminderPermissions();

    if (status == ReminderPermissionStatus.granted) {
      debugPrint(
        'Reminder permission already granted.',
      );

      return true;
    }

    // ------------------------------------------------------------
    // Try requesting permission
    // ------------------------------------------------------------

    debugPrint(
      'Reminder permission not granted. Requesting...',
    );

    final granted =
    await service.ensureReminderPermissions();

    if (granted) {
      debugPrint(
        'Reminder permission granted.',
      );

      return true;
    }

    // ------------------------------------------------------------
    // Permission still denied
    // ------------------------------------------------------------

    if (!mounted) {
      return false;
    }

    final shouldOpenSettings =
    await _showNotificationPermissionDialog(
      status,
    );

    if (shouldOpenSettings) {
      await openAppSettings();
    }

    return false;
  }

  Future<bool> _showNotificationPermissionDialog(ReminderPermissionStatus status,) async {
    final isExactAlarm =
        status == ReminderPermissionStatus.exactAlarmDenied;

    return await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        String title;
        String message;

        if (isExactAlarm) {
          title = "Allow Exact Alarms";

          message =
          "Exact alarm permission is required to deliver "
              "your pet reminders at the selected time. "
              "Please enable it in Settings.";
        } else {
          title = "Allow Notifications";

          if (Platform.isIOS) {
            message =
            "SafeMyPet needs notification permission to "
                "send your pet reminders. Please enable "
                "Notifications, Sounds and Badges in Settings.";
          } else {
            message =
            "SafeMyPet needs notification permission to "
                "send your pet reminders. Please enable "
                "notifications in Settings.";
          }
        }

        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text("Not Now"),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text("Open Settings"),
            ),
          ],
        );
      },
    ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      ),
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              tempReminder.title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 24),
            ),
            const SizedBox(height: 20),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: tempReminder.enabled,
              title: const Text(
                "Enable Reminder",
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              onChanged: (value) async {
                // Disable directly.
                if (!value) {
                  setState(() {
                    tempReminder.enabled = false;
                  });

                  return;
                }

                // Enabling requires notification permission.
                final permissionGranted =
                await _ensureReminderPermission();

                if (!permissionGranted) {
                  // Keep switch OFF.
                  return;
                }

                if (!mounted) return;

                setState(() {
                  tempReminder.enabled = true;
                });
              },
            ),
            const Divider(),
            _buildDropdown(),
            const Divider(),
            _buildTimeTile(),
            if (_showDate()) _buildDateTile(),
            if (tempReminder.repeatType == RepeatType.weekly) _buildWeekDays(),
            if (tempReminder.type == ReminderType.medicine) _buildMedicineFields(),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: () {
                if (tempReminder.repeatType == RepeatType.weekly && tempReminder.weekDays.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Please select at least one weekday.")),
                  );
                  return;
                }
                widget.onSave(tempReminder);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade600,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                elevation: 0,
              ),
              child: const Text("Save Reminder", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdown() {
    return DropdownButtonFormField<RepeatType>(
      value: tempReminder.repeatType,
      decoration: const InputDecoration(labelText: "Repeat Frequency", border: InputBorder.none),
      items: RepeatType.values.map((type) {
        return DropdownMenuItem(value: type, child: Text(type.name.toUpperCase()));
      }).toList(),
      onChanged: (value) {
        if (value != null) {
          setState(() {
            tempReminder.repeatType = value;
            if (value != RepeatType.weekly) tempReminder.weekDays.clear();
          });
        }
      },
    );
  }

  Widget _buildTimeTile() {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text("Reminder Time"),
      subtitle: Text(tempReminder.time.format(context), style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.bold, fontSize: 18)),
      trailing: Icon(Icons.access_time_filled, color: Colors.blue.shade300),
      onTap: () async {
        final res = await showTimePicker(context: context, initialTime: tempReminder.time);
        if (res != null) setState(() => tempReminder.time = res);
      },
    );
  }

  Widget _buildDateTile() {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text("Start Date"),
      subtitle: Text(
        tempReminder.startDate == null ? "Select Date" : DateFormat("dd MMM yyyy").format(tempReminder.startDate!),
        style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.bold),
      ),
      trailing: Icon(Icons.calendar_month, color: Colors.blue.shade300),
      onTap: () async {
        final res = await showDatePicker(
          context: context,
          initialDate: tempReminder.startDate ?? DateTime.now(),
          firstDate: DateTime.now(),
          lastDate: DateTime(2100),
        );
        if (res != null) setState(() => tempReminder.startDate = res);
      },
    );
  }

  Widget _buildWeekDays() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        const Text("Repeat On", style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: List.generate(7, (index) {
            final day = index + 1;
            final selected = tempReminder.weekDays.contains(day);
            return ChoiceChip(
              label: Text(widget.days[index]),
              selected: selected,
              onSelected: (val) {
                setState(() {
                  if (val) {
                    tempReminder.weekDays.add(day);
                  } else {
                    tempReminder.weekDays.remove(day);
                  }
                  tempReminder.weekDays.sort();
                });
              },
              selectedColor: Colors.blue.shade400,
              labelStyle: TextStyle(color: selected ? Colors.white : Colors.black),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildMedicineFields() {
    return Column(
      children: [
        TextFormField(
          initialValue: tempReminder.medicineName,
          decoration: const InputDecoration(labelText: "Medicine Name"),
          onChanged: (val) => tempReminder.medicineName = val,
        ),
        TextFormField(
          initialValue: tempReminder.notes,
          decoration: const InputDecoration(labelText: "Notes"),
          onChanged: (val) => tempReminder.notes = val,
        ),
      ],
    );
  }

  bool _showDate() {
    return tempReminder.repeatType == RepeatType.once ||
           tempReminder.repeatType == RepeatType.monthly ||
           tempReminder.repeatType == RepeatType.yearly;
  }
}
