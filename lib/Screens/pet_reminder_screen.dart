import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';

import '../api/reminder_service.dart';
import '../core/service/notification_service.dart';
import '../core/storage/reminder_storage.dart';
import '../models/reminder_model.dart';

class PetReminderScreen extends StatefulWidget {
  PetReminderScreen({super.key});

  State createState() => PetReminderScreenState();
}

class PetReminderScreenState extends State<PetReminderScreen> {

  final List<RepeatType> items = RepeatType.values;
   List<String> repeatTypes = [
    "Once",
    "Daily",
    "Weekly",
    "Monthly",
    "Yearly",
  ];

   final List<String> days = const [
     "Mon",
     "Tue",
     "Wed",
     "Thu",
     "Fri",
     "Sat",
     "Sun",
   ];

   // final List<String> days = const [
   //   "M",
   //   "T",
   //   "W",
   //   "T",
   //   "F",
   //   "S",
   //   "S",
   // ];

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

    // ReminderModel(
    //   id: 6,
    //   type: ReminderType.custom,
    //   title: "Custom Reminder",
    //   icon: Icons.notifications_active,
    //   enabled: false,
    //   time: const TimeOfDay(hour: 10, minute: 0),
    // ),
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

     if(local.isEmpty) return;

     for(final json in local){

       final reminder = reminders.firstWhere(
               (e)=>e.id==json["id"]);

       reminder.fromJson(json);

     }

     setState(() {});
   }

  Future<void> _saveReminder(
      ReminderModel reminder,
      ) async {

    print("========== SAVE REMINDER ==========");

    print("ID: ${reminder.id}");
    print("Title: ${reminder.title}");
    print("Enabled: ${reminder.enabled}");
    print("Type: ${reminder.type}");
    print("Repeat: ${reminder.repeatType}");
    print("Weekdays: ${reminder.weekDays}");
    print("Time: ${reminder.time}");

    try {

      // ------------------------------------------------
      // 1. SAVE TO SERVER
      // ------------------------------------------------

      print("1. Saving reminder to API...");

      final apiSuccess =
      await PetReminderApi.saveReminder(

        petId: 32, // replace with actual PetID

        reminderType:
        reminder.apiReminderType,

        reminderFrequency:
        reminder.apiReminderFrequency,

        reminderDays:
        reminder.apiReminderDays,

        reminderDate:
        reminder.apiReminderDate,

        reminderTime:
        reminder.apiReminderTime,

        entryBy: "9", // replace with actual logged-in user ID
      );

      print("API save result: $apiSuccess");

      if (!apiSuccess) {

        throw Exception(
          "Failed to save reminder on server.",
        );
      }

      // ------------------------------------------------
      // 2. SAVE LOCAL CACHE
      // ------------------------------------------------

      print("2. Saving reminder locally...");

      await ReminderStorage.save(reminders);

      print("Local storage save completed.");

      // ------------------------------------------------
      // 3. SCHEDULE LOCAL NOTIFICATION
      // ------------------------------------------------

      print("3. Scheduling notification...");

      await NotificationService.instance
          .scheduleReminder(reminder);

      print("Notification scheduling completed.");

      // ------------------------------------------------
      // 4. CLOSE SHEET
      // ------------------------------------------------

      if (mounted) {
        Navigator.pop(context);
      }

      setState(() {});

      print("========== SAVE SUCCESS ==========");

    } catch (e, stackTrace) {

      print("========== SAVE FAILED ==========");
      print("Error: $e");
      print("StackTrace: $stackTrace");

      if (mounted) {

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Could not save reminder: $e",
            ),
          ),
        );
      }
    }
  }

   Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Pet Reminders"),
        centerTitle: true,

      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [

          _buildSectionTitle("Daily Care"),

          ...reminders.take(4).map(_buildReminderCard),

          const SizedBox(height: 20),

          _buildSectionTitle("Health Care"),

          ...reminders.skip(4).map(_buildReminderCard),

        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 10,
        top: 6,
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildReminderCard(ReminderModel reminder) {

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          _showReminderSheet(reminder);
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [

              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.blue.shade50,
                child: Icon(
                  reminder.icon,
                  color: Colors.blue,
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Text(
                      reminder.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      _buildSubtitle(reminder),
                      style: TextStyle(
                        color: Colors.grey.shade600,
                      ),
                    ),

                  ],
                ),
              ),

              Switch(
                value: reminder.enabled,
                onChanged: (value) {

                  setState(() {
                    reminder.enabled = value;
                  });

                },
              )

            ],
          ),
        ),
      ),
    );
  }

   String _buildSubtitle(ReminderModel reminder) {

     final buffer = StringBuffer();

     buffer.write(_repeatTypeLabel(reminder.repeatType));

     if (reminder.repeatType == RepeatType.weekly &&
         reminder.weekDays.isNotEmpty) {

       final selected = reminder.weekDays
           .map((e) => days[e - 1])
           .join(", ");

       buffer.write("\n$selected");
     }

     buffer.write("\n${reminder.time.format(context)}");

     if (reminder.secondTime != null) {
       buffer.write(
         " & ${reminder.secondTime!.format(context)}",
       );
     }

     return buffer.toString();
   }

  void _showReminderSheet(ReminderModel reminder) {

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(25),
        ),
      ),
      builder: (_) {

        return StatefulBuilder(
          builder: (context, sheetSetState) {

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),

              child: SingleChildScrollView(

                child: Column(

                  mainAxisSize: MainAxisSize.min,

                  children: [

                    Text(
                      reminder.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 22,
                      ),
                    ),

                    const SizedBox(height: 25),

                    SwitchListTile(
                      value: reminder.enabled,
                      title: const Text("Enable Reminder"),
                      onChanged: (value) {

                        sheetSetState(() {
                          reminder.enabled = value;
                        });

                        setState(() {});
                      },
                    ),

                    const Divider(),

                    _repeatDropdown(reminder, sheetSetState),

                    const Divider(),

                    _timeTile(reminder, sheetSetState),

                    // if (_showSecondReminder(reminder))
                    //   _secondTimeTile(reminder, sheetSetState),

                    if (_showDate(reminder))
                      _dateTile(reminder, sheetSetState),

                    if (reminder.repeatType == RepeatType.weekly)
                      _weekDaysWidget(reminder, sheetSetState),

                    if (_showMedicineFields(reminder))
                      _medicineFields(reminder),

                    const SizedBox(height: 25),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {

                          if (reminder.repeatType == RepeatType.weekly) {

                            if (reminder.weekDays.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    "Please select at least one weekday.",
                                  ),
                                ),
                              );
                              return;
                            }
                            reminder.weekDays.sort();
                          }
                          await _saveReminder(reminder);
                        },
                        child: const Text("Save"),
                      ),
                    )

                  ],
                ),
              ),
            );

          },
        );

      },
    );

  }

  Widget _repeatDropdown(
      ReminderModel reminder,
      StateSetter sheetSetState,
      ) {
    return DropdownButtonFormField<RepeatType>(
      value: reminder.repeatType,

      decoration: const InputDecoration(
        labelText: "Repeat",
      ),

      items: RepeatType.values.map((type) {

        return DropdownMenuItem<RepeatType>(
          value: type,
          child: Text(
            _repeatTypeLabel(type),
          ),
        );

      }).toList(),

      onChanged: (value) {

        if (value == null) return;

        sheetSetState(() {

          reminder.repeatType = value;

          // Clear old weekday selection
          // when switching away from Weekly.
          if (value != RepeatType.weekly) {
            reminder.weekDays.clear();
          }
        });

        setState(() {});
      },
    );
  }

  String _repeatTypeLabel(RepeatType type) {
    switch (type) {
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

  Widget _timeTile(
      ReminderModel reminder,
      StateSetter sheetSetState,
      ) {
    return ListTile(

      contentPadding: EdgeInsets.zero,

      title: const Text("Time"),

      subtitle: Text(
        reminder.time.format(context),
      ),

      trailing: const Icon(Icons.access_time),

      onTap: () async {

        final result = await showTimePicker(

          context: context,

          initialTime: reminder.time,

        );

        if(result == null) return;

        sheetSetState(() {

          reminder.time = result;

        });

        setState(() {});

      },

    );
  }

  Widget _secondTimeTile(
      ReminderModel reminder,
      StateSetter sheetSetState,
      ) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text("Second Reminder"),
      subtitle: Text(
        reminder.secondTime!.format(context),
      ),
      trailing: const Icon(Icons.access_time),
      onTap: () async {
        final result = await showTimePicker(
          context: context,
          initialTime: reminder.secondTime!,
        );

        if (result == null) return;

        sheetSetState(() {
          reminder.secondTime = result;
        });

        setState(() {});
      },
    );
  }

  Widget _medicineFields(ReminderModel reminder) {

    return Column(

      children: [

        TextFormField(

          initialValue: reminder.medicineName,

          decoration: const InputDecoration(

            labelText: "Medicine Name",

          ),

          onChanged: (value) {

            reminder.medicineName = value;

          },

        ),

        const SizedBox(height: 15),

        TextFormField(

          initialValue: reminder.notes,

          decoration: const InputDecoration(

            labelText: "Notes",

          ),

          onChanged: (value) {

            reminder.notes = value;

          },

        ),

      ],

    );

  }

  Widget _dateTile(
      ReminderModel reminder,
      StateSetter sheetSetState,
      ) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.calendar_today),
      title: const Text("Start Date"),
      subtitle: Text(
        reminder.startDate == null
            ? "Select Date"
            : DateFormat("dd MMM yyyy").format(reminder.startDate!),
      ),
      onTap: () async {
        final result = await showDatePicker(
          context: context,
          initialDate: reminder.startDate ?? DateTime.now(),
          firstDate: DateTime.now(),
          lastDate: DateTime(2100),
        );

        if (result == null) return;

        sheetSetState(() {
          reminder.startDate = result;
        });

        setState(() {});
      },
    );
  }

  Widget _weekDaysWidget(
      ReminderModel reminder,
      StateSetter sheetSetState,
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        const SizedBox(height: 20),

        const Text(
          "Repeat On",
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(7, (index) {

            final day = index + 1;

            final selected =
            reminder.weekDays.contains(day);

            return FilterChip(
              showCheckmark: false,

              selected: selected,

              selectedColor: Colors.blue,

              backgroundColor:
              Colors.grey.shade200,

              labelStyle: TextStyle(
                color: selected
                    ? Colors.white
                    : Colors.black,
                fontWeight: FontWeight.w600,
              ),

              label: SizedBox(
                width: 34,
                child: Center(
                  child: Text(days[index]),
                ),
              ),

              onSelected: (isSelected) {

                sheetSetState(() {

                  if (isSelected) {

                    if (!reminder.weekDays.contains(day)) {
                      reminder.weekDays.add(day);
                    }

                  } else {
                    reminder.weekDays.remove(day);
                  }

                  reminder.weekDays.sort();
                });

                print(
                  "Selected weekdays: "
                      "${reminder.weekDays}",
                );

                setState(() {});
              },
            );
          }),
        ),
      ],
    );
  }

   /// Helper
   bool _showSecondReminder(ReminderModel reminder) {

     return reminder.type == ReminderType.feeding ||
         reminder.type == ReminderType.walking;

   }

   bool _showMedicineFields(ReminderModel reminder){
     return reminder.type == ReminderType.medicine;
   }

  bool _showDate(ReminderModel reminder) {
    return reminder.repeatType == RepeatType.once ||
        reminder.repeatType == RepeatType.monthly ||
        reminder.repeatType == RepeatType.yearly;
  }

  bool _showWeekDays(ReminderModel reminder) {
    return reminder.repeatType == RepeatType.weekly;
  }
}



