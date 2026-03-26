// import 'dart:typed_data'; //akshay
//
// import 'package:flutter/material.dart';
// import 'package:fluttertoast/fluttertoast.dart';
// import 'package:provider/provider.dart';
// import '../api/doctor_profile_service.dart';
// import '../api/userdelete_service.dart';
// import '../session_manager.dart';
// import '../theme_notifier.dart';
// import 'deleteaccountpage.dart';
// import 'doctor_update_screen.dart';
// import 'onboarding_screen.dart';
// import 'owner_login_page.dart';
//
// class DoctorProfileScreen extends StatefulWidget {
//   const DoctorProfileScreen({Key? key}) : super(key: key);
//
//   @override
//   State<DoctorProfileScreen> createState() =>
//       _DoctorProfileScreenState();
// }
//
// class _DoctorProfileScreenState
//     extends State<DoctorProfileScreen> {
//   String? _doctorName;
//   String? _doctorEmail;
//   Uint8List? petPhoto;
//
//   @override
//   void initState() {
//     super.initState();
//     _loadDoctorInfo();
//   }
//
//   bool _loading = true;
//
//   Future<void> _loadDoctorInfo() async {
//     try {
//       final email = await SessionManager.getLoggedUser();
//       if (email == null) return;
//
//       final doctor =
//       await DoctorProfileService().getDoctorByEmail(email: email);
//
//       if (doctor == null) return;
//
//       setState(() {
//         _doctorName = doctor["DoctorName"]?.toString();
//         _doctorEmail = doctor["EmailID"]?.toString();
//         if ((doctor["Photo"] ?? "")
//             .toString()
//             .isNotEmpty) {
//           petPhoto = _hexToBytes(doctor["Photo"]);
//           print("convereted");
//         } else {
//           print("not converetd");
//         }
//         //_doctorImage = doctor["ImageURL"]?.toString(); // change key if needed
//         _loading = false;
//       });
//
//       // Save fresh name
//       await SessionManager.saveDoctorName(_doctorName ?? "");
//     } catch (e) {
//       debugPrint("Profile Load Error: $e");
//       setState(() => _loading = false);
//     }
//   }
//
//   Uint8List _hexToBytes(String hex) {
//     hex = hex.replaceAll(" ", "");
//     return Uint8List.fromList([
//       for (int i = 0; i < hex.length; i += 2)
//         int.parse(hex.substring(i, i + 2), radix: 16),
//     ]);
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final isDark = context
//         .watch<ThemeNotifier>()
//         .isDark;
//
//     final gradient = isDark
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
//     final initials = (_doctorName ?? "D")
//         .split(" ")
//         .map((e) => e.isNotEmpty ? e[0] : "")
//         .take(2)
//         .join()
//         .toUpperCase();
//
//     return Container(
//       decoration: BoxDecoration(gradient: gradient),
//       child: Scaffold(
//         backgroundColor: Colors.transparent,
//         appBar: AppBar(
//           title: const Text("Settings", style: TextStyle(
//             fontWeight: FontWeight.w600,
//           ),),
//           centerTitle: true,
//           backgroundColor: Colors.transparent,
//           elevation: 0,
//         ),
//         body: SafeArea(
//           child: _loading
//               ? const Center(child: CircularProgressIndicator())
//               : SingleChildScrollView(
//             padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//
//                 /// 👤 PROFILE SECTION
//                 /// 👤 PROFILE CARD
//                 // Container(
//                 //   padding: const EdgeInsets.all(20),
//                 //   decoration: BoxDecoration(
//                 //     color: isDark
//                 //         ? Colors.white.withOpacity(0.08)
//                 //         : Colors.white.withOpacity(0.20),
//                 //     borderRadius: BorderRadius.circular(24),
//                 //     boxShadow: [
//                 //       BoxShadow(
//                 //         color: Colors.black.withOpacity(0.08),
//                 //         blurRadius: 15,
//                 //         offset: const Offset(0, 8),
//                 //       ),
//                 //     ],
//                 //   ),
//                 //   child: Row(
//                 //     crossAxisAlignment: CrossAxisAlignment.center,
//                 //     children: [
//                 //
//                 //       /// 🖼 Circular Avatar (LEFT)
//                 //       CircleAvatar(
//                 //         radius: 50,
//                 //         backgroundColor: Colors.blue.shade100,
//                 //         backgroundImage:
//                 //         petPhoto != null ? MemoryImage(petPhoto!) : null,
//                 //         child: petPhoto == null
//                 //             ? Text(
//                 //           initials,
//                 //           style: const TextStyle(
//                 //             fontSize: 24,
//                 //             fontWeight: FontWeight.bold,
//                 //             color: Colors.blue,
//                 //           ),
//                 //         )
//                 //             : null,
//                 //       ),
//                 //
//                 //       const SizedBox(width: 16),
//                 //
//                 //       /// 📄 Doctor Details (CENTER)
//                 //       Expanded(
//                 //         child: Column(
//                 //           crossAxisAlignment: CrossAxisAlignment.start,
//                 //           children: [
//                 //
//                 //             Text(
//                 //               "Dr. ${_doctorName ?? ""}",
//                 //               style: TextStyle(
//                 //                 fontSize: 20,
//                 //                 fontWeight: FontWeight.bold,
//                 //                 color: isDark ? Colors.white : Colors.black,
//                 //               ),
//                 //             ),
//                 //
//                 //             const SizedBox(height: 6),
//                 //
//                 //             Text(
//                 //               _doctorEmail ?? "",
//                 //               style: TextStyle(
//                 //                 fontSize: 14,
//                 //                 color: isDark
//                 //                     ? Colors.white70
//                 //                     : Colors.black54,
//                 //               ),
//                 //             ),
//                 //           ],
//                 //         ),
//                 //       ),
//                 //
//                 //       /// ✏ EDIT BUTTON (RIGHT)
//                 //       InkWell(
//                 //         borderRadius: BorderRadius.circular(12),
//                 //         onTap: () async {
//                 //           if (_doctorEmail == null) return;
//                 //
//                 //           final result = await Navigator.push(
//                 //             context,
//                 //             MaterialPageRoute(
//                 //               builder: (_) =>
//                 //                   DoctorProfileUpdatePage(
//                 //                     email: _doctorEmail!,
//                 //                   ),
//                 //             ),
//                 //           );
//                 //
//                 //           if (result != null &&
//                 //               result["doctorName"] != null) {
//                 //             setState(() {
//                 //               _doctorName = result["doctorName"];
//                 //             });
//                 //           }
//                 //         },
//                 //         child: Container(
//                 //           padding: const EdgeInsets.all(10),
//                 //           decoration: BoxDecoration(
//                 //             color: Colors.blue.withOpacity(0.15),
//                 //             borderRadius: BorderRadius.circular(12),
//                 //           ),
//                 //           child: const Icon(
//                 //             Icons.edit,
//                 //             color: Colors.blue,
//                 //             size: 20,
//                 //           ),
//                 //         ),
//                 //       ),
//                 //     ],
//                 //   ),
//                 // ),
//                 /// 👤 PREMIUM PROFILE CARD
//                 Container(
//                   padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
//                   decoration: BoxDecoration(
//                     color: isDark
//                         ? Colors.white.withOpacity(0.08)
//                         : Colors.white.withOpacity(0.25),
//                     borderRadius: BorderRadius.circular(26),
//                     boxShadow: [
//                       BoxShadow(
//                         color: Colors.black.withOpacity(0.10),
//                         blurRadius: 20,
//                         offset: const Offset(0, 10),
//                       ),
//                     ],
//                   ),
//                   child: Row(
//                     crossAxisAlignment: CrossAxisAlignment.center,
//                     children: [
//
//                       /// 🖼 Avatar
//                       Container(
//                         decoration: BoxDecoration(
//                           shape: BoxShape.circle,
//                           boxShadow: [
//                             BoxShadow(
//                               color: Colors.black.withOpacity(0.15),
//                               blurRadius: 12,
//                               offset: const Offset(0, 6),
//                             )
//                           ],
//                         ),
//                         child: CircleAvatar(
//                           radius: 55, // 🔥 increased size
//                           backgroundColor: Colors.blue.shade100,
//                           backgroundImage:
//                           petPhoto != null ? MemoryImage(petPhoto!) : null,
//                           child: petPhoto == null
//                               ? Text(
//                             initials,
//                             style: const TextStyle(
//                               fontSize: 28,
//                               fontWeight: FontWeight.bold,
//                               color: Colors.blue,
//                             ),
//                           )
//                               : null,
//                         ),
//                       ),
//
//                       const SizedBox(width: 20),
//
//                       /// 🧑 Doctor Info
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text(
//                               "Dr. ${_doctorName ?? ""}",
//                               style: TextStyle(
//                                 fontSize: 22,
//                                 fontWeight: FontWeight.bold,
//                                 letterSpacing: 0.5,
//                                 color: isDark ? Colors.white : Colors.black,
//                               ),
//                             ),
//                             const SizedBox(height: 8),
//                             Text(
//                               _doctorEmail ?? "",
//                               style: TextStyle(
//                                 fontSize: 14,
//                                 color: isDark ? Colors.white70 : Colors.black54,
//                               ),
//                             ),
//                             const SizedBox(height: 14),
//
//                             /// 🔥 Proper Edit Button
//                             SizedBox(
//                               height: 38,
//                               child: ElevatedButton.icon(
//                                 style: ElevatedButton.styleFrom(
//                                   backgroundColor: Colors.blue,
//                                   shape: RoundedRectangleBorder(
//                                     borderRadius: BorderRadius.circular(10),
//                                   ),
//                                   elevation: 0,
//                                 ),
//                                 icon: const Icon(Icons.edit, size: 16, color: Colors.white),
//                                 label: const Text(
//                                   "Edit Profile",
//                                   style: TextStyle(
//                                     fontWeight: FontWeight.w600,
//                                     color: Colors.white,
//                                   ),
//                                 ),
//                                 onPressed: () async {
//                                   if (_doctorEmail == null) return;
//
//                                   final result = await Navigator.push(
//                                     context,
//                                     MaterialPageRoute(
//                                       builder: (_) => DoctorProfileUpdatePage(
//                                         email: _doctorEmail!,
//                                       ),
//                                     ),
//                                   );
//
//                                   if (result != null &&
//                                       result["doctorName"] != null) {
//                                     setState(() {
//                                       _doctorName = result["doctorName"];
//                                     });
//                                   }
//                                 },
//                               ),
//                             )
//                           ],
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//
//                 const SizedBox(height: 40),
//
//                 /// ⚙ SETTINGS TITLE
//                 //Text(
//                 //   "Settings",
//                 //   style: TextStyle(
//                 //     fontSize: 18,
//                 //     fontWeight: FontWeight.bold,
//                 //     color: isDark ? Colors.white : Colors.black,
//                 //   ),
//                 // ),
//
//                 const SizedBox(height: 14),
//
//                 _settingsCard(isDark),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _settingsCard(bool isDark) {
//     return Container(
//       decoration: BoxDecoration(
//         color: isDark
//             ? Colors.white.withOpacity(0.06)
//             : Colors.white.withOpacity(0.20),
//         borderRadius: BorderRadius.circular(20),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.08),
//             blurRadius: 12,
//             offset: const Offset(0, 6),
//           ),
//         ],
//       ),
//       child: Column(
//         children: [
//
//           /// 🌙 Dark Mode
//           Consumer<ThemeNotifier>(
//             builder: (_, theme, __) {
//               return SwitchListTile(
//                 contentPadding:
//                 const EdgeInsets.symmetric(horizontal: 16),
//                 secondary: const Icon(Icons.dark_mode, color: Colors.blue),
//                 title: const Text(
//                   "Dark Mode",
//                   style: TextStyle(fontWeight: FontWeight.w600),
//                 ),
//                 value: theme.isDark,
//                 onChanged: (_) => theme.toggleTheme(),
//               );
//             },
//           ),
//
//           const Divider(height: 1),
//
//           /// 🚪 Logout
//           ListTile(
//             leading: CircleAvatar(
//               radius: 18,
//               backgroundColor: Colors.red.withOpacity(0.15),
//               child: const Icon(
//                 Icons.logout,
//                 color: Colors.red,
//                 size: 20,
//               ),
//             ),
//             title: const Text(
//               "Logout",
//               style: TextStyle(
//                 fontWeight: FontWeight.w600,
//                 color: Colors.red,
//               ),
//             ),
//             onTap: _showLogoutDialog,
//           ),
//           ListTile(
//             leading: CircleAvatar(
//               radius: 18,
//               backgroundColor: Colors.red.withOpacity(0.15),
//               child: const Icon(
//                 Icons.delete_outline,
//                 color: Colors.red,
//                 size: 20,
//               ),
//             ),
//             title: const Text(
//               "Delete Account",
//               style: TextStyle(
//                 fontWeight: FontWeight.w600,
//                 color: Colors.red,
//               ),
//             ),
//             onTap: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(
//                   builder: (_) => DeleteAccountPage(),
//                 ),
//               );
//             },
//             //onTap: _showDeleteDialog,
//           ),
//         ],
//       ),
//     );
//   }
//
//   // Widget _profileTile({
//   //   required IconData icon,
//   //   required String title,
//   //   Color? color,
//   //   required VoidCallback onTap,
//   // }) {
//   //   return ListTile(
//   //     leading: Icon(icon, color: color ?? Colors.blue),
//   //     title: Text(
//   //       title,
//   //       style: TextStyle(
//   //         fontWeight: FontWeight.w600,
//   //         color: color,
//   //       ),
//   //     ),
//   //     onTap: onTap,
//   //   );
//   // }
//   Widget _profileTile({
//     required IconData icon,
//     required String title,
//     Color? color,
//     required VoidCallback onTap,
//   }) {
//     return ListTile(
//       leading: CircleAvatar(
//         radius: 18,
//         backgroundColor: (color ?? Colors.blue).withOpacity(0.15),
//         child: Icon(
//           icon,
//           color: color ?? Colors.blue,
//           size: 20,
//         ),
//       ),
//       title: Text(
//         title,
//         style: TextStyle(
//           fontWeight: FontWeight.w600,
//           color: color ?? Colors.black87,
//         ),
//       ),
//       trailing: const Icon(Icons.arrow_forward_ios, size: 14),
//       onTap: onTap,
//     );
//   }
//
//   void _showLogoutDialog() {
//     showDialog(
//       context: context,
//       builder: (_) =>
//           AlertDialog(
//             title: const Text("Logout"),
//             content: const Text(
//                 "Do you want to logout?"),
//             actions: [
//               TextButton(
//                 onPressed: () =>
//                     Navigator.pop(context),
//                 child: const Text("CANCEL"),
//               ),
//               ElevatedButton(
//                 style: ElevatedButton.styleFrom(
//                     backgroundColor: Colors.red),
//                 onPressed: () async {
//                   Navigator.pop(context);
//
//                   await SessionManager.setLastAlertCount(0);
//
//                   await SessionManager.logout();
//
//                   if (!mounted) return;
//
//                   Navigator.pushAndRemoveUntil(
//                     context,
//                     MaterialPageRoute(
//                         builder: (_) =>
//                             OwnerLoginPage()),
//                         (_) => false,
//                   );
//                 },
//                 child: const Text("YES"),
//               ),
//             ],
//           ),
//     );
//   }
//
//   void _showDeleteDialog() {
//     showDialog(
//       context: context,
//       builder: (_) =>
//           AlertDialog(
//             title: const Text("Delete Account"),
//             content: const Text(
//               "Do you want to delete your account permanently?",
//             ),
//             actions: [
//               TextButton(
//                 onPressed: () => Navigator.pop(context),
//                 child: const Text("CANCEL"),
//               ),
//               ElevatedButton(
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: Colors.red,
//                 ),
//                 onPressed: () async {
//                   Navigator.pop(context); // close dialog
//
//                   try {
//                     final email = await SessionManager.getLoggedUser();
//                     final role = await SessionManager.getUserRole(); // O or D
//
//                     if (email == null || role == null) {
//                       Fluttertoast.showToast(msg: "User session not found");
//                       return;
//                     }
//
//                     /// 🔥 1️⃣ CALL DEACTIVATE API
//                     final result = await DeactivateUserService()
//                         .deactivateUser(
//                       type: role,
//                       emailId: email,
//                     );
//
//                     if (result.toLowerCase().contains("success")) {
//
//                       /// 🔥 2️⃣ CLEAR SESSION COMPLETELY
//                       await SessionManager.clearAll();
//
//                       if (!mounted) return;
//
//                       /// 🔥 3️⃣ NAVIGATE TO SPLASH
//                       Navigator.pushAndRemoveUntil(
//                         context,
//                         MaterialPageRoute(
//                           builder: (_) => OnboardingScreen(),
//                         ),
//                             (_) => false,
//                       );
//                     } else {
//                       Fluttertoast.showToast(msg: result);
//                     }
//                   } catch (e) {
//                     Fluttertoast.showToast(msg: "Failed to delete account");
//                   }
//                 },
//                 child: const Text("DELETE"),
//               ),
//             ],
//           ),
//     );
//   }
//
// }
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/doctor_profile_service.dart';
import '../session_manager.dart';
import '../theme_notifier.dart';
import 'aboutusscreen.dart';
import 'changepasswordscreen.dart';
import 'deleteaccountpage.dart';
import 'doctor_update_screen.dart';
import 'owner_login_page.dart';

class DoctorProfileScreen extends StatefulWidget {
  const DoctorProfileScreen({super.key});

  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
  String? _doctorName;
  String? _doctorEmail;
  Uint8List? petPhoto;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadDoctorInfo();
  }

  Future<void> _loadDoctorInfo() async {
    try {
      final email = await SessionManager.getLoggedUser();
      if (email == null) return;

      final doctor = await DoctorProfileService().getDoctorByEmail(email: email);

      if (doctor == null) return;

      setState(() {
        _doctorName = doctor["DoctorName"]?.toString();
        _doctorEmail = doctor["EmailID"]?.toString();
        if ((doctor["Photo"] ?? "").toString().isNotEmpty) {
          petPhoto = _hexToBytes(doctor["Photo"]);
        }
        _loading = false;
      });

      await SessionManager.saveDoctorName(_doctorName ?? "");
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  Uint8List _hexToBytes(String hex) {
    hex = hex.replaceAll(" ", "");
    return Uint8List.fromList([
      for (int i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeNotifier>().isDark;
    final primaryColor = Colors.blue.shade400;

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

    final initials = (_doctorName ?? "D")
        .split(" ")
        .where((e) => e.isNotEmpty)
        .map((e) => e[0])
        .take(2)
        .join()
        .toUpperCase();

    return Container(
      decoration: BoxDecoration(gradient: gradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text("Profile Settings",
              style: TextStyle(fontWeight: FontWeight.w700, color: isDark ? Colors.white : Colors.black87)),
          centerTitle: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black87),
        ),
        body: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Column(
              children: [
                /// 👤 PROFILE CARD WITH SCALE ANIMATION
                TweenAnimationBuilder(
                  duration: const Duration(milliseconds: 600),
                  tween: Tween<double>(begin: 0.8, end: 1.0),
                  builder: (context, double scale, child) {
                    return Transform.scale(scale: scale, child: child);
                  },
                  child: _buildPremiumProfileCard(isDark, initials),
                ),

                const SizedBox(height: 30),

                /// ⚙ SETTINGS SECTION
                _buildAnimatedSectionTitle(isDark, "Security & Preferences"),
                const SizedBox(height: 12),
                _buildSettingsCard(isDark),

                const SizedBox(height: 25),

                /// ℹ EXPANDABLE INFO SECTION
                _buildAnimatedSectionTitle(isDark, "Support"),
                const SizedBox(height: 12),
                _buildExpandableSupportCard(isDark),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedSectionTitle(bool isDark, String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          color: isDark ? Colors.white54 : Colors.black54,
        ),
      ),
    );
  }

  Widget _buildPremiumProfileCard(bool isDark, String initials) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.08) : Colors.white.withOpacity(0.4),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              CircleAvatar(
                radius: 60,
                backgroundColor: Colors.blue.withOpacity(0.2),
                backgroundImage: petPhoto != null ? MemoryImage(petPhoto!) : null,
                child: petPhoto == null
                    ? Text(initials, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.blue))
                    : null,
              ),
              CircleAvatar(
                radius: 18,
                backgroundColor: Colors.blue,
                child: IconButton(
                  icon: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                  onPressed: () { /* Logic for changing photo */ },
                ),
              )
            ],
          ),
          const SizedBox(height: 16),
          Text(
            "Dr. ${_doctorName ?? ""}",
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black),
          ),
          Text(
            _doctorEmail ?? "",
            style: TextStyle(fontSize: 14, color: isDark ? Colors.white60 : Colors.black54),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () async {
              if (_doctorEmail == null) return;
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => DoctorProfileUpdatePage(email: _doctorEmail!)),
              );
              if (result != null && result["doctorName"] != null) {
                setState(() => _doctorName = result["doctorName"]);
              }
            },
            icon: const Icon(Icons.edit_note),
            label: const Text("Edit Profile Information"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              elevation: 0,
              minimumSize: const Size(double.infinity, 45),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsCard(bool isDark) {
    return _glassContainer(
      isDark,
      child: Column(
        children: [
          /// Dark Mode Switch
          Consumer<ThemeNotifier>(
            builder: (_, theme, __) {
              return SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined, color: Colors.orangeAccent),
                title: const Text("Dark Theme", style: TextStyle(fontWeight: FontWeight.w600)),
                value: theme.isDark,
                activeColor: Colors.blue,
                onChanged: (_) => theme.toggleTheme(),
              );
            },
          ),
          const Divider(height: 1, indent: 60),

          /// CHANGE PASSWORD BUTTON
          _profileTile(
            icon: Icons.lock_outline_rounded,
            title: "Change Password",
            iconBgColor: Colors.purple.withOpacity(0.15),
            iconColor: Colors.purple,
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ChangePasswordScreen()));
            },
          ),
          const Divider(height: 1, indent: 60),

          /// Logout
          _profileTile(
            icon: Icons.logout_rounded,
            title: "Logout Out",
            iconBgColor: Colors.red.withOpacity(0.15),
            iconColor: Colors.red,
            onTap: _showLogoutDialog,
          ),
          const Divider(height: 1, indent: 60),

          /// Delete Account
          _profileTile(
            icon: Icons.delete_forever_outlined,
            title: "Delete Account",
            iconColor: Colors.redAccent,
            iconBgColor: Colors.red.withOpacity(0.05),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) =>  DeleteAccountPage())),
          ),
        ],
      ),
    );
  }

  Widget _buildExpandableSupportCard(bool isDark) {
    return _glassContainer(
      isDark,
      child: ExpansionTile(
        leading: const Icon(Icons.help_outline, color: Colors.blue),
        title: const Text("About & Support", style: TextStyle(fontWeight: FontWeight.w600)),
        shape: const Border(), // Removes default border
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(60, 0, 20, 15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _profileTile(
                  icon: Icons.info,
                  title: "About Us",
                  iconBgColor: Colors.purple.withOpacity(0.15),
                  iconColor: Colors.purple,
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutUsScreen()));
                  },
                ),
                Text("App Version: 1.0.2", style: TextStyle(color: isDark ? Colors.white60 : Colors.black54)),
                const SizedBox(height: 8),
                //const Text("Need help? Contact us at support@clinic.com", style: TextStyle(color: Colors.blue, fontSize: 13)),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _glassContainer(bool isDark, {required Widget child}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white.withOpacity(0.3),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: child,
    );
  }

  Widget _profileTile({
    required IconData icon,
    required String title,
    required Color iconColor,
    required Color iconBgColor,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: iconBgColor, borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
      trailing: const Icon(Icons.chevron_right, size: 20),
      onTap: onTap,
    );
  }
  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (_) =>
          AlertDialog(
            title: const Text("Logout"),
            content: const Text(
                "Do you want to logout?"),
            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.pop(context),
                child: const Text("CANCEL"),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red),
                onPressed: () async {
                  Navigator.pop(context);

                  await SessionManager.setLastAlertCount(0);

                  await SessionManager.logout();

                  if (!mounted) return;

                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            OwnerLoginPage()),
                        (_) => false,
                  );
                },
                child: const Text("YES"),
              ),
            ],
          ),
    );
  }

// ... (Keep your _showLogoutDialog and _showDeleteDialog methods the same as your original code)
}