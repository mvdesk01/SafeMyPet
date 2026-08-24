// import 'dart:async';
// import 'dart:ui';
// import 'package:flutter/material.dart';
// import 'package:fluttertoast/fluttertoast.dart';
// import 'package:pet_alert/Screens/appointment_management.dart';
// import 'package:pet_alert/Screens/pet_details.dart';
// import 'package:provider/provider.dart';
//
// import '../api/doctor_profile_service.dart';
// import '../api/doctoralerts_service.dart';
// import '../api/owner_details_service.dart';
// import '../service/log_file_manager.dart';
// import '../session_manager.dart';
// import '../theme_notifier.dart';
// import 'DoctorSchedulescreen.dart';
// import 'dcotor_pet_screen.dart';
// import 'doctor_allbookings_screen.dart';
// import 'doctor_update_screen.dart';
// import 'doctoralert_notification.dart';
// import 'owner_login_page.dart';
//
// //again
// class Doctorhomescreen extends StatefulWidget {
//   const Doctorhomescreen({super.key});
//
//   @override
//   State<Doctorhomescreen> createState() => _DoctorhomescreenState();
// }
//
// class _DoctorhomescreenState extends State<Doctorhomescreen> with SingleTickerProviderStateMixin {
//   bool _loading = true;
//
//   int? _doctorId;
//   String? _doctorName;
//   String? _doctoremail;
//   int _alertCount = 0;
//   bool _showAlertDot = false;
//   Timer? _notificationTimer;
//
//   final TextEditingController _emailCtrl = TextEditingController();
//   bool _searching = false;
//   String? _error;
//
//   // 🔁 Image slider
//   final PageController _pageController = PageController();
//   Timer? _sliderTimer;
//   int _currentPage = 0;
//
//   late AnimationController _ctaController;
//   late Animation<Offset> _slideAnimation;
//   late Animation<double> _fadeAnimation;
//   late Animation<Offset> _cardSlide;
//   late Animation<double> _cardFade;
//   late Animation<double> _pulseScale;
//   late Animation<double> _glowAnim;
//
//   @override
//   void initState() {
//     super.initState();
//
//     _ctaController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 1200),
//     )..repeat(reverse: true);
//
//     _slideAnimation = Tween<Offset>(
//       begin: const Offset(-0.03, 0),
//       end: const Offset(0.03, 0),
//     ).animate(
//       CurvedAnimation(parent: _ctaController, curve: Curves.easeInOut),
//     );
//
//     _fadeAnimation = Tween<double>(
//       begin: 0.6,
//       end: 1.0,
//     ).animate(
//       CurvedAnimation(parent: _ctaController, curve: Curves.easeInOut),
//     );
//
//     _cardSlide = Tween<Offset>(
//       begin: const Offset(0, 0.08),
//       end: Offset.zero,
//     ).animate(
//       CurvedAnimation(
//         parent: _ctaController,
//         curve: Curves.easeOut,
//       ),
//     );
//
//     _cardFade = Tween<double>(
//       begin: 0,
//
//       end: 1,
//     ).animate(
//       CurvedAnimation(
//         parent: _ctaController,
//         curve: Curves.easeIn,
//       ),
//     );
//     _loadCachedDoctorName();
//     _loadDoctorAndOwners();
//     // WidgetsBinding.instance.addPostFrameCallback((_) {
//     //   _loaddoctorAlertCount();
//     // });
//     _startAutoSlide();
//
//   }
//   // ---------------- AUTO SLIDER ----------------
//   void _startAutoSlide() {
//     _sliderTimer?.cancel();
//     _sliderTimer = Timer.periodic(const Duration(seconds: 3), (_) {
//       if (!_pageController.hasClients) return;
//
//       _currentPage = (_currentPage + 1) % 3;
//       _pageController.animateToPage(
//         _currentPage,
//         duration: const Duration(milliseconds: 600),
//         curve: Curves.easeInOut,
//       );
//     });
//   }
//
//
//   Future<void> _loadCachedDoctorName() async {
//     final cachedName = await SessionManager.getDoctorName();
//
//     if (mounted && cachedName != null && cachedName.isNotEmpty) {
//       setState(() {
//         _doctorName = cachedName;
//       });
//     }
//   }
//
//   Future<void> _loadDoctorAndOwners() async {
//     try {
//       final email = await SessionManager.getLoggedUser();
//       if (email == null) return;
//
//       final doctor = await DoctorProfileService().getDoctorByEmail(
//         email: email,
//       );
//       if (doctor == null) return;
//
//       _doctorId = doctor["DoctorID"];
//       _doctorName = doctor["DoctorName"];
//       _doctoremail = doctor["EmailID"];
//
//       await SessionManager.saveDoctorId(_doctorId.toString());
//       await SessionManager.saveDoctorName(_doctorName.toString());
//
//       // ✅ LOAD ALERTS AFTER DOCTOR ID IS READY
//       await _loaddoctorAlertCount();
//
//     } catch (e) {
//       debugPrint("Doctor Home ERROR: $e");
//     } finally {
//       if (mounted) setState(() => _loading = false);
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final isDark = Provider.of<ThemeNotifier>(context).isDark;
//
//     final backgroundGradient = isDark
//         ? const LinearGradient(
//       colors: [Color(0xFF0F1724), Color(0xFF1C2B3A)],
//       begin: Alignment.topCenter,
//       end: Alignment.bottomCenter,
//     )
//         : const LinearGradient(
//       colors: [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
//       begin: Alignment.topCenter,
//       end: Alignment.bottomCenter,
//     );
//
//     return Container(
//       decoration: BoxDecoration(gradient: backgroundGradient),
//       child: Scaffold(
//         backgroundColor: Colors.transparent,
//         // endDrawer: _buildDoctorDrawer(isDark),
//         //endDrawer: _buildDoctorDrawer(isDark, loading: _loading),
//
//         // ---------------- APP BAR ----------------
//         appBar: AppBar(
//           backgroundColor: Colors.transparent,
//           elevation: 0,
//           automaticallyImplyLeading: false,
//           toolbarHeight: 80,
//
//           title: Padding(
//             padding: const EdgeInsets.only(top: 30),
//             child:Row(
//             children: [
//               Expanded(
//                 child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   _doctorName != null && _doctorName!.isNotEmpty
//                       ? "Dr. $_doctorName"
//                       : "",
//                   style: TextStyle(
//                     fontSize: 26,
//                     fontWeight: FontWeight.bold,
//                     color: isDark ? Colors.white : Colors.black,
//                   ),
//                 ),
//                 const SizedBox(height: 4),
//                 Text(
//                   "Welcome 👋",
//                   style: TextStyle(
//                     fontSize: 14,
//                     color: isDark ? Colors.white60 : Colors.black54,
//                   ),
//                 ),
//               ],
//             ),
//               ),
//               Stack(
//                 clipBehavior: Clip.none,
//                 children: [
//                   GestureDetector(
//                     onTap: _doctorId == null
//                         ? null
//                         : () async {
//                       await Navigator.push(
//                         context,
//                         MaterialPageRoute(
//                           builder: (_) =>
//                               DoctorNotificationScreen(doctorID: _doctorId!),
//                         ),
//                       );
//
//                       _loaddoctorAlertCount();
//                     },
//
//
//                     child: Container(
//                       padding: const EdgeInsets.all(6),
//                       decoration: BoxDecoration(
//                         shape: BoxShape.circle,
//
//                         boxShadow: [
//                           BoxShadow(
//                             color: Colors.white,
//                             blurRadius: 10,
//                             offset: const Offset(0, 3),
//                           ),
//                         ],
//                       ),
//                       child: Container(
//                         padding: const EdgeInsets.all(6),
//                         decoration: const BoxDecoration(
//                           shape: BoxShape.circle,
//                           color: Colors.blue,
//                         ),
//                         child: const Icon(
//                           Icons.notifications,
//                           color: Colors.white,
//                           size: 22,
//                         ),
//                       ),
//                     ),
//                   ),
//
//                   // 🔴 BADGE
//                   if (_showAlertDot)
//                     Positioned(
//                       top: -2,
//                       right: -2,
//                       child: Container(
//                         padding: const EdgeInsets.all(4),
//                         decoration: const BoxDecoration(
//                           color: Colors.red,
//                           shape: BoxShape.circle,
//                         ),
//                         child: Text(
//                           _alertCount > 9 ? "9+" : _alertCount.toString(),
//                           style: const TextStyle(
//                             color: Colors.white,
//                             fontSize: 10,
//                             fontWeight: FontWeight.bold,
//                           ),
//                         ),
//                       ),
//                     ),
//                 ],
//               ),
//             ]
//             )
//             ),
//           ),
//         body: SafeArea(
//           child: Column(
//             children: [
//
//               const SizedBox(height: 8),
//
//               Expanded(
//                 child: SingleChildScrollView(
//                   padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.center,
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       const SizedBox(height: 30),
//                       Container(
//                         margin: const EdgeInsets.only(top: 10),
//                         padding: const EdgeInsets.symmetric(vertical: 18),
//                         decoration: BoxDecoration(
//                           color: Colors.white.withOpacity(0.12),
//                           borderRadius: BorderRadius.circular(24),
//                         ),
//                         child: Column(
//                           children: [
//                             Text(
//                               "Search Owner",
//                               style: TextStyle(
//                                 fontSize: 18,
//                                 fontWeight: FontWeight.bold,
//                                 color: isDark ? Colors.white : Colors.black87,                              ),
//                             ),
//                             const SizedBox(height: 6),
//                             Text(
//                               "Enter owner's email or phone no to view pets",
//                               style: TextStyle(
//                                 fontSize: 13,
//                                 color: isDark ? Colors.white : Colors.black87,                              ),
//                             ),
//                             const SizedBox(height: 14),
//                             _searchOwnerCard(isDark),
//                           ],
//                         ),
//                       ),
//                       if (_error != null) ...[
//                         const SizedBox(height: 12),
//                         Text(
//                           _error!,
//                           style: const TextStyle(
//                             color: Colors.redAccent,
//                             fontWeight: FontWeight.w600,
//                           ),
//                         ),
//                       ],
//
//                       const SizedBox(height: 20),
//
//                       // ===== QUICK ACTIONS =====
//                       Text(
//                         "Quick Actions",
//                         style: TextStyle(
//                           fontSize: 17,
//                           fontWeight: FontWeight.bold,
//                           color: isDark ? Colors.white : Colors.black,
//                         ),
//                       ),
//
//                       const SizedBox(height: 14),
//
//                       Row(
//                         children: [
//                           Expanded(
//                             child: _dashboardCard(
//                               icon: Icons.event_available,
//                               title: "Appointments",
//                               subtitle: "Manage bookings",
//                               color: const Color(0xFF7FC4F8),
//                               // gradient: const [
//                               //   Color(0xFF94DDF3),
//                               //   Color(0xFF78B4DA),
//                               // //   // Color(0xFF8686FF),
//                               // //   // Color(0xFF95B6F6),
//                               // //   // Color(0xFFA1FAF3),
//                               //  ],
//                               onTap: _appoinmentscreen,
//                             ),
//                           ),
//                           const SizedBox(width: 14),
//                           Expanded(
//                             child: _dashboardCard(
//                               icon: Icons.schedule,
//                               title: "Working schedule",
//                               subtitle: "Manage schedule",
//                               color: const Color(0xFF7FB5FF),
//                               onTap: _doctorbookingscreen,
//                             ),
//                           ),
//                         ],
//                       ),
//
//                       const SizedBox(height: 30),
//                     ],
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//
//       ),
//     );
//   }
//
//   Future<void> _loaddoctorAlertCount() async {
//     if (_doctorId == null) return;
//
//     try {
//       final alerts = await DoctorAlertService()
//           .getdoctorAlerts(doctorID: _doctorId.toString());
//
//       final newCount = alerts.length;
//
//       final lastCount =
//           await SessionManager.getLastAlertCount() ?? 0;
//
//       if (!mounted) return;
//
//       setState(() {
//         _alertCount = newCount;
//
//         // 🔥 Show dot ONLY if new alerts arrived
//         _showAlertDot = newCount > lastCount;
//       });
//
//       // Save latest count
//       await SessionManager.setLastAlertCount(newCount);
//
//       // 🔔 Show banner ONLY when new alerts come
//       if (newCount > lastCount) {
//         WidgetsBinding.instance.addPostFrameCallback((_) {
//           _showAlertBanner(context);
//         });
//       }
//     } catch (e) {
//       debugPrint("Alert Error: $e");
//     }
//   }
//
//   void _showAlertBanner(BuildContext context) {
//     final overlay = Overlay.of(context);
//     late OverlayEntry entry;
//
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//
//     entry = OverlayEntry(
//       builder: (_) => Positioned(
//         top: MediaQuery.of(context).padding.top + 12,
//         left: 16,
//         right: 16,
//         child: GestureDetector(
//           onTap: () {
//             entry.remove();
//             Navigator.push(
//               context,
//               MaterialPageRoute(
//                 builder: (_) => DoctorNotificationScreen(doctorID: _doctorId!),
//               ),
//             );
//           },
//           child: Material(
//             color: Colors.transparent,
//             child: Container(
//               padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
//               decoration: BoxDecoration(
//                 color: isDark
//                     ? const Color(0xFF1F2937) // 🌙 Dark solid
//                     : const Color(0xFFEFF6FF), // ☀ Light solid
//                 borderRadius: BorderRadius.circular(14),
//                 boxShadow: [
//                   BoxShadow(
//                     color: Colors.black.withOpacity(0.25),
//                     blurRadius: 12,
//                     offset: const Offset(0, 6),
//                   ),
//                 ],
//               ),
//               child: Row(
//                 children: [
//                   Container(
//                     padding: const EdgeInsets.all(8),
//                     decoration: BoxDecoration(
//                       color: Colors.blue.withOpacity(0.15),
//                       shape: BoxShape.circle,
//                     ),
//                     child: const Icon(
//                       Icons.notifications_active,
//                       color: Colors.blue,
//                       size: 20,
//                     ),
//                   ),
//                   const SizedBox(width: 12),
//                   Expanded(
//                     child: Text(
//                       "You have $_alertCount new alert${_alertCount > 1 ? "s" : ""}",
//                       style: TextStyle(
//                         color: isDark ? Colors.white : Colors.blue.shade900,
//                         fontSize: 14,
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                   ),
//                   Icon(
//                     Icons.arrow_forward_ios,
//                     size: 14,
//                     color: isDark ? Colors.white70 : Colors.blueGrey,
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//
//     overlay.insert(entry);
//
//     // ⏱ Auto dismiss after 3 seconds
//     Future.delayed(const Duration(seconds: 3), () {
//       entry.remove();
//     });
//   }
//
//   Widget glassContainer({
//     required Widget child,
//     double radius = 24,
//     EdgeInsets padding = const EdgeInsets.all(20),
//   }) {
//     return ClipRRect(
//       borderRadius: BorderRadius.circular(radius),
//       child: BackdropFilter(
//         filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
//         child: Container(
//           padding: padding,
//           decoration: BoxDecoration(
//             color: Colors.white.withOpacity(0.22),
//             borderRadius: BorderRadius.circular(radius),
//             border: Border.all(
//               color: Colors.white.withOpacity(0.35),
//               width: 1,
//             ),
//           ),
//           child: child,
//         ),
//       ),
//     );
//   }
//
//   Widget _searchOwnerCard(bool isDark) {
//     return glassContainer(
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             "Owner Email / Phone No.",
//             style: TextStyle(
//               fontSize: 14,
//               fontWeight: FontWeight.w700,
//               color: isDark ? Colors.white : Colors.black87,
//             ),
//           ),
//
//           const SizedBox(height: 12),
//
//           TextField(
//             controller: _emailCtrl,
//             keyboardType: TextInputType.emailAddress,
//             style: TextStyle(
//               color: isDark ? Colors.white : Colors.black,
//             ),
//             decoration: InputDecoration(
//               hintText: "example@email.com / +91XXXXXXXXXX",
//               hintStyle: TextStyle(
//                 color: isDark ? Colors.white60 : Colors.black45,
//               ),
//
//               filled: true,
//               fillColor: isDark
//                   ? Colors.white.withOpacity(0.08)
//                   : Colors.white.withOpacity(0.45),
//
//               contentPadding: const EdgeInsets.symmetric(
//                 horizontal: 16,
//                 vertical: 14,
//               ),
//
//               border: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(14),
//                 borderSide: BorderSide.none,
//               ),
//
//               prefixIcon: Icon(
//                 Icons.mail_outline,
//                 color: isDark ? Colors.white70 : Colors.black54,
//               ),
//             ),
//           ),
//
//           const SizedBox(height: 18),
//
//           SizedBox(
//             width: double.infinity,
//             height: 50,
//             child: ElevatedButton(
//               style: ElevatedButton.styleFrom(
//                 elevation: 6,
//                 backgroundColor: Colors.blue,
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(16),
//                 ),
//               ),
//               onPressed: _searching ? null : _onSubmitEmail,
//               child: _searching
//                   ? const SizedBox(
//                 height: 22,
//                 width: 22,
//                 child: CircularProgressIndicator(
//                   strokeWidth: 2,
//                   color: Colors.white,
//                 ),
//               )
//                   : const Text(
//                 "SEARCH PETS",
//                 style: TextStyle(
//                   fontSize: 15,
//                   fontWeight: FontWeight.bold,
//                   letterSpacing: 0.6,
//                   color: Colors.white,
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _dashboardCard({
//     required IconData icon,
//     required String title,
//     required String subtitle,
//     required Color color,
//     required VoidCallback onTap,
//   }) {
//     return InkWell(
//       onTap: onTap,
//       borderRadius: BorderRadius.circular(22),
//       child: Container(
//         height: 150,
//         padding: const EdgeInsets.all(16),
//         decoration: BoxDecoration(
//           borderRadius: BorderRadius.circular(22),
//           color: color,
//           boxShadow: [
//             BoxShadow(
//               color: color.withOpacity(0.35),
//               blurRadius: 14,
//               offset: const Offset(0, 8),
//             ),
//           ],
//         ),
//         child: Column(
//           mainAxisSize: MainAxisSize.min, // ✅ KEY FIX
//           crossAxisAlignment: CrossAxisAlignment.center,
//           children: [
//             Container(
//               padding: const EdgeInsets.all(10),
//               decoration: BoxDecoration(
//                 color: Colors.white.withOpacity(0.25),
//                 borderRadius: BorderRadius.circular(14),
//               ),
//               child: Icon(icon, color: Colors.white, size: 32),
//             ),
//             const SizedBox(height: 12),
//             Text(
//               title,
//               maxLines: 1,
//               overflow: TextOverflow.ellipsis,
//               style: const TextStyle(
//                 fontSize: 18,
//                 fontWeight: FontWeight.bold,
//                 color: Colors.white,
//               ),
//               textAlign: TextAlign.center,
//             ),
//             const SizedBox(height: 2),
//             Text(
//               subtitle,
//               maxLines: 2,
//               overflow: TextOverflow.ellipsis,
//               style: const TextStyle(
//                 fontSize: 15,
//                 color: Colors.white70,
//               ),
//               textAlign: TextAlign.center,
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   // ---------------- SUBMIT ----------------
//   Future<void> _onSubmitEmail() async {
//     final email = _emailCtrl.text.trim();
//
//     if (email.isEmpty) {
//       setState(() => _error = "Please enter owner email");
//       return;
//     }
//
//     setState(() {
//       _searching = true;
//       _error = null;
//     });
//
//     try {
//       final owner = await OwnerDetailsService().getOwnerDetails(email: email);
//
//       final ownerIdStr = owner['OwnerID'];
//       debugPrint("OWNER RESPONSE: $owner");
//
//       // ✅ SAFE NAME EXTRACTION
//       final ownerName =
//           owner['FullName'] ??
//               owner['fullName'] ??
//               owner['OwnerName'] ??
//               "Owner";
//
//       if (ownerIdStr == null || ownerIdStr.toString().isEmpty) {
//         throw Exception("Owner not found");
//       }
//
//       final ownerId = int.parse(ownerIdStr.toString());
//
//       if (!mounted) return;
//       Navigator.push(
//         context,
//         MaterialPageRoute(
//           builder: (_) => DoctorPetListScreen(
//             ownerId: ownerId,
//             ownername: ownerName.toString(),
//           ),
//         ),
//       );
//     } catch (e) {
//       LogFileManager.writeLog('Doctor Home ERROR: $e');
//       setState(() => _error = "Owner not found");
//     } finally {
//       setState(() => _searching = false);
//     }
//   }
//
//   @override
//   void dispose() {
//     _sliderTimer?.cancel();
//     _ctaController.dispose();
//     _pageController.dispose();
//     _notificationTimer?.cancel();
//     super.dispose();
//   }
//
//   void _doctorbookingscreen() {
//     Navigator.push(
//       context,
//       MaterialPageRoute(
//         builder: (_) => Doctorschedulescreen(),
//       ),
//     );
//   }
//   void _appoinmentscreen() {
//     Navigator.push(
//       context,
//       MaterialPageRoute(
//         builder: (_) => DoctorAppointmentScreen(),
//       ),
//     );
//   }
// }
//
// // ---------------- SLIDER IMAGE ----------------
// class _SliderImage extends StatelessWidget {//
//   final String asset;
//
//   const _SliderImage(this.asset);
//
//   @override
//   Widget build(BuildContext context) {
//     return Image.asset(asset, fit: BoxFit.cover, width: double.infinity);
//   }
// }

import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:pet_alert/Screens/searchmicrochipdetails.dart';
import 'package:provider/provider.dart';

import '../api/doctor_profile_service.dart';
import '../api/doctoralerts_service.dart';
import '../api/microchipsearch_service.dart';
import '../api/owner_details_service.dart';
import '../service/microchipAd.dart';
import '../session_manager.dart';
import '../theme_notifier.dart';
import 'DoctorSchedulescreen.dart';
import 'appointment_management.dart';
import 'dcotor_pet_screen.dart';
import 'doctoralert_notification.dart';

class Doctorhomescreen extends StatefulWidget {
  const Doctorhomescreen({super.key});

  @override
  State<Doctorhomescreen> createState() => _DoctorhomescreenState();
}

class _DoctorhomescreenState extends State<Doctorhomescreen> with SingleTickerProviderStateMixin {
  bool _loading = true;

  int? _doctorId;
  String? _doctorName;
  String? _doctoremail;
  int _alertCount = 0;
  bool _showAlertDot = false;
  Timer? _notificationTimer;

  final TextEditingController _searchCtrl = TextEditingController();
  bool _searching = false;
  String? _error;

  // New Toggle for Search Type
  int _searchTabIndex = 0; // 0 = Owner, 1 = Microchip

  // 🔁 Image slider
  final PageController _pageController = PageController();
  Timer? _sliderTimer;
  int _currentPage = 0;

  late AnimationController _ctaController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _ctaController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _slideAnimation = Tween<Offset>(
      begin: const Offset(-0.03, 0),
      end: const Offset(0.03, 0),
    ).animate(CurvedAnimation(parent: _ctaController, curve: Curves.easeInOut));

    _fadeAnimation = Tween<double>(
      begin: 0.6,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _ctaController, curve: Curves.easeInOut));

    _loadCachedDoctorName();
    _loadDoctorAndOwners();
    _startAutoSlide();

    // WidgetsBinding.instance.addPostFrameCallback((_) {
    //   Future.delayed(const Duration(seconds: 1), () {
    //     showDialog(
    //       context: context,
    //       barrierDismissible: false,
    //       builder: (_) => const MicrochipAdPopup(),
    //     );
    //   });
    //   // if (_alertCount > 0 && !_shownAlertBanner) {
    //   //   _shownAlertBanner = true;
    //   //   _showAlertBanner(context);
    //   // }
    // });
  }

  @override
  void dispose() {
    _sliderTimer?.cancel();
    _ctaController.dispose();
    _pageController.dispose();
    _notificationTimer?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ---------------- AUTO SLIDER ----------------
  void _startAutoSlide() {
    _sliderTimer?.cancel();
    _sliderTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!_pageController.hasClients) return;
      _currentPage = (_currentPage + 1) % 3;
      _pageController.animateToPage(
        _currentPage,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    });
  }

  // ---------------- LOGIC METHODS ----------------
  Future<void> _loadCachedDoctorName() async {
    final cachedName = await SessionManager.getDoctorName();
    if (mounted && cachedName != null && cachedName.isNotEmpty) {
      setState(() => _doctorName = cachedName);
    }
  }

  Future<void> _loadDoctorAndOwners() async {
    try {
      final email = await SessionManager.getLoggedUser();
      if (email == null) return;

      final doctor = await DoctorProfileService().getDoctorByEmail(email: email);
      if (doctor == null) return;

      _doctorId = doctor["DoctorID"];
      _doctorName = doctor["DoctorName"];
      _doctoremail = doctor["EmailID"];

      await SessionManager.saveDoctorId(_doctorId.toString());
      await SessionManager.saveDoctorName(_doctorName.toString());
      await _loaddoctorAlertCount();
    } catch (e) {
      debugPrint("Doctor Home ERROR: $e");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loaddoctorAlertCount() async {
    if (_doctorId == null) return;
    try {
      final alerts = await DoctorAlertService().getdoctorAlerts(doctorID: _doctorId.toString());
      final newCount = alerts.length;
      final lastCount = await SessionManager.getLastAlertCount() ?? 0;

      if (!mounted) return;
      setState(() {
        _alertCount = newCount;
        _showAlertDot = newCount > lastCount;
      });

      await SessionManager.setLastAlertCount(newCount);
      if (newCount > lastCount) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _showAlertBanner(context));
      }
    } catch (e) {
      debugPrint("Alert Error: $e");
    }
  }

  // ---------------- SEARCH ACTIONS ----------------
  Future<void> _handleSearch() async {
    if (_searchTabIndex == 0) {
      _onSubmitEmail();
    } else {
      _onSearchMicrochip();
    }
  }

  Future<void> _onSubmitEmail() async {
    final query = _searchCtrl.text.trim();
    if (query.isEmpty) {
      setState(() => _error = "Please enter owner details");
      return;
    }
    setState(() { _searching = true; _error = null; });
    try {
      final owner = await OwnerDetailsService().getOwnerDetails(email: query);
      final ownerIdStr = owner['OwnerID'];
      final ownerName = owner['FullName'] ?? owner['OwnerName'] ?? "Owner";

      if (ownerIdStr == null) throw Exception("Owner not found");

      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(
        builder: (_) => DoctorPetListScreen(ownerId: int.parse(ownerIdStr.toString()), ownername: ownerName.toString()),
      ));
    } catch (e) {
      setState(() => _error = "Owner not found");
    } finally {
      setState(() => _searching = false);
    }
  }

  Future<void> _onSearchMicrochip() async {
    final chipNo = _searchCtrl.text.trim();
    if (chipNo.isEmpty) {
      setState(() => _error = "Enter microchip number");
      return;
    }
    setState(() { _searching = true; _error = null; });
    try {
      final result = await MicrochipSearchService().getmicrochipdetails(microchipnumber: chipNo);
      if (result != null) {
        // Navigate to result screen (Reuse your existing Result UI or Pet List)
        Fluttertoast.showToast(msg: "Pet Found: ${result['PetName']}");
      } else {
        setState(() => _error = "Microchip not registered");
      }
    } catch (e) {
      setState(() => _error = "Search failed");
    } finally {
      setState(() => _searching = false);
    }
  }

  // ---------------- NAVIGATION ----------------
  void _doctorbookingscreen() => Navigator.push(context, MaterialPageRoute(builder: (_) => const Doctorschedulescreen()));
  void _appoinmentscreen() => Navigator.push(context, MaterialPageRoute(builder: (_) => const DoctorAppointmentScreen()));

  // ---------------- UI COMPONENTS ----------------

  // @override
  // Widget build(BuildContext context) {
  //   final isDark = Provider.of<ThemeNotifier>(context).isDark;
  //   final primaryText = isDark ? Colors.white : const Color(0xFF1E3A8A);
  //   final secondaryText = isDark ? Colors.white70 : Colors.black54;
  //
  //   final backgroundGradient = isDark
  //       ? const LinearGradient(colors: [Color(0xFF0F1724), Color(0xFF1C2B3A)], begin: Alignment.topCenter, end: Alignment.bottomCenter)
  //       : const LinearGradient(colors: [Color(0xFFB4F0E6), Color(0xFF83CCF1)], begin: Alignment.topCenter, end: Alignment.bottomCenter);
  //
  //   return Container(
  //     decoration: BoxDecoration(gradient: backgroundGradient),
  //     child: Scaffold(
  //       backgroundColor: Colors.transparent,
  //       appBar: _buildModernAppBar(isDark),
  //       body: SafeArea(
  //         child: SingleChildScrollView(
  //           physics: const BouncingScrollPhysics(),
  //           padding: const EdgeInsets.symmetric(horizontal: 20),
  //           child: Column(
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: [
  //               const SizedBox(height: 10),
  //               Text("Welcome Back 👋", style: TextStyle(fontSize: 14, color: secondaryText, letterSpacing: 1)),
  //               Text(
  //                 _doctorName != null ? "Dr. $_doctorName" : "Loading...",
  //                 style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: primaryText, letterSpacing: -0.5),
  //               ),
  //
  //               const SizedBox(height: 25),
  //               _buildUnifiedSearchModule(isDark),
  //
  //               if (_error != null)
  //                 Padding(
  //                   padding: const EdgeInsets.only(top: 10, left: 10),
  //                   child: Text(_error!, style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
  //                 ),
  //
  //               const SizedBox(height: 35),
  //               Row(
  //                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //                 children: [
  //                   Text("Quick Actions", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryText)),
  //                   Icon(Icons.grid_view_rounded, size: 20, color: secondaryText),
  //                 ],
  //               ),
  //               const SizedBox(height: 16),
  //
  //               // Dashboard Grid
  //               GridView.count(
  //                 shrinkWrap: true,
  //                 physics: const NeverScrollableScrollPhysics(),
  //                 crossAxisCount: 2,
  //                 crossAxisSpacing: 15,
  //                 mainAxisSpacing: 15,
  //                 childAspectRatio: 1.1,
  //                 children: [
  //                   _actionCard(
  //                     icon: Icons.event_available_rounded,
  //                     title: "Appointments",
  //                     subtitle: "Manage bookings",
  //                     color: const Color(0xFF6366F1),
  //                     onTap: _appoinmentscreen,
  //                   ),
  //                   _actionCard(
  //                     icon: Icons.calendar_month_rounded,
  //                     title: "Schedule",
  //                     subtitle: "Set work hours",
  //                     color: const Color(0xFF0EA5E9),
  //                     onTap: _doctorbookingscreen,
  //                   ),
  //                   _actionCard(
  //                     icon: Icons.pets_rounded,
  //                     title: "My Patients",
  //                     subtitle: "View records",
  //                     color: const Color(0xFFF59E0B),
  //                     onTap: () {},
  //                   ),
  //                   _actionCard(
  //                     icon: Icons.analytics_rounded,
  //                     title: "Reports",
  //                     subtitle: "Clinic stats",
  //                     color: const Color(0xFF10B981),
  //                     onTap: () {},
  //                   ),
  //                 ],
  //               ),
  //               const SizedBox(height: 30),
  //             ],
  //           ),
  //         ),
  //       ),
  //     ),
  //   );
  // }
  /*Future<void> _onSubmitOwnerSearch() async {
    final query = _searchCtrl.text.trim();
    if (query.isEmpty) {
      setState(() => _error = "Please enter owner details");
      return;
    }
    setState(() { _searching = true; _error = null; });
    try {
      final owner = await OwnerDetailsService().getOwnerDetails(email: query);
      final ownerIdStr = owner['OwnerID'];
      final ownerName = owner['FullName'] ?? owner['OwnerName'] ?? "Owner";

      if (ownerIdStr == null) throw Exception("Owner not found");

      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(
        builder: (_) => DoctorPetListScreen(ownerId: int.parse(ownerIdStr.toString()), ownername: ownerName.toString()),
      ));
    } catch (e) {
      setState(() => _error = "Owner not found");
    } finally {
      setState(() => _searching = false);
    }
  }*/
  Future<void> _onSubmitOwnerSearch() async {
    final query = _searchCtrl.text.trim();

    if (query.isEmpty) {
      setState(() => _error = "Please enter email or phone number");
      return;
    }

    // Validate email or phone
    final isEmail = RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(query);
    final isPhone = RegExp(r'^[0-9]{10}$').hasMatch(query);

    if (!isEmail && !isPhone) {
      setState(() => _error = "Enter a valid email or 10 digit phone number");
      return;
    }

    setState(() {
      _searching = true;
      _error = null;
    });

    try {
      final owner = await OwnerDetailsService().getOwnerDetails(email: query);

      // 🔴 Prevent null pointer
      if (owner.isEmpty || owner["OwnerID"] == null || owner["OwnerID"]!.isEmpty) {
        setState(() => _error = "Owner not found");
        return;
      }

      final ownerId = int.tryParse(owner["OwnerID"]!);
      if (ownerId == null) {
        setState(() => _error = "Owner not found");
        return;
      }

      final ownerName = owner["fullName"] ?? "Owner";

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DoctorPetListScreen(
            ownerId: ownerId,
            ownername: ownerName,
          ),
        ),
      );
    } catch (e) {
      setState(() => _error = "Owner not found");
    } finally {
      if (mounted) {
        setState(() => _searching = false);
      }
    }
  }
  void _microchipSearchScreen() => Navigator.push(context, MaterialPageRoute(builder: (_) => const Searchmicrochip()));

  // ---------------- UI COMPONENTS ----------------

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeNotifier>(context).isDark;
    final primaryText = isDark ? Colors.white : const Color(0xFF1E3A8A);
    final secondaryText = isDark ? Colors.white70 : Colors.black54;

    final backgroundGradient = isDark
        ? const LinearGradient(colors: [Color(0xFF0F1724), Color(0xFF1C2B3A)], begin: Alignment.topCenter, end: Alignment.bottomCenter)
        : const LinearGradient(colors: [Color(0xFFB4F0E6), Color(0xFF83CCF1)], begin: Alignment.topCenter, end: Alignment.bottomCenter);

    return Container(
      decoration: BoxDecoration(gradient: backgroundGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              // --- CUSTOM APP BAR (IN-LINE NOTIFICATION) ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Welcome Back 👋", style: TextStyle(fontSize: 14, color: secondaryText, fontWeight: FontWeight.w500)),
                        Text(
                          _doctorName != null ? "Dr. $_doctorName" : "Loading...",
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: primaryText),
                        ),
                      ],
                    ),
                    _buildNotificationIcon(isDark),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 10),

                      // --- SEARCH OWNER BOX ---
                      _buildOwnerSearchSection(isDark, primaryText),

                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 10, left: 10),
                          child: Text(_error!, style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 13)),
                        ),

                      const SizedBox(height: 35),

                      Text("Management Console", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryText)),
                      const SizedBox(height: 16),

                      // --- RE-DESIGNED QUICK ACTIONS (3 BLOCKS) ---
                      _actionCard(
                        icon: Icons.event_available_rounded,
                        title: "Manage Appointments",
                        subtitle: "View and update your daily bookings",
                        color: const Color(0xFF6366F1),
                        onTap: _appoinmentscreen,
                      ),

                      const SizedBox(height: 15),
                      _actionCard(
                        icon: Icons.calendar_month_rounded,
                        title: "Working Schedule",
                        subtitle: "Adjust your clinic availability hours",
                        color: const Color(0xFF0EA5E9),
                        onTap: _doctorbookingscreen,
                      ),
                      const SizedBox(height: 15),
                      _actionCard(
                        icon: Icons.memory_rounded,
                        title: "Microchip Search",
                        subtitle: "Help in reuniting the pet via global ID",
                        color: const Color(0xFF10B981), // Emerald/Green for Registry
                        onTap: _microchipSearchScreen,
                        isProminent: true,
                      ),

                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOwnerSearchSection(bool isDark, Color primary) {
    return glassContainer(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Quick Owner Search", style: TextStyle(color: primary, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 15),
          TextField(
            controller: _searchCtrl,
            style: TextStyle(color: isDark ? Colors.white : Colors.black),
            decoration: InputDecoration(
              hintText: "Email or Phone Number",
              prefixIcon: const Icon(Icons.person_search, size: 20),
              filled: true,
              fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.white.withOpacity(0.5),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 15),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark ? Colors.blue.shade700 : const Color(0xFF1E3A8A),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                elevation: 0,
              ),
              onPressed: _searching ? null : _onSubmitOwnerSearch,
              child: _searching
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text("VIEW PET RECORDS", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationIcon(bool isDark) {
    return Stack(
      children: [
        GestureDetector(
          onTap: () {
            if (_doctorId != null) {
              Navigator.push(context, MaterialPageRoute(builder: (_) => DoctorNotificationScreen(doctorID: _doctorId!)));
              _loaddoctorAlertCount();
            }
          },
          child: glassContainer(
            padding: const EdgeInsets.all(10),
            radius: 12,
            child: Icon(Icons.notifications_none_rounded, color: isDark ? Colors.white : Colors.black, size: 24),
          ),
        ),
        if (_showAlertDot)
          Positioned(
            right: 4,
            top: 4,
            child: Container(
              height: 10,
              width: 10,
              decoration: BoxDecoration(color: Colors.red, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)),
            ),
          ),
      ],
    );
  }

  Widget _buildUnifiedSearchModule(bool isDark) {
    final accent = Colors.blue.shade600;
    return glassContainer(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          // Toggle Switch
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: Colors.black.withOpacity(0.05), borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: [
                _buildTabItem(0, "Owner", Icons.person_search, _searchTabIndex == 0),
                _buildTabItem(1, "Microchip", Icons.memory, _searchTabIndex == 1),
              ],
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _searchCtrl,
            style: TextStyle(color: isDark ? Colors.white : Colors.black),
            decoration: InputDecoration(
              hintText: _searchTabIndex == 0 ? "Email or Phone Number" : "10-Digit Microchip No",
              prefixIcon: Icon(_searchTabIndex == 0 ? Icons.alternate_email : Icons.qr_code_scanner, color: accent),
              filled: true,
              fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.white.withOpacity(0.4),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: accent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
              onPressed: _searching ? null : _handleSearch,
              child: _searching
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text("SEARCH REGISTRY", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabItem(int index, String label, IconData icon, bool isActive) {
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _searchTabIndex = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: isActive ? Colors.blue : Colors.grey),
              const SizedBox(width: 8),
              Text(label, style: TextStyle(fontSize: 12, fontWeight: isActive ? FontWeight.bold : FontWeight.normal, color: isActive ? Colors.blue : Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    bool isProminent = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: glassContainer(
        padding: const EdgeInsets.all(18),
        radius: 35,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.35),
                borderRadius: BorderRadius.circular(15),
                border: isProminent ? Border.all(color: color.withOpacity(0.25)) : null,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget glassContainer({required Widget child, double radius = 24, EdgeInsets padding = const EdgeInsets.all(20)}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.12),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withOpacity(0.2), width: 1),
          ),
          child: child,
        ),
      ),
    );
  }

  void _showAlertBanner(BuildContext context) {
    // Exact same banner logic as provided in original code
    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => Positioned(
        top: MediaQuery.of(context).padding.top + 12,
        left: 16, right: 16,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: const Color(0xFF1E3A8A),
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10)]
            ),
            child: Row(
              children: [
                const Icon(Icons.notifications_active, color: Colors.white),
                const SizedBox(width: 12),
                Text("New Alerts: $_alertCount", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    Future.delayed(const Duration(seconds: 3), () => entry.remove());
  }
}