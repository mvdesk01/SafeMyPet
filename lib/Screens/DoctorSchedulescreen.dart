import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../service/doctor_schedule_service.dart';
import '../service/doctor_working_schedule_service.dart';
import '../session_manager.dart';
import 'DoctorLeaveScreen.dart';

enum ScheduleMode { view, edit, add } //

class Doctorschedulescreen extends StatefulWidget {
  const Doctorschedulescreen({super.key});

  @override
  State<Doctorschedulescreen> createState() => _Doctorschedulescreenstate();
}

// ================= DAY MODEL =================
class DaySchedule {
  bool enabled;

  // Morning
  TimeOfDay? from;
  TimeOfDay? to;

  // Evening
  TimeOfDay? eFrom;
  TimeOfDay? eTo;

  int duration;

  DaySchedule({
    this.enabled = false,
    this.from,
    this.to,
    this.eFrom,
    this.eTo,
    this.duration = 30,
  });
}

class _Doctorschedulescreenstate extends State<Doctorschedulescreen> {
  final List<String> days = const [
    "Monday",
    "Tuesday",
    "Wednesday",
    "Thursday",
    "Friday",
    "Saturday",
    "Sunday",
  ];

  late final Map<String, DaySchedule> schedules;

  bool _loading = true;
  ScheduleMode _mode = ScheduleMode.view;

  final Set<String> _existingDays = {};
  final Map<String, bool> _expandedSlots = {};

  bool _isSaving = false;

  late final Map<String, DaySchedule> _originalSchedules;

  bool _showDaySelectionToggle = false;

  final Map<String, DaySchedule> _backupSchedules = {};

  @override
  void initState() {
    super.initState();

    schedules = {for (var d in days) d: DaySchedule(enabled: true)};

    for (var d in days) {
      _expandedSlots[d] = false;
    }

    _originalSchedules = {};

    _loadExistingSchedule();
  }

  String _normalizeDay(String day) {
    return day.trim().toLowerCase();
  }

  // ================= LOAD EXISTING =================
  Future<void> _loadExistingSchedule() async {
    try {
      setState(() => _loading = true);

      final service = DoctorWorkingScheduleService();
      final doctorId = await SessionManager.getDoctorId();
      if (doctorId == null) return;

      final apiData = await service.getDoctorWorkingSchedule(
        doctorId: doctorId,
      );

      final Map<String, Map<String, dynamic>> uniqueByDay = {};

      for (final record in apiData) {
        uniqueByDay[record["WorkingDays"]] = record;
      }

      for (final entry in uniqueByDay.entries) {
        final fromTime = entry.value["FromTime"];
        final toTime = entry.value["ToTime"];
        final eFromTime = entry.value["EFromTime"];
        final eToTime = entry.value["EToTime"];

        schedules[entry.key] = DaySchedule(
          enabled: true,
          from: (fromTime != null && fromTime.toString().isNotEmpty)
              ? _parseTime(fromTime)
              : null,
          to: (toTime != null && toTime.toString().isNotEmpty)
              ? _parseTime(toTime)
              : null,
          eFrom: (eFromTime != null && eFromTime.toString().isNotEmpty)
              ? _parseTime(eFromTime)
              : null,
          eTo: (eToTime != null && eToTime.toString().isNotEmpty)
              ? _parseTime(eToTime)
              : null,
          duration: int.tryParse(entry.value["Duration"].toString()) ?? 30,
        );

        _originalSchedules[entry.key] = DaySchedule(
          enabled: true,
          from: (fromTime != null && fromTime.toString().isNotEmpty)
              ? _parseTime(fromTime)
              : null,
          to: (toTime != null && toTime.toString().isNotEmpty)
              ? _parseTime(toTime)
              : null,
          eFrom: (eFromTime != null && eFromTime.toString().isNotEmpty)
              ? _parseTime(eFromTime)
              : null,
          eTo: (eToTime != null && eToTime.toString().isNotEmpty)
              ? _parseTime(eToTime)
              : null,
          duration: int.tryParse(entry.value["Duration"].toString()) ?? 30,
        );

        _existingDays.add(_normalizeDay(entry.key));
      }

    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to load existing schedule");
    } finally {
      setState(() => _loading = false);
    }
  }


  DaySchedule? _getReferenceSchedule() {
    // Priority: Monday first
    if (_existingDays.contains(_normalizeDay("Monday"))) {
      return schedules["Monday"];
    }

    // Otherwise return first available existing day
    for (final d in days) {
      if (_existingDays.contains(_normalizeDay(d))) {
        return schedules[d];
      }
    }

    return null;
  }


  void _applySameScheduleToAll(DaySchedule reference) {
    for (final day in _visibleDays) {
      schedules[day] = DaySchedule(
        enabled: true,
        from: reference.from,
        to: reference.to,
        eFrom: reference.eFrom,
        eTo: reference.eTo,
        duration: reference.duration,
      );
    }

    setState(() {});
  }

  bool _hasScheduleChanged(String day) {
    final current = schedules[day];
    final original = _originalSchedules[day];

    if (original == null || current == null) return true;

    return current.from != original.from ||
        current.to != original.to ||
        current.eFrom != original.eFrom ||
        current.eTo != original.eTo ||
        current.duration != original.duration;
  }


  TimeOfDay _parseTime(String time) {
    final p = time.split(":");
    return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
  }

  // ================= FILTER DAYS =================
  List<String> get _visibleDays {
    switch (_mode) {
      case ScheduleMode.view:
      case ScheduleMode.edit:
        return days
            .where((d) => _existingDays.contains(_normalizeDay(d)))
            .toList();

      case ScheduleMode.add:
        return days
            .where((d) => !_existingDays.contains(_normalizeDay(d)))
            .toList();
    }
  }

  Widget _emptyScheduleView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.event_available,
              size: 72,
              color: Colors.blue.withOpacity(0.7),
            ),
            const SizedBox(height: 20),

            const Text(
              "No Schedule Added",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),

            const SizedBox(height: 8),

            Text(
              "You haven’t added your visiting schedule yet.\nTap below to add it.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),

            const SizedBox(height: 24),

            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _mode = ScheduleMode.add;

                  for (final d in days) {
                    if (!_existingDays.contains(_normalizeDay(d))) {
                      schedules[d] = DaySchedule(enabled: true, duration: 15);
                    }
                  }
                });
              },

              icon: const Icon(Icons.add),
              label: const Text("Add Schedule"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _getFirstFilledDayInAddMode() {
    if (_mode != ScheduleMode.add) return null;

    for (final day in _visibleDays) {
      final s = schedules[day]!;

      bool hasMorning = s.from != null && s.to != null;
      bool hasEvening = s.eFrom != null && s.eTo != null;

      if (hasMorning || hasEvening) {
        return day;
      }
    }

    return null;
  }

  Widget _copyScheduleOption() {
    final firstFilledDay = _getFirstFilledDayInAddMode();

    if (firstFilledDay == null) return const SizedBox();

    final reference = schedules[firstFilledDay]!;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          for (final day in _visibleDays) {
            if (day == firstFilledDay) continue;

            schedules[day] = DaySchedule(
              enabled: true,
              from: reference.from,
              to: reference.to,
              eFrom: reference.eFrom,
              eTo: reference.eTo,
              duration: reference.duration,
            );
          }

          setState(() {
            _showDaySelectionToggle = true; // 👈 show toggle only after copy
          });

          Fluttertoast.showToast(
            msg: "Schedule copied from $firstFilledDay",
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          child: Row(
            children: [
              const Icon(Icons.copy, size: 20, color: Colors.blue),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  "Use same schedule as $firstFilledDay for all remaining days",
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  //// ================= UI =================
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final gradient = isDark
        ? const LinearGradient(
            colors: [Color(0xFF0F1724), Color(0xFF1C2B3A)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          )
        : const LinearGradient(
            colors: [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          );

    return WillPopScope(
      onWillPop: () async {
        if (_mode != ScheduleMode.view) {
          setState(() => _mode = ScheduleMode.view);
          return false;
        }
        return true;
      },
      child: Container(
        decoration: BoxDecoration(gradient: gradient),
        child: Scaffold(
          backgroundColor: Colors.transparent,

          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            title: Text(
              _mode == ScheduleMode.view
                  ? "VISITING SCHEDULE"
                  : _mode == ScheduleMode.edit
                  ? "EDIT SCHEDULE"
                  : "ADD SCHEDULE",
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),//
            actions: [

              /// ✏ EDIT BUTTON (only in view mode)
              if (_mode == ScheduleMode.view && _existingDays.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () {
                    setState(() => _mode = ScheduleMode.edit);
                  },
                ),

              /// 🔴 ON LEAVE BUTTON (only in edit mode)
              if ((_mode == ScheduleMode.view ||
                  _mode == ScheduleMode.edit) &&
                  _existingDays.isNotEmpty)
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const DoctorLeaveScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    "On Leave?",
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
            ],
          ),

          floatingActionButton:
              (_mode == ScheduleMode.view && _existingDays.isNotEmpty)
              ? FloatingActionButton.extended(
                  onPressed: () {
                    setState(() {
                      _mode = ScheduleMode.add;
                      for (final d in days) {
                        if (!_existingDays.contains(_normalizeDay(d))) {
                          schedules[d] = DaySchedule(
                            enabled: true,
                            duration: 15,
                          );
                        } //
                      }
                    });
                  },

                  backgroundColor: Colors.blue,
                  label: const Text(
                    "Add Schedule",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              : null,

          body: SafeArea(
            child: _loading
                ? SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                    child: Column(
                      children: List.generate(5, (_) => _shimmerCard(context)),
                    ),
                  )
                : _visibleDays.isEmpty && _mode == ScheduleMode.view
                ? _emptyScheduleView()
                : _visibleDays.isEmpty && _mode == ScheduleMode.add
                ? _allDaysAddedView()
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
              child: Column(
                children: [
                  if (_mode == ScheduleMode.add)
                    _copyScheduleOption(),

                  ..._visibleDays.map((d) => _dayCard(d, isDark)).toList(),
                ],
              ),
                  ),
          ),

          bottomNavigationBar:
              ((_mode == ScheduleMode.edit || _mode == ScheduleMode.add) &&
                  _visibleDays.isNotEmpty)
              ? SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: _saveButton(context),
                  ),
                )
              : null,
        ),
      ),
    );
  }

  // ================= SAVE =================
  Future<void> _saveSchedule() async {
    setState(() => _isSaving = true);

    final service = DoctorScheduleService();
    final doctorId = await SessionManager.getDoctorId();

    bool updated = false;
    bool inserted = false;
    bool anySaved = false;
    bool hasValidationError = false;

    try {
      for (final day in _visibleDays) {
        final s = schedules[day]!;

        bool hasMorning = s.from != null && s.to != null;
        bool hasEvening = s.eFrom != null && s.eTo != null;

        if (!s.enabled) continue;

        if (!hasMorning && !hasEvening) continue;

        // ================= PREVENT OVERLAP =================
        if (hasMorning && hasEvening) {
          final morningTo =
              s.to!.hour * 60 + s.to!.minute;

          final eveningFrom =
              s.eFrom!.hour * 60 + s.eFrom!.minute;

          if (eveningFrom <= morningTo) {
            Fluttertoast.showToast(
                msg: "$day: Evening must start after Morning ends");
            hasValidationError = true;
            break;
          }
        }//

        // ================= BASIC MORNING VALIDATION =================
        if (hasMorning) {
          final fromMin = s.from!.hour * 60 + s.from!.minute;
          final toMin = s.to!.hour * 60 + s.to!.minute;

          if (toMin <= fromMin) {
            Fluttertoast.showToast(
                msg: "$day: Morning To must be after From");
            hasValidationError = true;
            break;
          }

          final totalMinutes = toMin - fromMin;

          if (s.duration <= 0 || s.duration > totalMinutes) {
            Fluttertoast.showToast(
                msg: "$day: Invalid duration for morning");
            hasValidationError = true;
            break;
          }

          if (totalMinutes % s.duration != 0) {
            Fluttertoast.showToast(
                msg: "$day: Duration must divide morning exactly");
            hasValidationError = true;
            break;
          }
        }

        // ================= BASIC EVENING VALIDATION =================
        if (hasEvening) {
          final fromMin = s.eFrom!.hour * 60 + s.eFrom!.minute;
          final toMin = s.eTo!.hour * 60 + s.eTo!.minute;

          if (toMin <= fromMin) {
            Fluttertoast.showToast(
                msg: "$day: Evening To must be after From");
            hasValidationError = true;
            break;
          }

          final totalMinutes = toMin - fromMin;

          if (s.duration <= 0 || s.duration > totalMinutes) {
            Fluttertoast.showToast(
                msg: "$day: Invalid duration for evening");
            hasValidationError = true;
            break;
          }

          if (totalMinutes % s.duration != 0) {
            Fluttertoast.showToast(
                msg: "$day: Duration must divide evening exactly");
            hasValidationError = true;
            break;
          }
        }

        // Skip unchanged in edit
        if (_mode == ScheduleMode.edit && !_hasScheduleChanged(day)) {
          continue;
        }

        final flag = _mode == ScheduleMode.edit ? "U" : "I";

        await service.saveDoctorSchedule(
          doctorId: doctorId!,
          workingDay: day,
          fromTime: hasMorning ? s.from : null,
          toTime: hasMorning ? s.to : null,
          eFromTime: hasEvening ? s.eFrom : null,
          eToTime: hasEvening ? s.eTo : null,
          duration: s.duration,
          flag: flag,
        );

        anySaved = true;

        if (flag == "U") updated = true;
        if (flag == "I") {
          inserted = true;
          _existingDays.add(_normalizeDay(day));
        }
      }

      if (hasValidationError) return;

      if (!anySaved) {
        Fluttertoast.showToast(
          msg: _mode == ScheduleMode.edit
              ? "No changes detected"
              : "Please add at least one valid schedule",
        );
        return;
      }

      Fluttertoast.showToast(
        msg: inserted && updated
            ? "Schedule updated & added"
            : inserted
            ? "Schedule added"
            : "Schedule updated",
      );

      if (!mounted) return;

      setState(() {
        _mode = ScheduleMode.view;
        _showDaySelectionToggle = false;
      });

    } catch (e) {
      Fluttertoast.showToast(
          msg: "Failed to save schedule. Please try again.");
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }


  Widget _allDaysAddedView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline, size: 80, color: Colors.green),
            const SizedBox(height: 20),
            const Text(
              "All Days Schedule Added",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              "You have already added schedule for all days of the week.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }

  // ================= DAY CARD =================
  Widget _dayCard(String day, bool isDark) {
    final s = schedules[day]!;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: _cardDecoration(isDark),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          /// ================= DAY HEADER =================
          Row(
            children: [
              Expanded(
                child: Text(
                  day,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              /// ✅ TICK TOGGLE RESTORED
              if (_showDaySelectionToggle)
                GestureDetector(
                  onTap: () {
                    setState(() {
                      if (s.enabled) {
                        _backupSchedules[day] = DaySchedule(
                          enabled: true,
                          from: s.from,
                          to: s.to,
                          eFrom: s.eFrom,
                          eTo: s.eTo,
                          duration: s.duration,
                        );

                        s.from = null;
                        s.to = null;
                        s.eFrom = null;
                        s.eTo = null;
                      } else {
                        final backup = _backupSchedules[day];
                        if (backup != null) {
                          s.from = backup.from;
                          s.to = backup.to;
                          s.eFrom = backup.eFrom;
                          s.eTo = backup.eTo;
                          s.duration = backup.duration;
                        }
                      }

                      s.enabled = !s.enabled;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: s.enabled
                            ? Colors.blue
                            : Colors.grey.shade400,
                        width: 1.5,
                      ),
                      color: s.enabled
                          ? Colors.blue
                          : Colors.transparent,
                    ),
                    child: s.enabled
                        ? const Icon(
                      Icons.check,
                      size: 16,
                      color: Colors.white,
                    )
                        : null,
                  ),
                ),
            ],
          ),

          const SizedBox(height: 6),

          /// ================= MORNING =================
          const Text(
            "Morning",
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: Colors.grey,
            ),
          ),

          const SizedBox(height: 6),

          Row(
            children: [
              Expanded(
                child: _timeBox("From", s.from, isDark, () async {
                  if (_mode == ScheduleMode.view) return;

                  final t = await showTimePicker(
                    context: context,
                    initialTime: s.from ?? TimeOfDay.now(),
                  );

                  if (t != null) {
                    setState(() {
                      s.from = t;
                      s.to = null;
                    });
                  }
                }),
              ),

              const SizedBox(width: 8),

              Expanded(
                child: _timeBox("To", s.to, isDark, () async {
                  if (_mode == ScheduleMode.view) return;

                  if (s.from == null) {
                    Fluttertoast.showToast(
                        msg: "Select Morning From first");
                    return;
                  }

                  final t = await showTimePicker(
                    context: context,
                    initialTime: s.to ?? s.from!,
                  );

                  if (t != null) {
                    final fromMin =
                        s.from!.hour * 60 + s.from!.minute;
                    final toMin =
                        t.hour * 60 + t.minute;

                    if (toMin <= fromMin) {
                      Fluttertoast.showToast(
                          msg: "Morning To must be after From");
                      return;
                    }

                    if (s.eFrom != null) {
                      final eveningFrom =
                          s.eFrom!.hour * 60 + s.eFrom!.minute;

                      if (toMin >= eveningFrom) {
                        Fluttertoast.showToast(
                            msg: "Morning must end before Evening starts");
                        return;
                      }
                    }

                    setState(() => s.to = t);
                  }
                }),
              ),
            ],
          ),

          const SizedBox(height: 12),

          /// ================= EVENING =================
          const Text(
            "Evening",
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.grey,
            ),
          ),

          const SizedBox(height: 6),

          Row(
            children: [
              Expanded(
                child: _timeBox("From", s.eFrom, isDark, () async {
                  if (_mode == ScheduleMode.view) return;

                  final t = await showTimePicker(
                    context: context,
                    initialTime: s.eFrom ?? TimeOfDay.now(),
                  );

                  if (t != null) {

                    if (s.from != null && s.to != null) {
                      final morningTo =
                          s.to!.hour * 60 + s.to!.minute;
                      final selected =
                          t.hour * 60 + t.minute;

                      if (selected <= morningTo) {
                        Fluttertoast.showToast(
                            msg: "Evening must start after Morning ends");
                        return;
                      }
                    }

                    setState(() {
                      s.eFrom = t;
                      s.eTo = null;
                    });
                  }
                }),
              ),

              const SizedBox(width: 8),

              Expanded(
                child: _timeBox("To", s.eTo, isDark, () async {
                  if (_mode == ScheduleMode.view) return;

                  if (s.eFrom == null) {
                    Fluttertoast.showToast(
                        msg: "Select Evening From first");
                    return;
                  }

                  final t = await showTimePicker(
                    context: context,
                    initialTime: s.eTo ?? s.eFrom!,
                  );

                  if (t != null) {
                    final fromMin =
                        s.eFrom!.hour * 60 + s.eFrom!.minute;
                    final toMin =
                        t.hour * 60 + t.minute;

                    if (toMin <= fromMin) {
                      Fluttertoast.showToast(
                          msg: "Evening To must be after From");
                      return;
                    }

                    setState(() => s.eTo = t);
                  }
                }),
              ),
            ],
          ),

          const SizedBox(height: 12),


          const SizedBox(height: 8),

          /// ================= DURATION =================
          const Text(
            "Duration",
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.grey,
            ),
          ),

          const SizedBox(height: 6),

          Wrap(
            spacing: 8,
            children: [
              _durationChip(s, 15),
              _durationChip(s, 30),
              _customDurationChip(s),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showCustomDurationDialog(DaySchedule s) async {
    final controller = TextEditingController(text: s.duration.toString());

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Duration"),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              hintText: "Enter minutes (e.g. 20)",
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final value = int.tryParse(controller.text);
                if (value == null || value <= 0) {
                  Fluttertoast.showToast(msg: "Enter valid minutes");
                  return;
                }

                if (s.from != null && s.to != null) {
                  final fromMin = s.from!.hour * 60 + s.from!.minute;
                  final toMin = s.to!.hour * 60 + s.to!.minute;
                  final totalMinutes = toMin - fromMin;

                  if (totalMinutes % value != 0) {
                    Fluttertoast.showToast(
                      msg: "Duration must divide total time exactly",
                    );
                    return;
                  }
                }

                setState(() {
                  s.duration = value;
                });

                Navigator.pop(context);
              },
              child: const Text("OK"),
            ),
          ],
        );
      },
    );
  } //

  Widget _shimmerCard(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final baseColor = isDark ? Colors.white.withOpacity(0.08) : Colors.white;

    final highlightColor = isDark
        ? Colors.white.withOpacity(0.18)
        : Colors.grey.shade200;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: baseColor,
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 6),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Day title
          Container(
            height: 16,
            width: 120,
            decoration: BoxDecoration(
              color: highlightColor,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 14),

          // Time boxes
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 45,
                  decoration: BoxDecoration(
                    color: highlightColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  height: 45,
                  decoration: BoxDecoration(
                    color: highlightColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Duration chips
          Row(
            children: [
              Container(
                height: 30,
                width: 80,
                decoration: BoxDecoration(
                  color: highlightColor,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                height: 30,
                width: 80,
                decoration: BoxDecoration(
                  color: highlightColor,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _to12HourRange(String range) {
    final parts = range.split(" - ");
    if (parts.length != 2) return range;

    TimeOfDay parse(String t) {
      final p = t.split(":");
      return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
    }

    String fmt(TimeOfDay t) {
      final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
      final m = t.minute.toString().padLeft(2, '0');
      final ap = t.period == DayPeriod.am ? "AM" : "PM";
      return "$h:$m $ap";
    }

    final from = parse(parts[0]);
    final to = parse(parts[1]);

    return "${fmt(from)} – ${fmt(to)}";
  }

  Widget _slotsPreview(
    String day,
    TimeOfDay from,
    TimeOfDay to,
    int duration,
    bool isDark,
  ) {
    final slots = _generateSlots(from, to, duration);

    if (slots.isEmpty) {
      return const Text(
        "Invalid time range",
        style: TextStyle(color: Colors.redAccent),
      );
    }

    final isExpanded = _expandedSlots[day] ?? false;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        /// ===== SLOTS =====
        Expanded(
          child: AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            child: ConstrainedBox(
              constraints: isExpanded
                  ? const BoxConstraints()
                  : const BoxConstraints(maxHeight: 36),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: slots.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 8,
                  childAspectRatio: 3.6,
                ),
                itemBuilder: (context, index) {
                  return Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Theme.of(
                              context,
                            ).colorScheme.primary.withOpacity(0.14)
                          : Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _to12HourRange(slots[index]),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  );
                },
              ),
            ),
          ),
        ),

        /// ===== EXPAND ARROW =====
        if (slots.length > 2)
          GestureDetector(
            onTap: () {
              setState(() {
                _expandedSlots[day] = !isExpanded;
              });
            },
            child: Padding(
              padding: const EdgeInsets.only(left: 6, top: 4),
              child: Icon(
                isExpanded
                    ? Icons.keyboard_arrow_up
                    : Icons.keyboard_arrow_down,
                size: 26,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
      ],
    );
  }

  // ================= LOGIC =================
  List<String> _generateSlots(TimeOfDay from, TimeOfDay to, int duration) {
    final slots = <String>[];
    DateTime start = DateTime(0, 0, 0, from.hour, from.minute);
    DateTime end = DateTime(0, 0, 0, to.hour, to.minute);

    while (start.add(Duration(minutes: duration)).isBefore(end) ||
        start.add(Duration(minutes: duration)).isAtSameMomentAs(end)) {
      final next = start.add(Duration(minutes: duration));
      slots.add("${_fmt(start)} - ${_fmt(next)}");
      start = next;
    }
    return slots;
  }

  // ================= HELPERS =================
  Widget _timeBox(
    String label,
    TimeOfDay? time,
    bool isDark,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade50,
          border: Border.all(
            color: isDark ? Colors.white24 : Colors.grey.shade300,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            /// Label
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),

            const Spacer(),

            /// Time
            Text(
              time?.format(context) ?? "--:--",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _durationChip(DaySchedule s, int value) {
    return ChoiceChip(
      label: Text("$value min", style: const TextStyle(fontSize: 11.5)),
      selected: s.duration == value,
      selectedColor: Colors.blue,
      labelStyle: TextStyle(
        color: s.duration == value
            ? Colors.white
            : Theme.of(context).textTheme.bodyMedium!.color,
      ),
      onSelected: (_) {
        if (_mode == ScheduleMode.view) return;

        if (s.from != null && s.to != null) {
          final fromMin = s.from!.hour * 60 + s.from!.minute;
          final toMin = s.to!.hour * 60 + s.to!.minute;
          final totalMinutes = toMin - fromMin;

          if (totalMinutes % value != 0) {
            Fluttertoast.showToast(
              msg: "Duration must divide total time exactly",
            );
            return;
          }
        }

        setState(() => s.duration = value);
      },
    );
  }

  BoxDecoration _cardDecoration(bool isDark) {
    return BoxDecoration(
      color: isDark
          ? const Color(0xFF1E293B).withOpacity(0.95)
          : Colors.white.withOpacity(0.95),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: isDark ? Colors.white24 : Colors.grey.shade300),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.12),
          blurRadius: 12,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }

  Widget _customDurationChip(DaySchedule s) {
    final isSelected = s.duration != 15 && s.duration != 30;

    return ChoiceChip(
      avatar: isSelected ? null : const Icon(Icons.add, size: 18),
      label: Text(isSelected ? "${s.duration} min" : ""),
      selected: isSelected,
      selectedColor: Colors.blue,
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        color: isSelected
            ? Colors.white
            : Theme.of(context).textTheme.bodyMedium!.color,
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) {
        if (_mode == ScheduleMode.view) return;
        _showCustomDurationDialog(s);
      },
    );
  }

  //

  String _fmt(DateTime d) =>
      "${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}";

  // ================= SAVE =================
  Widget _saveButton(BuildContext context) {
    final isEdit = _mode == ScheduleMode.edit;

    return SizedBox(
      width: double.infinity,
      height: 44,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),

        // 🔒 disable button while saving
        onPressed: _isSaving ? null : _saveSchedule,

        child: _isSaving
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ) //
            : Text(
                isEdit ? "UPDATE SCHEDULE" : "SAVE SCHEDULE",
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }
}
