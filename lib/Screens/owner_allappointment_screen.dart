
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:intl/intl.dart';

import '../api/app_logger.dart';
import '../api/doctor_list_service.dart';
import '../api/owner_appointmentlist_service.dart';
import '../api/pet_info_service.dart';
import '../api/petappointmentO_service.dart';
import '../session_manager.dart';
import 'Doctordetailsscreen.dart';
//again
class OwnerBookingScreen extends StatefulWidget {
  const OwnerBookingScreen({super.key});

  @override
  State<OwnerBookingScreen> createState() => _OwnerBookingScreenState();
}

class _OwnerBookingScreenState extends State<OwnerBookingScreen> {


  bool _loading = true;

  final OwnerAppointmentService _appointmentService =
  OwnerAppointmentService();

  List<BookingModel> bookings = [];

  final PetListService _petListService = PetListService();
  final DoctorService _doctorService = DoctorService();

  List<Map<String, dynamic>> _pets = [];
  List<Map<String, dynamic>> _doctors = [];

  @override
  void initState() {
  super.initState();
  loadBookings();
  _loadReferenceData();
  }
  Future<void> loadBookings() async {
    try {
      setState(() => _loading = true);

      final ownerId = await SessionManager.getOwnerId();

      final appointments =
      await _appointmentService.getAppointmentsByOwner(
        ownerId: ownerId.toString(),
      );

      // final mapped = appointments.map((a) {
      //   return BookingModel(
      //     petName: a.petName.toUpperCase(),
      //     bookingDate: a.appointmentDate,
      //     slot: a.appointmentTime, // backend already HH:mm
      //     doctorName: a.doctorName,
      //   );
      // }).toList();
      final mapped = appointments.map((a) {
        return BookingModel(
          petName: a.petName.toUpperCase(),
          doctorName: a.doctorName,
          bookingDate: a.appointmentDate,
          totime: "",
          slot: a.appointmentTime,
          petId: a.petId.toString(),
          doctorId: a.doctorId.toString(),
          appointmentId: a.appointmentId.toString(),
          experience: a.experience.toString()
        );
      }).toList();


      setState(() {
        bookings = mapped;
      });
    } catch (e) {
      debugPrint("❌ Failed to load bookings: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to load bookings")),
      );
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _loadReferenceData() async {
    final ownerId = await SessionManager.getOwnerId();

    _pets = await _petListService.getPetsByOwnerID(
      int.parse(ownerId.toString()),
    );

    _doctors = await _doctorService.getDoctorList();
  }
  bool _isPastBooking(String dateStr) {
    DateTime bookingDate;

    if (dateStr.length == 8) {
      // dd/MM/yy
      bookingDate = DateFormat("dd/MM/yy").parse(dateStr);
    } else {
      // dd/MM/yyyy
      bookingDate = DateFormat("dd/MM/yyyy").parse(dateStr);
    }

    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);

    return bookingDate.isBefore(todayOnly);
  }

  // @override
  // Widget build(BuildContext context) {
  //   final isDark = Theme.of(context).brightness == Brightness.dark;
  //
  //   final gradient = LinearGradient(
  //     colors: isDark
  //         ? const [Color(0xFF0F1724), Color(0xFF122231)]
  //         : const [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
  //     begin: Alignment.topCenter,
  //     end: Alignment.bottomCenter,
  //   );
  //
  //   return Scaffold(
  //     appBar: AppBar(
  //       backgroundColor: Colors.transparent,
  //       elevation: 0,
  //       title: const Text(
  //         "MY BOOKINGS",
  //         style: TextStyle(fontWeight: FontWeight.w700),
  //       ),
  //       centerTitle: true,
  //     ),
  //
  //     body: Container(
  //       decoration: BoxDecoration(gradient: gradient),
  //       child: _loading
  //           ? const Center(child: CircularProgressIndicator())
  //           : bookings.isEmpty
  //           ? const Center(
  //         child: Text(
  //           "No bookings found",
  //           style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
  //         ),
  //       )
  //           : ListView.builder(
  //         padding: const EdgeInsets.all(16),
  //         itemCount: bookings.length,
  //         itemBuilder: (context, index) {
  //           return _bookingCard(bookings[index], isDark);
  //         },
  //       ),
  //     ),
  //   );
  // }
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
        backgroundColor: Colors.transparent, // 🔑 KEY
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          title: const Text(
            "MY BOOKINGS",
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        body: _buildBody(isDark),
      ),
    );
  }
  Widget _buildBody(bool isDark) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator())
          .animate()
          .fadeIn(duration: 300.ms)
          .scale(begin: const Offset(0.95, 0.95));
    }

    if (bookings.isEmpty) {
      return const Center(
        child: Text(
          "No bookings found",
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      )
          .animate()
          .fadeIn(duration: 400.ms)
          .slideY(begin: 0.1);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: bookings.length,
      itemBuilder: (context, index) {
        return _bookingCard(bookings[index], isDark)
        // 👇 stagger animation
            .animate()
            .fadeIn(delay: (80 * index).ms, duration: 400.ms)
            .slideY(begin: 0.15, curve: Curves.easeOutCubic);
      },
    );
  }


 /* Widget _bookingCard(BookingModel booking, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? Colors.white24 : Colors.grey.shade300,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _infoRow("Pet", booking.petName),
          _infoRow("Doctor", booking.doctorName.toUpperCase()),
          _infoRow("Date", booking.bookingDate),
          _infoRow("Slot", booking.slot),
          const SizedBox(height: 12),
          _actionButtons(booking),
        ],
      ),
    )
    // ✨ polish
        .animate()
        .fadeIn(duration: 300.ms)
        .scale(begin: const Offset(0.97, 0.97))
        .moveY(begin: 6);

          // const SizedBox(height: 12),
          //
          // Row(
          //   children: [
          //     Expanded(
          //       child: OutlinedButton.icon(
          //         icon: const Icon(Icons.schedule),
          //         label: const Text("RESCHEDULE"),
          //           onPressed: () {
          //             Navigator.push(
          //               context,
          //               MaterialPageRoute(
          //                 builder: (_) => DoctorDetailScreen(
          //                   doctor: {
          //                     "doctorId": booking.doctorId,
          //                     "doctorName": booking.doctorName,
          //                   },
          //                   rescheduleData: booking, // 🔥 PASS BOOKING
          //                 ),
          //               ),
          //             ).then((_) => loadBookings()); // 🔄 refresh after update
          //           },
          //       ),
          //     ),
          //     const SizedBox(width: 12),
          //     Expanded(
          //       child: ElevatedButton.icon(
          //         icon: const Icon(Icons.cancel),
          //         label: const Text("CANCEL"),
          //         style: ElevatedButton.styleFrom(
          //           backgroundColor: Colors.red,
          //         ),
          //         onPressed: () =>  _confirmCancel(booking),
          //       ),
          //     ),
          //   ],
          // ),

  }*/
  Widget _bookingCard(BookingModel booking, bool isDark) {
    final isPast = _isPastBooking(booking.bookingDate);

    return Opacity(
      opacity: isPast ? 1 : 1,
      child: Container(
        margin: const EdgeInsets.only(bottom: 18),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: Colors.white.withOpacity(0.25),
          ),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
              Colors.white.withOpacity(0.08),
              Colors.white.withOpacity(0.02),
            ]
                : [
              Colors.white.withOpacity(0.65),
              Colors.white.withOpacity(0.35),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.10),
              blurRadius: 14,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // 🐾 PET NAME (HEADER)
            Text(
              booking.petName,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),

            const SizedBox(height: 4),

            // 👨‍⚕️ DOCTOR + TIME
            Text(
              "${booking.doctorName.toUpperCase()} • ${booking.slot}",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : Colors.grey.shade700,
              ),
            ),

            const SizedBox(height: 14),
            Divider(color: Colors.white.withOpacity(0.25)),
            const SizedBox(height: 12),

            // 📅 DATE + ⏰ SLOT (CENTERED ROW)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _glassInfo(Icons.calendar_today, booking.bookingDate),
                const SizedBox(width: 20),
                _glassInfo(Icons.access_time, booking.slot),
              ],
            ),

            const SizedBox(height: 16),

            // 🚫 PAST MESSAGE
            if (isPast)
              Text(
                "This appointment has already passed\nand cannot be rescheduled.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.redAccent.withOpacity(0.9),
                ),
              ),

            // ✅ ACTIONS
            if (!isPast) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DoctorDetailScreen(
                              doctor: {
                                "doctorId": booking.doctorId,
                                "doctorName": booking.doctorName,
                                "experience":booking.experience
                              },
                              rescheduleData: booking,
                            ),
                          ),
                        ).then((_) => loadBookings());
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.blue,
                        side: BorderSide(color: Colors.blue.withOpacity(0.6)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text("RESCHEDULE"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _confirmCancel(booking),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: BorderSide(color: Colors.red.withOpacity(0.6)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text("CANCEL"),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      )
      // ✨ flutter_animate polish
          .animate()
          .fadeIn(duration: 350.ms)
          .slideY(begin: 0.12, curve: Curves.easeOutCubic),
    );
  }
  Widget _glassInfo(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.blue),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Future<void> _confirmCancel(BookingModel booking) async {
    final confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text(
            "Cancel Appointment",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: const Text(
            "Are you sure you want to cancel this appointment?",
          ) .animate()
              .fadeIn(duration: 200.ms)
              .scale(begin: const Offset(0.9, 0.9)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("NO"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(

              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text("YES"),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      _cancelAppointment(booking);
    }
  }
  String _normalizeDate(String date) {
    // If backend sent 31/01/26 → convert to 31/01/2026
    if (date.length == 8) {
      final d = DateFormat("dd/MM/yy").parse(date);
      return DateFormat("dd/MM/yyyy").format(d);
    }
    return date;
  }

  // Future<void> _cancelAppointment(BookingModel booking) async {
  //   try {
  //     final ownerId = await SessionManager.getOwnerId();
  //
  //     final result = await PetAppointmentService().submitAppointment(
  //       ownerId: ownerId.toString(),
  //       petId: booking.petId,
  //       doctorId: booking.doctorId,
  //       appointmentDate: _normalizeDate(booking.bookingDate),
  //       appointmentTime: booking.slot,
  //       appointmentid: int.parse(booking.appointmentId),
  //       flag: "C",
  //     );
  //
  //     Fluttertoast.showToast(msg: result);
  //     loadBookings();
  //   } catch (e) {
  //     Fluttertoast.showToast(
  //       msg: "Failed to cancel appointment",
  //     );
  //   }
  // }

  Future<void> _cancelAppointment(BookingModel booking) async {
    try {
      final ownerId = await SessionManager.getOwnerId();

      final String result =
      await PetAppointmentService().submitAppointment(
        ownerId: ownerId.toString(),
        petId: booking.petId,
        doctorId: booking.doctorId,
        appointmentDate: _normalizeDate(booking.bookingDate),
        appointmentTime: booking.slot,
        totime: booking.totime,
        appointmentid: int.parse(booking.appointmentId),

        flag: "C",
      );

      logger.i("Cancel Appointment API message: $result");

      // 🎯 Backend wrongly says "booked successfully" even for cancel
//Fluttertoast.showToast(msg: "Appointment cancelled");
      Fluttertoast.showToast(msg: result);
      loadBookings();
    } catch (e) {
      logger.e("Cancel appointment failed: $e");
      Fluttertoast.showToast(msg: "Failed to cancel appointment");
    }
  }


}

class BookingModel {
  final String petName;
  final String doctorName;
  final String bookingDate;
  final String slot;
  final String totime;

  final String petId;
  final String doctorId;
  final String appointmentId;
  final String experience;

  BookingModel({
    required this.petName,
    required this.doctorName,
    required this.bookingDate,
    required this.slot,
    required this.totime,
    required this.petId,
    required this.doctorId,
    required this.appointmentId,
    required this.experience
  });
}


