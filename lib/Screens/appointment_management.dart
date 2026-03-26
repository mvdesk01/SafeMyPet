import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
//import 'package:rive/rive.dart' hide LinearGradient;
import 'package:shimmer/shimmer.dart';
import '../api/doctor_appointment_service.dart';
import '../session_manager.dart';

class DoctorAppointmentScreen extends StatefulWidget {
  const DoctorAppointmentScreen({super.key});

  @override
  State<DoctorAppointmentScreen> createState() =>
      _DoctorAppointmentScreenState();
}

class _DoctorAppointmentScreenState extends State<DoctorAppointmentScreen> {
  final DoctorAppointmentApi api = DoctorAppointmentApi();

  List<TimeSlot> slots = [];
  bool loading = true;
  DateTime selectedDate = DateTime.now();
  bool _calendarTapped = false;
 // SMIBool? _isTappedInput;
  bool _isExpanded = false;
  double _tapScale = 1.0;

  @override
  void initState() {
    super.initState();
    loadAppointments();
  }

  String _formatDate(DateTime d) {
    return "${d.day.toString().padLeft(2, '0')}/"
        "${d.month.toString().padLeft(2, '0')}/"
        "${d.year}";
  }

  String _getWeekDay(DateTime date) {
    const days = [
      "Sunday",
      "Monday",
      "Tuesday",
      "Wednesday",
      "Thursday",
      "Friday",
      "Saturday"
    ];
    return days[date.weekday % 7];
  }

  Future<void> loadAppointments() async {
    setState(() => loading = true);

    try {
      final String formattedDate = _formatDate(selectedDate);
      final doctorId = await SessionManager.getDoctorId();
      if (doctorId == null) return;

      final schedule =
      await api.fetchSchedule(doctorId, _getWeekDay(selectedDate));

      // If API returns empty schedule → show "No Schedule"
      final filteredSchedule = schedule.where((s) {
        final from = (s["FromTime"] ?? "").toString();
        final to = (s["ToTime"] ?? "").toString();
        return from.isNotEmpty && to.isNotEmpty;
      }).toList();

      if (filteredSchedule.isEmpty) {
        slots = [];
        setState(() => loading = false);
        return;
      }

      final bookings = await api.fetchBookings(
        doctorId,
        formattedDate,
        formattedDate,
      );

      slots = mergeSlots(filteredSchedule, bookings);
    } catch (e) {
      debugPrint("Error loading appointments: $e");
      slots = [];
    } finally {
      setState(() => loading = false);
    }
  }

  List<TimeSlot> mergeSlots(
      List<Map<String, dynamic>> schedule,
      List<Map<String, dynamic>> bookings,
      )
  {
    final List<TimeSlot> slotList = schedule.map((s) {
      return TimeSlot(
        from: s["FromTime"] ?? "",
        to: s["ToTime"] ?? "",
        scheduleType: s["ScheduleType"],
      );
    }).toList();

    // 🔥 Sort bookings by time so latest comes last
    bookings.sort((a, b) =>
        a["AppointmentDateTime"].compareTo(b["AppointmentDateTime"]));

    for (final booking in bookings) {
      final String dateTime = booking["AppointmentDateTime"];
      final String bookingFrom = dateTime.split(" ").last;
      final String bookingTo = booking["ToTime"] ?? "";
      final String status = (booking["Status"] ?? "").toString().toLowerCase();

      for (final slot in slotList) {
        if (_isBookingForThisSlot(
          bookingFrom,
          bookingTo,
          slot.from,
          slot.to,
        )) {
          if (status == "active") {
            // ✅ SET CURRENT BOOKING
            slot.isBooked = true;
            slot.ownerName = booking["OwnerName"];
            slot.petName = booking["PetName"];
            slot.mobileNo = booking["MobileNo"];
            slot.status = "Active";
          }

          if (status == "cancel") {
            // ✅ STORE LAST CANCELLED HISTORY (WILL KEEP UPDATING)
            slot.lastCancelledOwner = booking["OwnerName"];
            slot.lastCancelledPet = booking["PetName"];
            slot.lastCancelledMobile = booking["MobileNo"];
            slot.lastCancelledTime = bookingFrom;
          }
        }
      }
    }

    return slotList;
  }

  bool _isBookingForThisSlot(
      String bookingFrom,
      String bookingTo,
      String slotFrom,
      String slotTo,
      ) {
    final bFrom = _toMinutes(bookingFrom);
    final bTo = _toMinutes(bookingTo);
    final sFrom = _toMinutes(slotFrom);
    final sTo = _toMinutes(slotTo);

    // ✅ Slot must be FULLY inside booking time
    return bFrom == sFrom && bTo == sTo;
  }


  int _toMinutes(String t) {
    final parts = t.split(":");
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  void _changeDate(int days) {
    setState(() {
      selectedDate = selectedDate.add(Duration(days: days));
    });
    HapticFeedback.lightImpact(); // subtle feedback
    loadAppointments();
  }

  Future<void> _openDatePicker() async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );

    if (picked != null) {
      setState(() {
        selectedDate = picked;
      });
      await loadAppointments();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    String? openTime;
    String? closeTime;
    String? morningOpen;
    String? morningClose;
    String? eveningOpen;
    String? eveningClose;

    if(slots.isNotEmpty) {
      openTime = slots.first.from;
      closeTime = slots.last.to;
    }

    // 🎯 Only booked or cancelled
    final filteredSlots = slots.where((s) =>
    s.isBooked || s.lastCancelledOwner != null).toList();

    final morningSlots =
    filteredSlots.where((s) => s.scheduleType?.toLowerCase() == "morning").toList();

    final eveningSlots =
    filteredSlots.where((s) => s.scheduleType?.toLowerCase() == "evening").toList();

    if (morningSlots.isNotEmpty) {
      morningOpen = slots.where((s) => s.scheduleType?.toLowerCase() == "morning").toList().first.from;
      morningClose = slots.where((s) => s.scheduleType?.toLowerCase() == "morning").toList().last.to;
    }

    if (eveningSlots.isNotEmpty) {
      eveningOpen = slots.where((s) => s.scheduleType?.toLowerCase() == "evening").toList().first.from;
      eveningClose = slots.where((s) => s.scheduleType?.toLowerCase() == "evening").toList().first.from;
    }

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
          centerTitle: true,
          title: const Text("DOCTOR APPOINTMENTS",
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
          ),
        ),
        body: Column(
          children: [
            _dayDateSwitcher(),

            if (slots.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    /// 🔹 Time Range Chips Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [

                        _infoChip(
                          icon: Icons.schedule,
                          label: "Open ${openTime ?? "--"}",
                          isDark: isDark,
                        ),

                        const SizedBox(width: 10),

                        _infoChip(
                          icon: Icons.lock_clock,
                          label: "Close ${closeTime ?? "--"}",
                          isDark: isDark,
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    /// 🔹 Slots Count
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Text(
                        "${slots.length} Slots",
                        key: ValueKey(slots.length),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          // fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: Colors.blueGrey
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            Expanded(
              child: loading
                  ? _shimmerLoader()
                  : slots.isEmpty
                  ? _noScheduleState()
                  : filteredSlots.isEmpty
                  ? _noBookingsState()
                  : RefreshIndicator(
                onRefresh: loadAppointments,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [

                      // 🌅 MORNING SECTION
                      if (morningSlots.isNotEmpty) ...[
                        _sectionHeader(
                          "Morning Slots",
                          Icons.wb_sunny,
                          openTime: morningOpen,
                          closeTime: morningClose,
                        ),
                        const SizedBox(height: 8),
                        ...List.generate(morningSlots.length, (i) {
                          final slot = morningSlots[i];

                          return TweenAnimationBuilder(
                            duration: Duration(milliseconds: 300 + (i * 80)),
                            tween: Tween<double>(begin: 0, end: 1),
                            curve: Curves.easeOut,
                            builder: (context, double value, child) {
                              return Transform.translate(
                                offset: Offset(0, 40 * (1 - value)),
                                child: Opacity(opacity: value, child: child),
                              );
                            },
                            child: _slotCard(slot),
                          );
                        }),
                      ],

                      // 🌙 EVENING SECTION
                      if (eveningSlots.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        _sectionHeader(
                          "Evening Slots",
                          Icons.nights_stay,
                          openTime: eveningOpen,
                          closeTime: eveningClose,
                        ),                        const SizedBox(height: 8),
                        ...List.generate(eveningSlots.length, (i) {
                          final slot = eveningSlots[i];

                          return TweenAnimationBuilder(
                            duration: Duration(milliseconds: 300 + (i * 80)),
                            tween: Tween<double>(begin: 0, end: 1),
                            curve: Curves.easeOut,
                            builder: (context, double value, child) {
                              return Transform.translate(
                                offset: Offset(0, 40 * (1 - value)),
                                child: Opacity(opacity: value, child: child),
                              );
                            },
                            child: _slotCard(slot),
                          );
                        }),
                      ],
                    ],
                  ),

              ),
            ),

          ],
        ),
      ),
    );
  }

  Widget _slotCard(TimeSlot slot) {
    final today = DateTime.now();
    final isPastDate = selectedDate.isBefore(
      DateTime(today.year, today.month, today.day),
    );
    final bool hasCancellationHistory = slot.lastCancelledOwner != null;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
        onTapDown: (_) => setState(() => _tapScale = 0.96),
        onTapUp: (_) => setState(() => _tapScale = 1.0),
        onTapCancel: () => setState(() => _tapScale = 1.0),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          transform: Matrix4.identity()..scale(_tapScale),
          curve: Curves.easeOutCubic,
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        margin: const EdgeInsets.only(bottom: 12),

        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: isPastDate
                ? LinearGradient(
              colors: isDark
                  ? [
                Colors.grey.shade800.withOpacity(0.6),
                Colors.grey.shade700.withOpacity(0.6)
              ]
                  : [
                Colors.grey.shade300,
                Colors.grey.shade200
              ],
            )
                : slot.isBooked
                ? LinearGradient(
              colors: isDark
                  ? [
                const Color(0xFF1E3A8A).withOpacity(0.6),
                const Color(0xFF2563EB).withOpacity(0.8)
              ]
                  : [
                const Color(0xFFE0F2FE),
                const Color(0xFFBFDBFE)
              ],
            )
                : hasCancellationHistory
                ? LinearGradient(
              colors: isDark
                  ? [
                const Color(0xFF7C2D12),
                const Color(0xFFEA580C)
              ]
                  : [
                const Color(0xFFFFEDD5),
                const Color(0xFFFED7AA)
              ],
            )
                : LinearGradient(
              colors: isDark
                  ? [
                const Color(0xFF14532D).withOpacity(0.4),
                const Color(0xFF22C55E).withOpacity(0.6)
              ]
                  : [
                const Color(0xFFDCFCE7),
                const Color(0xFFBBF7D0)
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),

          child: Opacity(
            opacity: isPastDate ? 0.6 : 1,
        child: ExpansionTile(
          tilePadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          childrenPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          onExpansionChanged: (expanded) {
            setState(() {
              _isExpanded = expanded;
            });
          },

          // 🔹 LEADING ICON
          leading: Icon(
            slot.isBooked
                ? Icons.event
                : hasCancellationHistory
                ? Icons.history
                : Icons.event_available,
            color: isPastDate
                ? Colors.grey
                : slot.isBooked
                ? (isDark ? Colors.blue.shade200 : Colors.blue)
                : hasCancellationHistory
                ? (isDark ? Colors.orange.shade200 : Colors.deepOrange)
                : (isDark ? Colors.green.shade200 : Colors.green),
          ),

          // 🔹 TITLE
          title: Text(
            "${slot.from} - ${slot.to}",
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),

          // 🔹 SUBTITLE
          subtitle: slot.isBooked
              ? Text(
            "Booked by ${slot.ownerName}",
            style: TextStyle(
              color: isDark ? Colors.white70 : Colors.black87,
            ),
          )
              : hasCancellationHistory
              ? Text(
            "Available • Previously cancelled (tap to view)",
            style: TextStyle(
              color: isDark ? Colors.white70 : Colors.black54,
            ),
          )
              : Text(
            "Available",
            style: TextStyle(
              color: isDark ? Colors.white70 : Colors.black54,
            ),
          ),

          // 🔹 TRAILING
          trailing: hasCancellationHistory
              ? AnimatedRotation(
            turns: _isExpanded ? 0.5 : 0.0,
            duration: const Duration(milliseconds: 200),
            child: Icon(
              Icons.expand_more,
              color: isDark ? Colors.white : Colors.black,
            ),
          )
              : Icon(
            slot.isBooked ? Icons.lock : Icons.check_circle,
            color: slot.isBooked
                ? (isDark ? Colors.blue.shade200 : Colors.blue)
                : (isDark ? Colors.green.shade200 : Colors.green),
          ),

          children: [
            // 🔹 CANCELLED HISTORY//
            if (hasCancellationHistory)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.orange.shade900.withOpacity(0.3)
                      : Colors.orange.shade50,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(12),
                    bottomRight: Radius.circular(12),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Recently Cancelled",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isDark
                            ? Colors.orange.shade200
                            : Colors.deepOrange,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text("Owner: ${slot.lastCancelledOwner}"),
                    Text("Pet: ${slot.lastCancelledPet}"),
                    Text("Mobile: ${slot.lastCancelledMobile ?? 'N/A'}"),
                    Text("Cancelled At: ${slot.lastCancelledTime ?? ''}"),
                  ],
                ),
              ),

            // 🔹 CURRENT ACTIVE BOOKING
            if (slot.isBooked)
              ListTile(
                title: Text(
                  "View Current Booking",
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                trailing: Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: isDark ? Colors.white : Colors.black,
                ),
                onTap: () => _showBookingDetails(slot),
              ),
          ],
        ),
        ),
      ),
      ),
        ),
    );
  }

  void _showBookingDetails(TimeSlot slot) {
    final bool isCancelled =
        slot.status?.toLowerCase() == "cancel";

    final bool isDark =
        Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark
          ? const Color(0xFF1E293B)
          : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius:
        BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Appointment Details",
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const Divider(),

            Text("Time: ${slot.from} - ${slot.to}"),
            const SizedBox(height: 8),
            Text("Owner: ${slot.ownerName}"),
            Text("Pet: ${slot.petName}"),
            Text("Mobile: ${slot.mobileNo ?? 'N/A'}"),

            const SizedBox(height: 12),

            // 🔹 STATUS BADGE (Dark Ready)
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isCancelled
                    ? (isDark
                    ? Colors.red.shade900.withOpacity(0.4)
                    : Colors.red.shade50)
                    : (isDark
                    ? Colors.blue.shade900.withOpacity(0.4)
                    : Colors.blue.shade50),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                isCancelled
                    ? "CANCELLED ❌"
                    : "CONFIRMED ✅",
                style: TextStyle(
                  color: isCancelled
                      ? (isDark
                      ? Colors.red.shade200
                      : Colors.red)
                      : (isDark
                      ? Colors.blue.shade200
                      : Colors.blue),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (slot.lastCancelledOwner != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.orange.shade900.withOpacity(0.3)
                        : Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    "Previously cancelled by ${slot.lastCancelledOwner}",
                    style: TextStyle(
                      color: isDark
                          ? Colors.orange.shade200
                          : Colors.deepOrange,
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () =>
                    Navigator.pop(context),
                child: const Text("Close"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dayDateSwitcher() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            colors: isDark
                ? [Colors.white.withOpacity(0.05), Colors.white.withOpacity(0.02)]
                : [Colors.white, Colors.blue.shade50],
          ),
          boxShadow: [
            BoxShadow(
              blurRadius: 15,
              color: Colors.black.withOpacity(0.08),
              offset: const Offset(0, 8),
            )
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [

            _animatedArrow(Icons.arrow_back_ios, () => _changeDate(-1)),

            GestureDetector(
              onTap: _openDatePicker,
              child: Row(
                children: [
                  /// 🔥 RIVE CALENDAR ICON
                  SizedBox(
                    height: 40,
                    width: 40,
                      child: Lottie.asset(
                        'assets/animation/Calender.json',
                        fit: BoxFit.contain,
                      ),
                  ),
                  const SizedBox(width: 12),

                  /// 🔥 ANIMATED DATE TEXT
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    transitionBuilder: (child, animation) =>
                        FadeTransition(opacity: animation, child: child),
                    child: Column(
                      key: ValueKey(selectedDate),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _getWeekDay(selectedDate),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          _formatDate(selectedDate),
                          style: const TextStyle(
                            color: Colors.blue,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            _animatedArrow(Icons.arrow_forward_ios, () => _changeDate(1)),
          ],
        ),
      ),
    );
  }

  Widget _animatedArrow(IconData icon, VoidCallback onTap) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTapDown: (_) => setState(() => _tapScale = 0.9),
      onTapUp: (_) => setState(() => _tapScale = 1.0),
      onTapCancel: () => setState(() => _tapScale = 1.0),
      onTap: onTap,
      child: AnimatedScale(
        scale: _tapScale,
        duration: const Duration(milliseconds: 120),
        child: Icon(
          icon,
          size: 18,
          color: isDark ? Colors.white : Colors.black,
        ),
      ),
    );
  }

  Widget _noBookingsState() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Center(
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 400),
        opacity: 1,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [

            // 🎨 Soft Icon
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark
                    ? Colors.white.withOpacity(0.05)
                    : Colors.black.withOpacity(0.05),
              ),
              child: Icon(
                Icons.event_available,
                size: 50,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),

            const SizedBox(height: 20),

            Text(
              "No Appointments for this Day",
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),

            const SizedBox(height: 8),

            Text(
              "No bookings or cancellations.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? Colors.white60 : Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _noScheduleState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: () {
              setState(() {
                _calendarTapped = !_calendarTapped;
                // _isTappedInput?.value = _calendarTapped;
              });
            },
            child: SizedBox(
              height: 180,
              width: 200,
              child:AnimatedOpacity(
                duration: const Duration(milliseconds: 500),
                opacity: 0.5,
                child: Lottie.asset(
                  'assets/animation/Calender.json',
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            "NO SCHEDULE FOR THIS DAY",
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const Text(
            "Tap the calendar or change date",
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(
      String title,
      IconData icon, {
        String? openTime,
        String? closeTime,
      })
  {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: isDark
            ? Colors.white.withOpacity(0.05)
            : Colors.black.withOpacity(0.05),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 8),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),

              if (openTime != null && closeTime != null)
                Text(
                  "Open: $openTime  •  Close: $closeTime",
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white70 : Colors.black54,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoChip({
    required IconData icon,
    required String label,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.15)
              : Colors.black.withOpacity(0.08),
        ),
        color: isDark
            ? Colors.white.withOpacity(0.05)
            : Colors.white.withOpacity(0.6),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14,
              color: isDark ? Colors.white70 : Colors.black54),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _shimmerLoader() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 5, // 5 shimmer cards
      itemBuilder: (_, i) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Shimmer.fromColors(
          baseColor: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
          highlightColor: isDark ? Colors.grey.shade700 : Colors.grey.shade100,
            child: Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
                title: Container(
                  height: 12,
                  width: 120,
                  color: Colors.white,
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Container(
                    height: 10,
                    width: 180,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class TimeSlot {
  final String from;
  final String to;
  String? scheduleType;
  bool isBooked;
  String? ownerName;
  String? petName;
  String? mobileNo;
  String? status;

  // 🔥 HISTORY OF LAST CANCELLED BOOKING
  String? lastCancelledOwner;
  String? lastCancelledPet;
  String? lastCancelledMobile;
  String? lastCancelledTime;

  TimeSlot({
    required this.from,
    required this.to,
    this.scheduleType,
    this.isBooked = false,
    this.ownerName,
    this.petName,
    this.mobileNo,
    this.status,
    this.lastCancelledOwner,
    this.lastCancelledPet,
    this.lastCancelledMobile,
    this.lastCancelledTime,
  });
}

