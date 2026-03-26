import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:table_calendar/table_calendar.dart';
import '../service/doctor_leave_service.dart';
import '../service/doctor_leave_info_service.dart';
import '../session_manager.dart';
import 'doctor_leave_status_screen.dart';

class DoctorLeaveScreen extends StatefulWidget {
  const DoctorLeaveScreen({super.key});

  @override
  State<DoctorLeaveScreen> createState() => _DoctorLeaveScreenState();
}

class _DoctorLeaveScreenState extends State<DoctorLeaveScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _rangeStart;
  DateTime? _rangeEnd;
  RangeSelectionMode _rangeSelectionMode = RangeSelectionMode.toggledOn;

  bool _isSaving = false;
  bool _loadingLeaves = false;

  final DoctorLeaveInfoService _leaveInfoService = DoctorLeaveInfoService();

  final Set<DateTime> _existingLeaveDates = {};

  @override
  void initState() {
    super.initState();
    _loadMonthLeaves(_focusedDay);
  }

  /// ===============================
  /// LOAD EXISTING LEAVES
  /// ===============================
  Future<void> _loadMonthLeaves(DateTime month) async {
    final doctorId = await SessionManager.getDoctorId();
    if (doctorId == null || doctorId.isEmpty) return;

    setState(() => _loadingLeaves = true);

    try {
      final firstDay = DateTime(month.year, month.month, 1);
      final lastDay = DateTime(month.year, month.month + 1, 0);

      String format(DateTime d) =>
          "${d.day.toString().padLeft(2, '0')}/"
          "${d.month.toString().padLeft(2, '0')}/"
          "${d.year}";

      final response = await _leaveInfoService.getDoctorLeaveInfo(
        doctorId: doctorId,
        fromDate: format(firstDay),
        toDate: format(lastDay),
      );

      _existingLeaveDates.clear();

      for (var item in response) {
        final from = _parseDate(item["FromDate"]);
        final to = _parseDate(item["ToDate"]);

        for (
          DateTime d = from;
          !d.isAfter(to);
          d = d.add(const Duration(days: 1))
        ) {
          _existingLeaveDates.add(d);
        }
      }
    } catch (_) {
      Fluttertoast.showToast(msg: "Failed to load leave data");
    }

    setState(() => _loadingLeaves = false);
  }

  DateTime _parseDate(String date) {
    final parts = date.split("/");
    return DateTime(
      int.parse(parts[2]),
      int.parse(parts[1]),
      int.parse(parts[0]),
    );
  }

  bool _isExistingLeave(DateTime day) {
    return _existingLeaveDates.any((d) => isSameDay(d, day));
  }

  bool _doesRangeOverlap(DateTime? start, DateTime? end) {
    if (start == null) return false;

    end ??= start;
//
    for (
      DateTime d = start;
      !d.isAfter(end);
      d = d.add(const Duration(days: 1))
    ) {
      if (_isExistingLeave(d)) {
        return true;
      }
    }

    return false;
  }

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

    return Container(
      decoration: BoxDecoration(gradient: gradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          title: const Text(
            "APPLY LEAVE",
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                final updated = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const DoctorLeaveStatusScreen(),
                  ),
                );

                if (updated == true) {
                  _loadMonthLeaves(_focusedDay);
                }
              },
              child: const Text(//
                "View Applied Leaves",
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _calendarCard(isDark),
          ),
        ),
      ),
    );
  }

  Widget _calendarCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,

        borderRadius: BorderRadius.circular(20),

        /// 🏥 Medical Soft Blue Border
        border: Border.all(
          width: 1.4,
          color: isDark
              ? Colors.blueGrey.shade700
              : const Color(0xFFBFDFF5), // soft clinical blue
        ),

        /// Soft Elevation
        boxShadow: [
          BoxShadow(
            color: Colors.blueGrey.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          /// ===== CALENDAR WRAPPER =====
          Container(
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF111827)
                  : const Color(0xFFF8FBFF), // very light medical blue

              borderRadius: BorderRadius.circular(16),

              border: Border.all(
                width: 1,
                color: isDark
                    ? Colors.white.withOpacity(0.05)
                    : const Color(0xFFD6EAF8),
              ),
            ),
            padding: const EdgeInsets.all(12),

            child: TableCalendar(
              firstDay: DateTime.now(),
              lastDay: DateTime(2100),
              focusedDay: _focusedDay,

              rangeStartDay: _rangeStart,
              rangeEndDay: _rangeEnd,
              rangeSelectionMode: _rangeSelectionMode,

              onPageChanged: (focusedDay) {
                _focusedDay = focusedDay;
                _loadMonthLeaves(focusedDay);
              },

              onRangeSelected: (start, end, focusedDay) {
                if (_doesRangeOverlap(start, end)) {
                  Fluttertoast.showToast(
                    msg: "Selected range contains already applied leave dates",
                  );

                  setState(() {
                    _rangeStart = null;
                    _rangeEnd = null;
                  });

                  return;
                }

                setState(() {
                  _focusedDay = focusedDay;
                  _rangeStart = start;
                  _rangeEnd = end;
                });
              },

              /// ✅ Disable Past + Existing Leave
              enabledDayPredicate: (day) {
                if (day.isBefore(
                  DateTime.now().subtract(const Duration(days: 1)),
                )) {
                  return false;
                }

                if (_isExistingLeave(day)) {
                  return false;
                }

                return true;
              },

              headerStyle: HeaderStyle(
                titleCentered: true,
                formatButtonVisible: false,
                titleTextStyle: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),

              calendarStyle: CalendarStyle(
                outsideDaysVisible: false,

                /// ✅ Today = Only Border (No White Background)
                todayDecoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.blue.shade600, width: 1.8),
                  color: Colors.transparent, // remove white fill
                ),

                todayTextStyle: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w600,
                ),

                rangeHighlightColor: Colors.red.withOpacity(0.2),

                rangeStartDecoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),

                rangeEndDecoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),

                defaultTextStyle: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w500,
                ),

                weekendTextStyle: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w500,
                ),
              ),

              /// ⭐ Custom Builder For Disabled Days
              calendarBuilders: CalendarBuilders(
                disabledBuilder: (context, day, focusedDay) {
                  /// If disabled because of existing leave
                  if (_isExistingLeave(day)) {
                    return Container(
                      margin: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.grey.shade700
                            : Colors.grey.shade300,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${day.day}',
                        style: TextStyle(
                          color: isDark ? Colors.white70 : Colors.black54,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }

                  /// Past dates default disabled style
                  return Center(
                    child: Text(
                      '${day.day}',
                      style: TextStyle(
                        color: isDark ? Colors.white38 : Colors.grey.shade400,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          const SizedBox(height: 20),

          if (_loadingLeaves) const CircularProgressIndicator(),

          const SizedBox(height: 20),

          /// APPLY BUTTON (UNCHANGED)
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _isSaving ? null : _saveLeave,
              child: _isSaving
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text(
                      "APPLY LEAVE",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveLeave() async {
    if (_rangeStart == null) {
      Fluttertoast.showToast(msg: "Please select leave date");
      return;
    }

// If only one day selected → make end same as start
    final start = _rangeStart!;
    final end = _rangeEnd ?? _rangeStart!;

    final confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.orange,
                  size: 40,
                ),
                const SizedBox(height: 12),
                const Text(
                  "Confirm Leave",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  "Your appointments during this period will be cancelled.\n\nDo you want to continue?",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 20),

                Row(
                  children: [
                    /// NO BUTTON
                    Expanded(
                      child: SizedBox(
                        height: 40,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey.shade400,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: () {
                            Navigator.pop(context, false);
                          },
                          child: const Text(
                            "Cancel",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 10),

                    /// YES BUTTON
                    Expanded(
                      child: SizedBox(
                        height: 40,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: () {
                            Navigator.pop(context, true);
                          },
                          child: const Text(
                            "Yes, Apply",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
        );
      },
    );

    if (confirm != true) return;

    setState(() => _isSaving = true);

    try {
      final doctorId = await SessionManager.getDoctorId();

      if (doctorId == null || doctorId.isEmpty) {
        Fluttertoast.showToast(msg: "Doctor ID not found");
        setState(() => _isSaving = false);
        return;
      }

      String format(DateTime d) =>
          "${d.day.toString().padLeft(2, '0')}/"
              "${d.month.toString().padLeft(2, '0')}/"
              "${d.year}";

      await DoctorLeaveService().markDoctorNotAvailable(
        doctorId: doctorId,
        fromDate: format(start),
        toDate: format(end),
        flag: "I",
      );

      Fluttertoast.showToast(msg: "Leave applied successfully");

      _loadMonthLeaves(_focusedDay);
    } catch (_) {
      Fluttertoast.showToast(msg: "Failed to apply leave");
    }

    setState(() => _isSaving = false);
  }
}
