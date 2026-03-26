import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api/app_logger.dart';
import '../api/doctor_appointmentschedule_service.dart';
import '../api/doctor_workingschedule_service.dart';
import '../api/pet_info_service.dart';
import '../api/petappointmentO_service.dart';
import '../service/doctor_leave_info_service.dart';
import '../session_manager.dart';
import '../theme_notifier.dart';
import 'dart:io';
import 'owner_allappointment_screen.dart';

class DoctorDetailScreen extends StatefulWidget {
  final Map<String, String> doctor;
  final BookingModel? rescheduleData;

  const DoctorDetailScreen({
    super.key,
    required this.doctor,
    this.rescheduleData,
  });

  bool get isReschedule => rescheduleData != null;

  @override
  State<DoctorDetailScreen> createState() => _DoctorDetailScreenState();
}

class _DoctorDetailScreenState extends State<DoctorDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Map<String, String> _doctor;

  DateTime? _selectedDate;

  //String? _selectedSlot;
  DoctorAppointmentSlot? _selectedSlot;
  DoctorAppointmentSlot? _originalSlot;

  bool _bookingLoading = false;
  bool _hasDoctorSchedule = false;

  int _slotRequestId = 0;

  int _leaveRequestId = 0;

  final PetAppointmentService _appointmentService = PetAppointmentService();
  final DoctorWorkingScheduleService _workingScheduleService =
      DoctorWorkingScheduleService();

  final DoctorAppointmentScheduleService _appointmentScheduleService =
      DoctorAppointmentScheduleService();

  List<DoctorWorkingSchedule> _workingDays = [];
  List<DoctorAppointmentSlot> _allSlots = [];
  List<DoctorAppointmentSlot> _filteredSlots = [];

  bool _loadingSchedule = true;

  final PetListService _petListService = PetListService();

  List<Map<String, dynamic>> _pets = [];
  Map<String, dynamic>? _selectedPet;

  bool _loadingPets = true;

  final DoctorLeaveInfoService _leaveInfoService = DoctorLeaveInfoService();

  final Set<DateTime> _leaveDates = {};
  int? _loadedLeaveMonth;
  int? _loadedLeaveYear;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadDoctorSchedule();
    _loadPets();

    _loadMonthLeaves(DateTime.now());

    // if (widget.isReschedule) {
    //   // _initReschedule();
    //   // _loadDoctorProfile(); // 🔥 THIS FIXES IMAGE
    // }
    // 🔁 RESCHEDULE MODE
    if (widget.isReschedule) {
      final booking = widget.rescheduleData!;

      // open appointment tab directly
      _tabController.index = 1;

      // preselect date
      _selectedDate = DateFormat("dd/MM/yy").parse(booking.bookingDate);

      // preselect slot
      //_selectedSlot = booking.slot;

      // preselect pet (lock later)
      _selectedPet = {"PetID": booking.petId, "PetName": booking.petName};
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadMonthLeaves(DateTime month) async {
    final int currentRequest = ++_leaveRequestId;

    final doctorId = widget.doctor['doctorId'];
    if (doctorId == null) return;

    // Prevent reloading same month
    if (_loadedLeaveMonth == month.month && _loadedLeaveYear == month.year) {
      return;
    }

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

      // 🚫 Ignore if this is NOT latest request
      if (!mounted || currentRequest != _leaveRequestId) return;

      _leaveDates.clear();

      for (var item in response) {
        final from = DateFormat("dd/MM/yyyy").parse(item["FromDate"]);
        final to = DateFormat("dd/MM/yyyy").parse(item["ToDate"]);

        for (
          DateTime d = from;
          !d.isAfter(to);
          d = d.add(const Duration(days: 1))
        ) {
          _leaveDates.add(DateTime(d.year, d.month, d.day));
        }
      }

      _loadedLeaveMonth = month.month;
      _loadedLeaveYear = month.year;

      logger.i("✅ Month leave cached: ${_leaveDates.length} days");
    } catch (e) {
      if (!mounted || currentRequest != _leaveRequestId) return;
      logger.e("❌ Failed to load month leave: $e");
    }
  }

  Future<void> _loadDoctorSchedule() async {
    try {
      final doctorId = widget.doctor['doctorId'];

      if (doctorId == null || doctorId.isEmpty) {
        throw Exception("DoctorID not found in passed doctor map");
      }

      setState(() {
        _workingDays.clear();
        _filteredSlots.clear();
        _hasDoctorSchedule = false;
        _selectedDate = null;
        _selectedSlot = null;
        _loadingSchedule = true;
      });

      logger.i("Fetching working schedule for DoctorID=$doctorId");

      final working = await _workingScheduleService.getDoctorWorkingSchedule(
        doctorId: doctorId,
      );

      if (working.isEmpty) {
        logger.w("No working schedule found for doctor $doctorId");
        setState(() {
          _hasDoctorSchedule = false;
          _loadingSchedule = false;
        });
        return;
      }

      setState(() {
        _workingDays = working;
        _hasDoctorSchedule = true;
        _loadingSchedule = false;
      });

      // final enabledDays = _enabledWeekdays();
      // final today = DateTime.now();
      //
      // if (enabledDays.contains(today.weekday)) {
      //   _selectedDate = today;
      //   await _filterSlotsForDay(today);
      // }
    } catch (e) {
      logger.e("Schedule loading failed: $e");
      setState(() {
        _hasDoctorSchedule = false;
        _loadingSchedule = false;
      });
    }
  }

  Future<void> _loadPets() async {
    try {
      final ownerId = await SessionManager.getOwnerId();

      final pets = await _petListService.getPetsByOwnerID(
        int.parse(ownerId.toString()),
      );

      final activePets = pets.where((p) {
        return p["Status"]?.toString().toUpperCase() == "Y";
      }).toList();

      Map<String, dynamic>? selected;

      if (widget.isReschedule) {
        try {
          selected = activePets.firstWhere(
            (p) => p["PetID"].toString() == widget.rescheduleData!.petId,
          );
        } catch (_) {
          selected = null;
        }
      }
      setState(() {
        _pets = activePets;

        if (widget.isReschedule) {
          _selectedPet = selected; // keep existing reschedule behavior
        } else if (activePets.length == 1) {
          _selectedPet = activePets.first; // ✅ auto select single pet
        } else {
          _selectedPet = null; // show hint for multiple pets
        }

        _loadingPets = false;
      });
      // setState(() {
      //   _pets = activePets;
      //   _selectedPet = selected;
      //   _loadingPets = false;
      // });
    } catch (e) {
      logger.e("Failed to load pets: $e");
      _loadingPets = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeNotifier>().isDark;

    final gradient = LinearGradient(
      colors: isDark
          ? const [Color(0xFF0F1724), Color(0xFF122231)]
          : const [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );

    return Container(
      decoration: BoxDecoration(gradient: gradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,

        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new),
            onPressed: () => Navigator.pop(context),
          ),
        ), //

        body: SafeArea(
          child: Column(
            children: [
              _headerWithTabs(isDark),

              const SizedBox(height: 40),

              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [_detailsTab(isDark), _appointmentTab()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _headerWithTabs(bool isDark) {
    final experience =
        widget.doctor['experience'] ?? widget.rescheduleData?.experience ?? "0";
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // 🔹 DOCTOR INFO CARD (TRANSPARENT + TALLER)
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 8),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 30),
          height: 250,
          // 🔥 INCREASE HEIGHT
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withOpacity(0.12)
                : Colors.white.withOpacity(0.75),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.10),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // LEFT TEXT
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (widget.doctor['doctorName'] ?? '').toUpperCase(),
                      // 🔥 UPPERCASE
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.6,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "VETERINARY DOCTOR",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white70 : Colors.black,
                      ),
                    ),
                    const SizedBox(height: 8),

                    Text(
                      "$experience YEARS EXPERIENCE",
                      style: TextStyle(
                        fontSize: 15,
                        color: isDark ? Colors.white60 : Colors.black,
                      ),
                    ),
                    // Text(
                    //   "${widget.doctor['experience']} YEARS EXPERIENCE",
                    //   style: TextStyle(
                    //     fontSize: 15,
                    //     color:
                    //     isDark ? Colors.white60 : Colors.black45,
                    //   ),
                    // ),
                  ],
                ),
              ),

              const SizedBox(width: 14),

              // RIGHT IMAGE
              Container(
                width: 150,
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.blue.shade100,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: _doctorImage(),
                ),
              ),
            ],
          ),
        ),

        // 🔹 OVERLAPPING TABS
        Positioned(
          bottom: -26, // 🔥 LESS GAP BELOW CARD
          left: 28,
          right: 28,
          child: _overlappingTabs(isDark),
        ),
      ],
    );
  }

  Widget _overlappingTabs(bool isDark) {
    return Container(
      height: 54,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.90),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 14),
        ],
      ),
      child: TabBar(
        controller: _tabController,
        indicatorSize: TabBarIndicatorSize.tab,
        // 🔥 LONG BLUE
        indicator: BoxDecoration(
          color: Colors.blue,
          borderRadius: BorderRadius.circular(22),
        ),
        labelColor: Colors.white,
        unselectedLabelColor: Colors.black,
        labelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        tabs: const [
          Tab(child: Center(child: Text("Details"))),
          Tab(child: Center(child: Text("Book Appointments"))),
        ],
      ),
    );
  }

  bool _isPastSlot(DateTime selectedDate, DoctorAppointmentSlot slot) {
    final now = DateTime.now();

    // If selected date is NOT today → slot is valid
    final isToday =
        selectedDate.year == now.year &&
        selectedDate.month == now.month &&
        selectedDate.day == now.day;

    if (!isToday) return false;

    // 🚨 SAFE CHECK
    if (slot.fromTime.isEmpty) return false;

    try {
      final slotStart = DateFormat("HH:mm").parse(slot.fromTime);

      final slotDateTime = DateTime(
        now.year,
        now.month,
        now.day,
        slotStart.hour,
        slotStart.minute,
      );

      return slotDateTime.isBefore(now);
    } catch (e) {
      logger.e("Invalid time format: ${slot.fromTime}");
      return false;
    }
  }

  Widget _doctorImage() {
    final String? hexImage = widget.doctor['photo'];
    final String gender = (widget.doctor['gender'] ?? '')
        .toString()
        .toUpperCase();

    // 🧠 Gender fallback
    final String fallbackAsset = gender == "F" || gender == "FEMALE"
        ? "assets/femaledoc.png"
        : "assets/maledoc.png";

    // ✅ NO IMAGE → fallback
    if (hexImage == null || hexImage.isEmpty) {
      return Image.asset(fallbackAsset, fit: BoxFit.cover);
    }

    // ✅ IMAGE EXISTS → render safely
    try {
      return Image.memory(
        _hexToBytes(hexImage),
        fit: BoxFit.cover,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium, // ⚡ faster than high
      );
    } catch (_) {
      // 🚨 corrupt hex → fallback
      return Image.asset(fallbackAsset, fit: BoxFit.cover);
    }
  }

  Widget _detailsTab(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _glassCard(
            isDark,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _row(Icons.person, "Gender", widget.doctor['gender'], isDark),
                _row(
                  Icons.mobile_friendly,
                  "Phone No",
                  _safeValue(widget.doctor['phonenumber']),
                  isDark,
                ),
                // _row(Icons.mobile_friendly, "Mobile", widget.doctor['phonenumber'] ?? 'NA', isDark),
                _row(Icons.email, "Email", widget.doctor['email'], isDark),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _clinicCard(isDark),
        ],
      ),
    );
  }

  String _safeValue(dynamic value) {
    if (value == null) return "N/A";

    final str = value.toString().trim();

    if (str.isEmpty || str.toLowerCase() == "null" || str == "-") {
      return "N/A";
    }

    return str;
  }

  Widget _clinicCard(bool isDark) {
    return _glassCard(
      isDark,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Clinic Address",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          _infoRow(Icons.location_on, widget.doctor['clinicAddress']),
          _infoRow(Icons.location_city, widget.doctor['city']),
          _infoRow(Icons.map, widget.doctor['state']),
          _infoRow(Icons.markunread_mailbox, widget.doctor['zipCode']),
          _infoRow(Icons.phone, widget.doctor['mobileNo']),

          const SizedBox(height: 18),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              icon: const Icon(
                Icons.map_outlined,
                color: Colors.blue,
                size: 20,
              ),
              label: const Text(
                "OPEN LOCATION ON MAPS",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),
              onPressed: () => _openMap(context),
            ),
          ),
          const SizedBox(height: 5),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.phone, color: Colors.blue, size: 20),
              label: const Text(
                "Contact Clinic",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),
              onPressed: () => _opendialpad(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String? value) {
    if (value == null || value.isEmpty) return const SizedBox();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.blue),
          const SizedBox(width: 10),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 15))),
        ],
      ),
    );
  }

  Future<void> _openMap(BuildContext context) async {
    final lat = widget.doctor['latitude']?.trim();
    final lng = widget.doctor['longitude']?.trim();
    final address = widget.doctor['clinicAddress']?.trim();

    // 🚫 HARD VALIDATION
    if (lat == null ||
        lng == null ||
        lat.isEmpty ||
        lng.isEmpty ||
        address == null ||
        address.isEmpty) {
      Fluttertoast.showToast(
        msg: "No address found for direction",
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: Colors.black87,
        textColor: Colors.white,
      );
      return;
    }

    final googleUrl = Uri.parse(
      "https://www.google.com/maps/search/?api=1&query=$lat,$lng",
    );
    final appleUrl = Uri.parse("http://maps.apple.com/?q=$lat,$lng&ll=$lat,$lng");

    try {
      if (Platform.isIOS && await canLaunchUrl(appleUrl)) {
        await launchUrl(appleUrl);
      } else if (await canLaunchUrl(googleUrl)) {
        await launchUrl(googleUrl, mode: LaunchMode.externalApplication);
      } else {
        Fluttertoast.showToast(
          msg: "Unable to open maps",
          backgroundColor: Colors.black87,
          textColor: Colors.white,
        );
      }
    } catch (e) {
      Fluttertoast.showToast(
        msg: "Unable to open maps",
        backgroundColor: Colors.black87,
        textColor: Colors.white,
      );
    }
  }

  Widget _appointmentTab() {
    if (_loadingSchedule) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!_hasDoctorSchedule) {
      return Center(
        child: Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Text(
            "No schedule is found.\nKindly contact the clinic.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.red,
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Select Pet",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),

          // if (_loadingPets)
          //   const CircularProgressIndicator()
          // else
          //   DropdownButtonFormField<Map<String, dynamic>>(
          //     value: _selectedPet,
          //     hint: const Text("Select Pet"),
          //     items: _pets.map((pet) {
          //       return DropdownMenuItem(
          //         value: pet,
          //         child: Text(pet["PetName"]),
          //       );
          //     }).toList(),
          //     onChanged: (v) => setState(() => _selectedPet = v),
          //   ),
          if (_loadingPets)
            const CircularProgressIndicator()
          else
            DropdownButtonFormField<Map<String, dynamic>>(
              value: _selectedPet,
              hint: const Text("Select Pet"),
              items: _pets.map((pet) {
                return DropdownMenuItem(
                  value: pet,
                  child: Text(pet["PetName"]),
                );
              }).toList(),
              onChanged: (v) => setState(() => _selectedPet = v),
            ),

          const SizedBox(height: 12),

          _calendarSelector(),

          if (_selectedDate != null) ...[
            const SizedBox(height: 16),

            if (_filteredSlots.isEmpty)
              const Text(
                "No time slots available for this date",
                style: TextStyle(color: Colors.red),
              )
            else
              _buildGroupedSlots(),
          ],

          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed:
                  (_selectedPet == null ||
                      _selectedDate == null ||
                      _selectedSlot == null)
                  ? null
                  : _submitAppointment,
              child: Text(
                widget.isReschedule ? "Update Appointment" : "Book Appointment",
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupedSlots() {
    final Map<String, List<DoctorAppointmentSlot>> groupedSlots = {};

    for (var slot in _filteredSlots) {
      final type = slot.scheduletype.trim().toLowerCase();
      groupedSlots.putIfAbsent(type, () => []).add(slot);
    }

    // 🔥 Ensure Morning first, then Evening
    final orderedKeys = groupedSlots.keys.toList()
      ..sort((a, b) {
        if (a == "morning") return -1;
        if (b == "morning") return 1;
        if (a == "evening") return -1;
        if (b == "evening") return 1;
        return a.compareTo(b);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: orderedKeys.map((scheduleType) {
        final slots = groupedSlots[scheduleType]!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),

            Text(
              scheduleType.toUpperCase(),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: slots.map((slot) {
                final isPast =
                    _selectedDate != null && _isPastSlot(_selectedDate!, slot);

                return ChoiceChip(
                  label: Text("${slot.fromTime} - ${slot.toTime}"),
                  selected: _selectedSlot == slot,
                  onSelected: isPast
                      ? null
                      : (_) {
                          setState(() => _selectedSlot = slot);
                        },
                  disabledColor: Colors.grey.withOpacity(0.25),
                );
              }).toList(),
            ),
          ],
        );
      }).toList(),
    );
  }

  Future<void> _submitAppointment() async {
    final ownerIdStr = await SessionManager.getOwnerId();
    final doctorIDstr = await SessionManager.getDoctorId();
    final int appointmentId = widget.isReschedule
        ? int.parse(widget.rescheduleData!.appointmentId)
        : 0;

    if (_selectedDate == null || _selectedSlot == null) {
      Fluttertoast.showToast(msg: "Please select date & time");
      return;
    }
    if (_selectedPet == null) {
      Fluttertoast.showToast(msg: "Please select a pet");
      return;
    }

    try {
      setState(() => _bookingLoading = true);

      // FORMAT DATE & TIME
      final appointmentDate = DateFormat("dd/MM/yyyy").format(_selectedDate!);

      // final appointmentTime =
      // DateFormat("HH:mm").format(
      //   DateFormat("hh:mm a").parse(_selectedSlot!),
      // );
      //final appointmentTime = _selectedSlot!;
      final appointmentTime = _selectedSlot!.fromTime;
      final toTime = _selectedSlot!.toTime;

      logger.i("""
      📅 Booking Appointment
      OwnerID : ${ownerIdStr.toString()}
      PetID   : ${_selectedPet!["PetID"].toString()}
     DoctorID: ${widget.doctor['doctorId']}
      Date    : $appointmentDate
      Time    : $appointmentTime
      totime: $toTime
      appointmentid : $appointmentId
      
      flag      :${widget.isReschedule ? "U" : "I"}
      """);

      final result = await _appointmentService.submitAppointment(
        ownerId: ownerIdStr.toString(),
        petId: _selectedPet!["PetID"].toString(),
        doctorId: widget.doctor['doctorId']!,
        appointmentDate: appointmentDate,
        appointmentTime: appointmentTime,
        totime: toTime,
        appointmentid: appointmentId,
        flag: widget.isReschedule ? "U" : "I", // 🔥 KEY LINE
      );
      logger.i("✅ Appointment API Response: $result");

      Fluttertoast.showToast(msg: result);
      // 🔙 GO BACK AFTER UPDATE
      if (widget.isReschedule) {
        Fluttertoast.showToast(msg: result);
        Navigator.pop(context);
      }

      // RESET UI
      setState(() {
        _selectedDate = null;
        _selectedSlot = null;
      });
    } catch (e) {
      logger.e("❌ Appointment Booking Failed: $e");
      Fluttertoast.showToast(msg: "Failed to book appointment");
    } finally {
      setState(() => _bookingLoading = false);
    }
  }

  Uint8List _hexToBytes(String hex) {
    final cleaned = hex.replaceAll(RegExp(r'[^0-9a-fA-F]'), '');
    final result = Uint8List(cleaned.length ~/ 2);

    for (int i = 0; i < cleaned.length; i += 2) {
      result[i ~/ 2] = int.parse(cleaned.substring(i, i + 2), radix: 16);
    }
    return result;
  }

  Widget _calendarSelector() {
    if (_loadingSchedule) {
      return const Center(child: CircularProgressIndicator());
    }

    final enabledDays = _enabledWeekdays();

    // 🔴 NO WORKING DAYS → NO CALENDAR
    if (enabledDays.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            "No appointment schedule available",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.red,
            ),
          ),
        ),
      );
    }

    // ✅ SAFE INITIAL DATE
    // final DateTime safeInitialDate =
    //     _selectedDate != null && enabledDays.contains(_selectedDate!.weekday)
    //     ? _selectedDate!
    //     : _nextAvailableDate(enabledDays);
    final DateTime safeInitialDate =
    _selectedDate != null && enabledDays.contains(_selectedDate!.weekday)
        ? _selectedDate!
        : _nextAvailableDate(enabledDays);

// 🔥 ensure first available date loads slots
    if (_selectedDate == null) {
      _selectedDate = safeInitialDate;

      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await _loadMonthLeaves(safeInitialDate);
        _filterSlotsForDay(safeInitialDate);
      });
    }

    return SizedBox(
      height: 260,
      child: CalendarDatePicker(
        initialDate: safeInitialDate,
        firstDate: DateTime.now(),
        lastDate: DateTime.now().add(const Duration(days: 60)),

        selectableDayPredicate: (date) {
          final checkDate = DateTime(date.year, date.month, date.day);

          // 🚫 doctor leave
          if (_leaveDates.contains(checkDate)) {
            return false;
          }

          // 🚫 not working day
          if (!enabledDays.contains(date.weekday)) {
            return false;
          }

          return true;
        },

        // ✅ LOAD LEAVE WHEN MONTH CHANGES
        onDisplayedMonthChanged: (month) async {
          await _loadMonthLeaves(month);
          if (mounted) setState(() {});
        },

        onDateChanged: (date) async {
          setState(() {
            _selectedDate = date;
            _selectedSlot = null;
          });

          await _loadMonthLeaves(date); // optional but safe
          _filterSlotsForDay(date);
        },
      ),
    );
  }

  DateTime _nextAvailableDate(Set<int> enabledWeekdays) {
    DateTime date = DateTime.now();

    for (int i = 0; i < 60; i++) {
      if (enabledWeekdays.contains(date.weekday)) {
        return date;
      }
      date = date.add(const Duration(days: 1));
    }

    // Fallback (should never happen)
    return DateTime.now();
  }

  Set<int> _enabledWeekdays() {
    final map = {
      "Monday": DateTime.monday,
      "Tuesday": DateTime.tuesday,
      "Wednesday": DateTime.wednesday,
      "Thursday": DateTime.thursday,
      "Friday": DateTime.friday,
      "Saturday": DateTime.saturday,
      "Sunday": DateTime.sunday,
    };

    return _workingDays.map((e) => map[e.workingDay]).whereType<int>().toSet();
  }

  Future<void> _filterSlotsForDay(DateTime date) async {
    final int currentRequest = ++_slotRequestId;

    final dayName = DateFormat('EEEE').format(date);
    final appDate = DateFormat("dd/MM/yyyy").format(date);

    final checkDate = DateTime(date.year, date.month, date.day);

    // 🚫 LEAVE CHECK
    if (_leaveDates.contains(checkDate)) {
      if (!mounted || currentRequest != _slotRequestId) return;

      setState(() {
        _filteredSlots = [];
      });

      Fluttertoast.showToast(
        msg: "Doctor is on leave. Select another date.",
        backgroundColor: Colors.red,
        textColor: Colors.white,
      );
      return;
    }

    try {
      final slots = await _appointmentScheduleService
          .getDoctorAppointmentSchedule(
            doctorId: widget.doctor['doctorId']!,
            workingDay: dayName,
            appdate: appDate,
          );

      // 🚫 Ignore outdated responses
      if (!mounted || currentRequest != _slotRequestId) return;

      setState(() {
        _filteredSlots = slots;
      });
    } catch (e) {
      if (!mounted || currentRequest != _slotRequestId) return;

      setState(() => _filteredSlots = []);
    }
  }

  Widget _glassCard(bool isDark, Widget child) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.08)
            : Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _row(IconData icon, String label, String? value, bool isDark) {
    if (value == null || value.isEmpty) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.blue),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              "$label: $value",
              style: TextStyle(
                fontSize: 15,
                color: isDark ? Colors.white70 : Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _opendialpad(BuildContext context) async {
    final Uri phoneUri = Uri(scheme: 'tel', path: widget.doctor['mobileNo']);

    if (await canLaunchUrl(phoneUri)) {
      await launchUrl(phoneUri);
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Could not open dialer")));
    }
  }
}
