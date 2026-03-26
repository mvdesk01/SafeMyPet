// /*import 'package:flutter/material.dart';
// import 'package:fluttertoast/fluttertoast.dart';
// import 'package:google_fonts/google_fonts.dart';
//
// class PetsScreen extends StatefulWidget {
//   const PetsScreen({super.key});
//
//   @override
//   State<PetsScreen> createState() => _PetsScreenState();
// }
//
// class _PetsScreenState extends State<PetsScreen>
//     with SingleTickerProviderStateMixin {
//   int? selectedPetIndex;
//
//   final List<Map<String, String>> pets = [
//     {"name": "Buddy", "asset": "assets/dogimage1.jpg", "type": "Dog"},
//     {"name": "Milo", "asset": "assets/dogimage2.jpg", "type": "Dog"},
//     {"name": "Luna", "asset": "assets/cat1.jpg", "type": "Cat"},
//   ];
//
//   late AnimationController _controller;
//   late Animation<double> zoomAnim;
//   late Animation<double> fadeAnim;
//
//   @override
//   void initState() {
//     super.initState();
//
//     _controller =
//         AnimationController(vsync: this, duration: Duration(milliseconds: 500));
//
//     zoomAnim = CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
//     fadeAnim = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
//   }
//
//   void _selectPet(int index) {
//     setState(() => selectedPetIndex = index);
//     _controller.forward(from: 0);
//   }
//
//   // ------------------- PET CARD IN LIST -------------------
//   Widget _buildPetListItem(Map<String, String> pet, int index, bool isSelected) {
//     final selected = selectedPetIndex == index;
//
//     final double smallSize = 80;
//     final double largeSize = 115;
//
//     return GestureDetector(
//       onTap: () => _selectPet(index),
//       child: AnimatedContainer(
//         duration: Duration(milliseconds: 350),
//         padding: EdgeInsets.all(10),
//         margin: EdgeInsets.symmetric(horizontal: 12),
//         decoration: BoxDecoration(
//           color: Colors.white.withOpacity(selected ? 0.95 : 0.75),
//           borderRadius: BorderRadius.circular(20),
//           boxShadow: [
//             if (selected)
//               BoxShadow(
//                 color: Colors.black.withOpacity(.25),
//                 blurRadius: 15,
//                 offset: Offset(0, 7),
//               ),
//           ],
//         ),
//         child: Column(
//           children: [
//             AnimatedContainer(
//               duration: Duration(milliseconds: 350),
//               width: selected ? largeSize : smallSize,
//               height: selected ? largeSize : smallSize,
//               child: ClipRRect(
//                 borderRadius: BorderRadius.circular(18),
//                 child: Image.asset(
//                   pet["asset"]!,
//                   fit: BoxFit.cover,
//                   errorBuilder: (c, e, s) => Container(
//                     color: Colors.grey.shade200,
//                     child: Center(
//                       child: Icon(Icons.pets,
//                           size: 48, color: Colors.grey.shade500),
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//             SizedBox(height: 8),
//             Text(
//               pet["name"]!,
//               style: GoogleFonts.poppins(
//                 fontSize: selected ? 18 : 14,
//                 fontWeight: FontWeight.w600,
//                 color: Colors.blue.shade900,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildPetList() {
//     return SizedBox(
//       height: 180,
//       child: ListView.builder(
//         scrollDirection: Axis.horizontal,
//         padding: EdgeInsets.only(left: 25),
//         itemCount: pets.length,
//         itemBuilder: (context, index) =>
//             _buildPetListItem(pets[index], index, selectedPetIndex == index),
//       ),
//     );
//   }
//
//   // ---------------- FEATURE CARD ----------------
//   Widget _featureCard({
//     required IconData icon,
//     required Color iconColor,
//     required String label,
//     required VoidCallback onTap,
//   }) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//
//     return Container(
//       height: 120,
//       width: 120,
//       decoration: BoxDecoration(
//         color: isDark ? Colors.white.withOpacity(.10) : Colors.white,
//         borderRadius: BorderRadius.circular(22),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(.20),
//             blurRadius: 16,
//             offset: Offset(0, 8),
//           )
//         ],
//       ),
//       child: InkWell(
//         borderRadius: BorderRadius.circular(22),
//         onTap: onTap,
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(icon, size: 42, color: iconColor),
//             SizedBox(height: 10),
//             Text(
//               label,
//               style: GoogleFonts.poppins(
//                 fontSize: 14,
//                 fontWeight: FontWeight.w600,
//                 color: isDark ? Colors.white : Colors.black87,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   // ------------------- SELECTED PET ZOOM VIEW -------------------
//   Widget _selectedPetZoom() {
//     if (selectedPetIndex == null) return SizedBox.shrink();
//
//     final pet = pets[selectedPetIndex!];
//
//     return ScaleTransition(
//       scale: zoomAnim,
//       child: Container(
//         margin: EdgeInsets.only(bottom: 20),
//         child: CircleAvatar(
//           radius: 100,
//           backgroundColor: Colors.white,
//           backgroundImage: AssetImage(pet["asset"]!),
//         ),
//       ),
//     );
//   }
//
//   // ------------------- MAIN UI -------------------
//   @override
//   Widget build(BuildContext context) {
//     final petSelected = selectedPetIndex != null;
//
//     return Scaffold(
//       extendBodyBehindAppBar: true,
//
//       body: Container(
//         width: double.infinity,
//         height: double.infinity,
//
//         // ❤️ Gradient background
//         decoration: const BoxDecoration(
//           gradient: LinearGradient(
//             colors: [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
//             begin: Alignment.topCenter,
//             end: Alignment.bottomCenter,
//           ),
//         ),
//
//         child: SafeArea(
//           child: Column(
//             children: [
//               SizedBox(height: 10),
//
//               Text(
//                 "Pet Details",
//                 style: GoogleFonts.poppins(
//                   fontSize: 30,
//                   fontWeight: FontWeight.bold,
//                   color: Colors.white,
//                 ),
//               ),
//
//               SizedBox(height: 10),
//
//               // PET LIST
//               _buildPetList(),
//
//               // Selected pet zooms in
//               if (petSelected) _selectedPetZoom(),
//
//               // Selected Pet Name
//               if (petSelected)
//                 FadeTransition(
//                   opacity: fadeAnim,
//                   child: Text(
//                     pets[selectedPetIndex!]["name"]!,
//                     style: GoogleFonts.poppins(
//                       fontSize: 26,
//                       fontWeight: FontWeight.bold,
//                       color: Colors.white,
//                     ),
//                   ),
//                 ),
//
//               SizedBox(height: 28),
//
//               // ---------------- FEATURE CARDS (SHOW ONLY IF PET SELECTED) ----------------
//               if (petSelected)
//                 FadeTransition(
//                   opacity: fadeAnim,
//                   child: Column(
//                     children: [
//                       Row(
//                         mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                         children: [
//                           _featureCard(
//                             icon: Icons.info_outline,
//                             label: "Details",
//                             iconColor: Colors.purpleAccent,
//                             onTap: () => Fluttertoast.showToast(
//                                 msg: "Opening Details..."),
//                           ),
//                           _featureCard(
//                             icon: Icons.description_outlined,
//                             label: "Documents",
//                             iconColor: Colors.orangeAccent,
//                             onTap: () => Fluttertoast.showToast(
//                                 msg: "Opening Documents..."),
//                           ),
//                         ],
//                       ),
//
//                       SizedBox(height: 25),
//
//                       _featureCard(
//                         icon: Icons.monitor_weight,
//                         label: "Weight",
//                         iconColor: Colors.tealAccent,
//                         onTap: () => Fluttertoast.showToast(
//                             msg: "Opening Weight Tracker..."),
//                       )
//                     ],
//                   ),
//                 ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }*/
// ///already working
// /*
// import 'package:flutter/material.dart';
// import 'package:fluttertoast/fluttertoast.dart';
// import 'package:google_fonts/google_fonts.dart';
//
// import 'Petregistration_screen.dart';
//
// // TODO: Import your registration page
// // import 'pet_registration_page.dart';
//
// class PetsScreen extends StatefulWidget {
//   const PetsScreen({super.key});
//
//   @override
//   State<PetsScreen> createState() => _PetsScreenState();
// }
//
// class _PetsScreenState extends State<PetsScreen>
//     with SingleTickerProviderStateMixin {
//   int? selectedPetIndex;
//
//   final List<Map<String, String>> pets = [
//     {"name": "Buddy", "asset": "assets/dogimage1.jpg", "type": "Dog"},
//     {"name": "Milo", "asset": "assets/dogimage2.jpg", "type": "Dog"},
//     {"name": "Luna", "asset": "assets/cat1.jpg", "type": "Cat"},
//   ];
//
//   late AnimationController _controller;
//   late Animation<double> zoomAnim;
//   late Animation<double> fadeAnim;
//
//   @override
//   void initState() {
//     super.initState();
//
//     _controller =
//         AnimationController(vsync: this, duration: Duration(milliseconds: 500));
//
//     zoomAnim = CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
//     fadeAnim = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
//   }
//
//   void _selectPet(int index) {
//     setState(() => selectedPetIndex = index);
//     _controller.forward(from: 0);
//   }
//
//   // ------------------- PET CARD IN LIST -------------------
//   Widget _buildPetListItem(Map<String, String> pet, int index) {
//     final selected = selectedPetIndex == index;
//
//     final double bigSize = 115;
//     final double smallSize = 80;
//
//     return GestureDetector(
//       onTap: () => _selectPet(index),
//       child: AnimatedContainer(
//         duration: Duration(milliseconds: 350),
//         padding: EdgeInsets.all(10),
//         margin: EdgeInsets.symmetric(horizontal: 12),
//         decoration: BoxDecoration(
//           color: Colors.white.withOpacity(selected ? 0.95 : 0.75),
//           borderRadius: BorderRadius.circular(20),
//           boxShadow: [
//             if (selected)
//               BoxShadow(
//                 color: Colors.black.withOpacity(.25),
//                 blurRadius: 15,
//                 offset: Offset(0, 7),
//               ),
//           ],
//         ),
//         child: Column(
//           children: [
//             AnimatedContainer(
//               duration: Duration(milliseconds: 350),
//               width: selectedPetIndex == null ? bigSize : (selected ? smallSize : smallSize * 0.85),
//               height: selectedPetIndex == null ? bigSize : (selected ? smallSize : smallSize * 0.85),
//               child: ClipRRect(
//                 borderRadius: BorderRadius.circular(18),
//                 child: Image.asset(
//                   pet["asset"]!,
//                   fit: BoxFit.cover,
//                   errorBuilder: (c, e, s) => Container(
//                     color: Colors.grey.shade200,
//                     child: Center(
//                       child: Icon(Icons.pets,
//                           size: 48, color: Colors.grey.shade500),
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//             SizedBox(height: 8),
//             Text(
//               pet["name"]!,
//               style: GoogleFonts.poppins(
//                 fontSize: selectedPetIndex == null ? 18 : (selected ? 16 : 13),
//                 fontWeight: FontWeight.w600,
//                 color: Colors.blue.shade900,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildPetList() {
//     return SizedBox(
//       height: selectedPetIndex == null ? 230 : 150,
//       child: ListView.builder(
//         scrollDirection: Axis.horizontal,
//         padding: EdgeInsets.only(left: 25),
//         itemCount: pets.length,
//         itemBuilder: (context, index) =>
//             _buildPetListItem(pets[index], index),
//       ),
//     );
//   }
//
//   // ---------------- FEATURE CARD ----------------
//   Widget _featureCard({
//     required IconData icon,
//     required Color iconColor,
//     required String label,
//     required VoidCallback onTap,
//   }) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//
//     return Container(
//       height: 120,
//       width: 120,
//       decoration: BoxDecoration(
//         color: isDark ? Colors.white.withOpacity(.10) : Colors.white,
//         borderRadius: BorderRadius.circular(22),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(.20),
//             blurRadius: 16,
//             offset: Offset(0, 8),
//           )
//         ],
//       ),
//       child: InkWell(
//         borderRadius: BorderRadius.circular(22),
//         onTap: onTap,
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(icon, size: 42, color: iconColor),
//             SizedBox(height: 10),
//             Text(
//               label,
//               style: GoogleFonts.poppins(
//                 fontSize: 14,
//                 fontWeight: FontWeight.w600,
//                 color: isDark ? Colors.white : Colors.black87,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   // ------------------- SELECTED PET LARGE IMAGE -------------------
//   Widget _selectedPetZoom() {
//     final pet = pets[selectedPetIndex!];
//
//     return ScaleTransition(
//       scale: zoomAnim,
//       child: Container(
//         margin: EdgeInsets.only(bottom: 30),
//         child: CircleAvatar(
//           radius: 105,
//           backgroundColor: Colors.white,
//           backgroundImage: AssetImage(pet["asset"]!),
//         ),
//       ),
//     );
//   }
//
//   // ------------------- MAIN UI -------------------
//   @override
//   Widget build(BuildContext context) {
//     final petSelected = selectedPetIndex != null;
//
//     return Scaffold(
//       extendBodyBehindAppBar: true,
//
//       floatingActionButton: FloatingActionButton.extended(
//         backgroundColor: Colors.blueAccent,
//         label: Text("Add Pet", style: GoogleFonts.poppins()),
//         icon: Icon(Icons.add),
//         onPressed: () {
//           Navigator.push(
//             context,
//             MaterialPageRoute(builder: (_) => PetRegistrationPage()),
//           );
//         },
//       ),
//
//       body: Container(
//         width: double.infinity,
//         height: double.infinity,
//
//         // Gradient BG
//         decoration: const BoxDecoration(
//           gradient: LinearGradient(
//             colors: [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
//             begin: Alignment.topCenter,
//             end: Alignment.bottomCenter,
//           ),
//         ),
//
//         child: SafeArea(
//           child: Column(
//             children: [
//               SizedBox(height: petSelected ? 10 : 80),
//
//               // Title
//               Text(
//                 "Your Pets",
//                 style: GoogleFonts.poppins(
//                   fontSize: 30,
//                   fontWeight: FontWeight.bold,
//                   color: Colors.white,
//                 ),
//               ),
//
//               SizedBox(height: 20),
//
//               // PET LIST
//               _buildPetList(),
//
//               // GAP before selected image
//               if (petSelected) SizedBox(height: 20),
//
//               // Selected pet zoom view
//               if (petSelected) _selectedPetZoom(),
//
//               // Selected Pet Name
//               if (petSelected)
//                 FadeTransition(
//                   opacity: fadeAnim,
//                   child: Text(
//                     pets[selectedPetIndex!]["name"]!,
//                     style: GoogleFonts.poppins(
//                       fontSize: 26,
//                       fontWeight: FontWeight.bold,
//                       color: Colors.white,
//                     ),
//                   ),
//                 ),
//
//               SizedBox(height: 25),
//
//               // Feature cards only when pet is selected
//               if (petSelected)
//                 FadeTransition(
//                   opacity: fadeAnim,
//                   child: Column(
//                     children: [
//                       Row(
//                         mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                         children: [
//                           _featureCard(
//                             icon: Icons.info_outline,
//                             label: "Details",
//                             iconColor: Colors.purpleAccent,
//                             onTap: () => Fluttertoast.showToast(
//                                 msg: "Opening Details..."),
//                           ),
//                           _featureCard(
//                             icon: Icons.description_outlined,
//                             label: "Documents",
//                             iconColor: Colors.orangeAccent,
//                             onTap: () => Fluttertoast.showToast(
//                                 msg: "Opening Documents..."),
//                           ),
//                         ],
//                       ),
//
//                       SizedBox(height: 25),
//
//                       _featureCard(
//                         icon: Icons.monitor_weight,
//                         label: "Weight",
//                         iconColor: Colors.tealAccent,
//                         onTap: () => Fluttertoast.showToast(
//                             msg: "Opening Weight Tracker..."),
//                       ),
//                     ],
//                   ),
//                 ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
// */
// ///hardcoded
// /*import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:fluttertoast/fluttertoast.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:provider/provider.dart';
//
// import '../api/owner_details_service.dart';
// import '../session_manager.dart';
// import '../theme_notifier.dart';
// import 'Petregistration_screen.dart';
//
// // TODO: Add your PetRegistrationPage import
// // import 'pet_registration_page.dart';
//
// class PetsScreen extends StatefulWidget {
//   const PetsScreen({super.key});
//
//   @override
//   State<PetsScreen> createState() => _PetsScreenState();
// }
//
// class _PetsScreenState extends State<PetsScreen>
//     with SingleTickerProviderStateMixin {
//   int? selectedPetIndex;
//
//   final List<Map<String, String>> pets = [
//     {"name": "Buddy", "asset": "assets/dogimage1.jpg", "type": "Dog"},
//     {"name": "Milo", "asset": "assets/dogimage2.jpg", "type": "Dog"},
//     {"name": "Luna", "asset": "assets/cat1.jpg", "type": "Cat"},
//   ];
//
//   late AnimationController _controller;
//   late Animation<double> zoomAnim;
//   late Animation<double> fadeAnim;
//
//   @override
//   void initState() {
//     super.initState();
//
//     _controller =
//         AnimationController(vsync: this, duration: Duration(milliseconds: 500));
//
//     zoomAnim = CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
//     fadeAnim = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
//     _loadUserName();
//   }
//   Map<String, String> user = {
//     "name": "",
//     "ownerID":""
//   };
//   Future<void> _loadUserName() async {
//     try {
//       // Get logged-in user email (saved by SessionManager on login)
//       final email = await SessionManager.getLoggedUser();
//       if (email == null) return;
//
//       // Fetch details from API
//       final details = await OwnerDetailsService().getOwnerDetails(email: email);
//
//       setState(() {
//         user["name"] = details["fullName"] ?? "";
//         user["ownerID"] = details["OwnerID"] ?? "";
//       });
//     } catch (e) {
//       print("Error loading user name: $e");
//     }
//   }
//   void _selectPet(int index) {
//     setState(() => selectedPetIndex = index);
//     _controller.forward(from: 0);
//   }
//
//   void _toast(String text) {
//     Fluttertoast.showToast(
//       msg: text,
//       backgroundColor: Colors.black87,
//       textColor: Colors.white,
//     );
//   }
//
//   //------------------ PET LIST ITEM --------------------
//   Widget _buildPetListItem(Map<String, String> pet, int index,
//       Color primaryText, Color secondaryText, Color cardColor, Color shadow) {
//     final bool selected = selectedPetIndex == index;
//
//     final double bigSize = 125;
//     final double smallSize = 78;
//
//     return GestureDetector(
//       onTap: () => _selectPet(index),
//       child: AnimatedContainer(
//         duration: Duration(milliseconds: 350),
//         padding: EdgeInsets.all(10),
//         margin: EdgeInsets.symmetric(horizontal: 12),
//         decoration: BoxDecoration(
//           color: cardColor,
//           borderRadius: BorderRadius.circular(16),
//           boxShadow: [
//             BoxShadow(
//               color: shadow,
//               blurRadius: selected ? 16 : 8,
//               offset: Offset(0, 6),
//             ),
//           ],
//         ),
//         child: Column(
//           children: [
//             AnimatedContainer(
//               duration: Duration(milliseconds: 350),
//               width: selectedPetIndex == null
//                   ? bigSize
//                   : (selected ? smallSize : smallSize * 0.85),
//               height: selectedPetIndex == null
//                   ? bigSize
//                   : (selected ? smallSize : smallSize * 0.85),
//               child: ClipRRect(
//                 borderRadius: BorderRadius.circular(18),
//                 child: Image.asset(
//                   pet["asset"]!,
//                   fit: BoxFit.cover,
//                   errorBuilder: (c, e, s) => Center(
//                     child: Icon(Icons.pets, size: 48, color: secondaryText),
//                   ),
//                 ),
//               ),
//             ),
//             SizedBox(height: 8),
//             Text(
//               pet["name"]!,
//               style: GoogleFonts.poppins(
//                 fontSize:
//                 selectedPetIndex == null ? 18 : (selected ? 15 : 13),
//                 fontWeight: FontWeight.w600,
//                 color: primaryText,
//               ),
//             )
//           ],
//         ),
//       ),
//     );
//   }
//
//   //------------------ PET LIST --------------------
//   Widget _buildPetList(Color cardColor, Color primaryText,
//       Color secondaryText, Color shadow) {
//     return SizedBox(
//       height: selectedPetIndex == null ? 260 : 150,
//       child: ListView.builder(
//         scrollDirection: Axis.horizontal,
//         padding: EdgeInsets.only(left: 20),
//         itemCount: pets.length,
//         itemBuilder: (c, i) =>
//             _buildPetListItem(pets[i], i, primaryText, secondaryText, cardColor, shadow),
//       ),
//     );
//   }
//
//   //------------------ ZOOM PET IMAGE --------------------
//   Widget _selectedPetZoom(Color primaryText) {
//     final pet = pets[selectedPetIndex!];
//
//     return Column(
//       children: [
//         ScaleTransition(
//           scale: zoomAnim,
//           child: CircleAvatar(
//             radius: 110,
//             backgroundColor: Colors.white,
//             backgroundImage: AssetImage(pet["asset"]!),
//           ),
//         ),
//         SizedBox(height: 16),
//         FadeTransition(
//           opacity: fadeAnim,
//           child: Text(
//             pet["name"]!,
//             style: GoogleFonts.poppins(
//               fontSize: 28,
//               fontWeight: FontWeight.bold,
//               color: primaryText,
//             ),
//           ),
//         ),
//       ],
//     );
//   }
//
//   //------------------ FEATURE CARD --------------------
//   Widget _featureCard({
//     required IconData icon,
//     required String label,
//     required VoidCallback onTap,
//     required Color cardColor,
//     required Color primaryText,
//     required Color accent,
//     required Color shadow,
//   }) {
//     return Container(
//       height: 120,
//       width: 120,
//       decoration: BoxDecoration(
//         color: cardColor,
//         borderRadius: BorderRadius.circular(20),
//         boxShadow: [
//           BoxShadow(color: shadow, blurRadius: 14, offset: Offset(0, 6)),
//         ],
//       ),
//       child: InkWell(
//         borderRadius: BorderRadius.circular(20),
//         onTap: onTap,
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(icon, size: 40, color: accent),
//             SizedBox(height: 10),
//             Text(
//               label,
//               style: GoogleFonts.poppins(
//                 fontWeight: FontWeight.w600,
//                 fontSize: 14,
//                 color: primaryText,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   //------------------ MAIN UI --------------------
//   @override
//   Widget build(BuildContext context) {
//     final themeNotifier = Provider.of<ThemeNotifier>(context);
//     final bool isDark = themeNotifier.isDark;
//
//     // EXACT SAME COLORS AS HOMESCREEN
//     final backgroundGradient = isDark
//         ? LinearGradient(
//       colors: [Color(0xFF0F1724), Color(0xFF122231)],
//       begin: Alignment.topCenter,
//       end: Alignment.bottomCenter,
//     )
//         : LinearGradient(
//       colors: [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
//       begin: Alignment.topCenter,
//       end: Alignment.bottomCenter,
//     );
//
//     final primaryText = isDark ? Colors.white : Colors.blue.shade900;
//     final secondaryText =
//     isDark ? Colors.grey.shade300 : Colors.blueGrey.shade700;
//     final cardColor = isDark
//         ? Color(0xFF111827).withOpacity(.6)
//         : Colors.white.withOpacity(.95);
//     final shadowColor =
//     isDark ? Colors.black.withOpacity(.6) : Colors.black.withOpacity(.08);
//     final accent = isDark ? Color(0xFF60A5FA) : Color(0xFF3AA0FF);
//
//     final bool petSelected = selectedPetIndex != null;
//
//     return Scaffold(
//       extendBodyBehindAppBar: true,
//
//       floatingActionButton: FloatingActionButton.extended(
//         icon: Icon(Icons.add, color: Colors.white),
//         label: Text("Add Pet", style: GoogleFonts.poppins(color: Colors.white)),
//         backgroundColor: accent,
//         onPressed: () {
//           Navigator.push(
//             context,
//             MaterialPageRoute(
//               builder: (context) => PetRegistrationPage(
//                 ownerID: int.parse(user["ownerID"] ?? "0"),
//               ),
//             ),
//           );
//         },
//       ),
//
//       body: Container(
//         width: double.infinity,
//         height: double.infinity,
//         decoration: BoxDecoration(gradient: backgroundGradient),
//         child: SafeArea(
//           child: Column(
//             children: [
//               SizedBox(height: petSelected ? 10 : 80),
//
//               Text(
//                 "Your Pets",
//                 style: GoogleFonts.poppins(
//                   fontSize: 30,
//                   fontWeight: FontWeight.bold,
//                   color: primaryText,
//                 ),
//               ),
//
//               SizedBox(height: 20),
//
//               _buildPetList(cardColor, primaryText, secondaryText, shadowColor),
//
//               if (petSelected) SizedBox(height: 14),
//
//               if (petSelected) _selectedPetZoom(primaryText),
//
//               if (petSelected) SizedBox(height: 26),
//
//               if (petSelected)
//                 FadeTransition(
//                   opacity: fadeAnim,
//                   child: Column(
//                     children: [
//                       Row(
//                         mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                         children: [
//                           _featureCard(
//                             icon: Icons.info_outline,
//                             label: "Details",
//                             onTap: () => _toast("Opening Details..."),
//                             cardColor: cardColor,
//                             primaryText: primaryText,
//                             accent: Colors.purpleAccent,
//                             shadow: shadowColor,
//                           ),
//                           _featureCard(
//                             icon: Icons.description_outlined,
//                             label: "Documents",
//                             onTap: () => _toast("Opening Documents..."),
//                             cardColor: cardColor,
//                             primaryText: primaryText,
//                             accent: Colors.orangeAccent,
//                             shadow: shadowColor,
//                           ),
//                         ],
//                       ),
//                       SizedBox(height: 22),
//                       _featureCard(
//                         icon: Icons.monitor_weight,
//                         label: "Weight",
//                         onTap: () => _toast("Opening Weight Tracker..."),
//                         cardColor: cardColor,
//                         primaryText: primaryText,
//                         accent: Colors.tealAccent,
//                         shadow: shadowColor,
//                       ),
//                     ],
//                   ),
//                 ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }*/
//
// import 'dart:typed_data';
// import 'package:flutter/material.dart';
// import 'package:fluttertoast/fluttertoast.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:pet_alert/Screens/updatepetdetails_screen.dart';
// import 'package:pet_alert/Screens/updatevaccinationdetail.dart';
// import 'package:provider/provider.dart';
// import '../api/owner_details_service.dart';
// import '../api/pet_info_service.dart';
// import '../session_manager.dart';
// import '../theme_notifier.dart';
// import 'Petregistration_screen.dart';
// import 'microchopdetails_screen.dart';
//
//
// class PetsScreen extends StatefulWidget {
//   @override
//   _PetsScreenState createState() => _PetsScreenState();
// }
//
// class _PetsScreenState extends State<PetsScreen>
//     with SingleTickerProviderStateMixin {
//   int? selectedPetIndex;
//
//   late AnimationController _controller;
//   late Animation<double> zoomAnim;
//   late Animation<double> fadeAnim;
//
//   List<Map<String, dynamic>> petsFromAPI = [];
//   bool isPetLoading = true;
//
//   Map<String, String> user = {
//     "name": "",
//     "ownerID": "",
//   };
//
//   @override
//   void initState() {
//     super.initState();
//
//     _controller =
//         AnimationController(vsync: this, duration: Duration(milliseconds: 500));
//
//     zoomAnim = CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
//     fadeAnim = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
//
//     initializeData();
//   }
//
//   Future<void> initializeData() async {
//     await _loadUser();
//     await _loadPetDetails();
//   }
//
//   Future<void> _loadUser() async {
//     try {
//       final email = await SessionManager.getLoggedUser();
//       if (email == null) return;
//
//       final details =
//       await OwnerDetailsService().getOwnerDetails(email: email);
//
//       setState(() {
//         user["name"] = details["fullName"] ?? "";
//         user["ownerID"] = details["OwnerID"] ?? "";
//       });
//     } catch (e) {
//       print("Error loading user: $e");
//     }
//   }
//
//   Future<void> _loadPetDetails() async {
//     try {
//       setState(() => isPetLoading = true);
//
//       if ((user["ownerID"] ?? "").isEmpty) return;
//
//       final ownerID = int.parse(user["ownerID"]!);
//
//       final petList = await PetListService().getPetsByOwnerID(ownerID);
//
//       setState((){ petsFromAPI = petList;
//           if (petsFromAPI.isNotEmpty) {
//             selectedPetIndex = 0; // 🔥 Auto-select first pet
//             _controller.forward(from: 0);
//           }
//       });
//
//     } catch (e) {
//       print("ERROR LOADING PETS → $e");
//     } finally {
//       setState(() => isPetLoading = false);
//     }
//   }
//
//   void _selectPet(int index) {
//     setState(() => selectedPetIndex = index);
//     _controller.forward(from: 0);
//   }
//
//   Uint8List? _safePhotoBytes(dynamic pet) {
//     try {
//       final hex = pet["Photo"];
//       if (hex == null || hex.isEmpty || hex.length < 4) return null;
//
//       final cleanHex = hex.replaceAll(" ", "");
//       List<int> bytes = [];
//
//       for (int i = 0; i < cleanHex.length; i += 2) {
//         bytes.add(int.parse(cleanHex.substring(i, i + 2), radix: 16));
//       }
//
//       return Uint8List.fromList(bytes);
//     } catch (_) {
//       return null;
//     }
//   }
//
//   Widget _petCard(dynamic pet, int index, Color primaryText, Color cardColor) {
//     final selected = selectedPetIndex == index;
//
//     Uint8List? imgBytes = _safePhotoBytes(pet);
//
//     return GestureDetector(
//       onTap: () => _selectPet(index),
//       child: AnimatedContainer(
//         duration: Duration(milliseconds: 300),
//         margin: EdgeInsets.symmetric(horizontal: 12),
//         padding: EdgeInsets.all(10),
//         decoration: BoxDecoration(
//           color: cardColor,
//           borderRadius: BorderRadius.circular(18),
//           border: selected ? Border.all(color: Colors.blueAccent, width: 2) : null,
//         ),
//         child: Column(
//           children: [
//             AnimatedContainer(
//               duration: Duration(milliseconds: 300),
//               width: selected ? 110 : 75,
//               height: selected ? 110 : 75,
//               child: ClipRRect(
//                 borderRadius: BorderRadius.circular(16),
//                 child: imgBytes == null
//                     ? Container(
//                   color: Colors.white,
//                   child: Icon(Icons.pets,
//                       size: 60, color: primaryText),
//                 )
//                     : Image.memory(imgBytes, fit: BoxFit.cover),
//               ),
//             ),
//             SizedBox(height: 8),
//             Text(
//               pet["PetName"] ?? "",
//               style: GoogleFonts.poppins(
//                 fontWeight: FontWeight.w600,
//                 color: primaryText,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _optionsCard({
//     required IconData icon,
//     required String label,
//     required Color accentColor,
//     required VoidCallback onTap,
//     required bool isDark,
//     required Color textColor,
//   })
//   {
//     final bgColor = isDark
//         ? const Color(0xFF1F2937) // dark slate
//         : Colors.white;
//
//     final shadowColor = isDark
//         ? Colors.black.withOpacity(.6)
//         : Colors.black.withOpacity(.12);
//
//     return GestureDetector(
//       onTap: onTap,
//       child: Container(
//         height: 130,
//         width: 130,
//         decoration: BoxDecoration(
//           color: bgColor,
//           borderRadius: BorderRadius.circular(22),
//           boxShadow: [
//             BoxShadow(
//               color: shadowColor,
//               blurRadius: 16,
//               offset: const Offset(0, 8),
//             ),
//           ],
//           border: Border.all(
//             color: accentColor.withOpacity(.25),
//             width: 1,
//           ),
//         ),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Container(
//               padding: const EdgeInsets.all(12),
//               decoration: BoxDecoration(
//                 color: accentColor.withOpacity(.15),
//                 shape: BoxShape.circle,
//               ),
//               child: Icon(icon, size: 34, color: accentColor),
//             ),
//             const SizedBox(height: 12),
//             Text(
//               label,
//               textAlign: TextAlign.center,
//               style: GoogleFonts.poppins(
//                 fontSize: 14,
//                 fontWeight: FontWeight.w600,
//                 color: textColor,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//
//   Widget _zoomSection(
//       dynamic pet,
//       Color primaryText,
//       Color cardColor,
//       bool isDark, // 👈 ADD THIS
//       ) {
//     Uint8List? imgBytes = _safePhotoBytes(pet);
//
//     return Column(
//       children: [
//         // ENLARGED PET IMAGE
//         // ScaleTransition(
//         //   scale: zoomAnim,
//         //   child: CircleAvatar(
//         //     radius: 80,
//         //     backgroundImage: imgBytes != null
//         //         ? MemoryImage(imgBytes)
//         //         : AssetImage("assets/dogimage1.jpg") as ImageProvider,
//         //   ),
//         // ),
//
//         SizedBox(height: 18),
//
//         // PET NAME
//         FadeTransition(
//           opacity: fadeAnim,
//           child: Text(
//             pet["PetName"].toString().toUpperCase(),
//             style: GoogleFonts.poppins(
//               fontSize: 30,
//               fontWeight: FontWeight.bold,
//               color: primaryText,
//             ),
//           ),
//         ),
//
//         SizedBox(height: 10),
//
//         // SPECIES NAME
//         FadeTransition(
//           opacity: fadeAnim,
//           child: Text(
//             pet["SpeciesName"] ?? "",
//             style: GoogleFonts.poppins(
//               fontSize: 16,
//               fontStyle: FontStyle.italic,
//               color: primaryText.withOpacity(.8),
//             ),
//           ),
//         ),
//
//         SizedBox(height: 25),
//
//         // THREE OPTION CARDS
//         FadeTransition(
//           opacity: fadeAnim,
//           child: Column(
//             children: [
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                 children: [
//                   _optionsCard(
//                     icon: Icons.info_outline,
//                     label: "Update\nDetails",
//                     accentColor: Colors.purpleAccent,
//                     isDark: isDark,
//                     textColor: primaryText,
//                     onTap: () async {
//                       final selectedPet = petsFromAPI[selectedPetIndex!];
//                       final updated = await Navigator.push(
//                         context,
//                         MaterialPageRoute(
//                           builder: (_) =>
//                               UpdatePetDetailsPage(petData: selectedPet),
//                         ),
//                       );
//                       if (updated == true) {
//                         _loadPetDetails();
//                       }
//                     },
//                   ),
//
//                   _optionsCard(
//                     icon: Icons.qr_code,
//                     label: "Microchip\nDetails",
//                     accentColor: Colors.orangeAccent,
//                     isDark: isDark,
//                     textColor: primaryText,
//                     onTap: () async {
//                       final selectedPet = petsFromAPI[selectedPetIndex!];
//                       final updated = await Navigator.push(
//                         context,
//                         MaterialPageRoute(
//                           builder: (_) =>
//                               ChipUpdatePage(petData: selectedPet),
//                         ),
//                       );
//                       if (updated == true) {
//                         _loadPetDetails();
//                       }
//                     },
//                   ),
//                 ],
//               ),
//
//               SizedBox(height: 20),
//
//               // _optionsCard(
//               //        icon: Icons.medical_information,
//               //        label: "Vaccination\nDocs",
//               //         accentColor: Colors.tealAccent,
//               //         isDark: isDark,
//               //         textColor: primaryText, // ✅ NOT Colors.black
//               //         onTap: () async {
//               //         final selectedPet = petsFromAPI[selectedPetIndex!];
//               //         final updated = await Navigator.push(
//               //         context,
//               //         MaterialPageRoute(
//               //         builder: (_) =>
//               //         VaccinationUpdatePage(petData: selectedPet),
//               //         ),
//               //         );
//               //         if (updated == true) {
//               //         _loadPetDetails();
//               //     }
//               //         },
//               // ),
//             ],
//           ),
//         )
//       ],
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Provider.of<ThemeNotifier>(context);
//     final isDark = theme.isDark;
//
//     final backgroundGradient = LinearGradient(
//       colors: isDark
//           ? [Color(0xFF0F1724), Color(0xFF122231)]
//           : [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
//       begin: Alignment.topCenter,
//       end: Alignment.bottomCenter,
//     );
//
//     final primaryText = isDark ? Colors.white : Colors.blue.shade900;
//     final cardColor =
//     isDark ? Colors.white.withOpacity(.08) : Colors.white.withOpacity(.20);
//     final accent = isDark ? Colors.blue.shade300 : Colors.blue.shade700;
//
//     return Scaffold(
//       extendBodyBehindAppBar: true,
//       floatingActionButton: FloatingActionButton.extended(
//         icon: Icon(Icons.add, color: Colors.white),
//         label: Text("Add Pet", style: GoogleFonts.poppins(color: Colors.white)),
//         backgroundColor: accent,
//         onPressed: () {
//           Navigator.push(
//             context,
//             MaterialPageRoute(
//               builder: (_) => PetRegistrationPage(
//                 ownerID: int.parse(user["ownerID"] ?? "0"),
//               ),
//             ),
//           );
//         },
//       ),
//       body: Container(
//         decoration: BoxDecoration(gradient: backgroundGradient),
//         child: SafeArea(
//           child: isPetLoading
//               ? Center(child: CircularProgressIndicator(color: Colors.white))
//               : Column(
//             children: [
//               SizedBox(height: 20),
//               Text("Your Pets",
//                   style: GoogleFonts.poppins(
//                       color: primaryText,
//                       fontSize: 28,
//                       fontWeight: FontWeight.bold)),
//               SizedBox(height: 20),
//
//               // ---------- PET LIST ----------
//               SizedBox(
//                 height: 180,
//                 child: ListView.builder(
//                   scrollDirection: Axis.horizontal,
//                   padding: EdgeInsets.only(left: 20),
//                   itemCount: petsFromAPI.length,
//                   itemBuilder: (_, i) =>
//                       _petCard(petsFromAPI[i], i, primaryText, cardColor),
//                 ),
//               ),
//
//               if (selectedPetIndex != null) SizedBox(height: 20),
//
//               // ---------- ZOOM + OPTIONS ----------
//               if (selectedPetIndex != null)
//                 Expanded(
//                   child: SingleChildScrollView(
//                     child: _zoomSection(
//                       petsFromAPI[selectedPetIndex!],
//                       primaryText,
//                       cardColor,
//                       isDark, // 👈 PASS IT
//                     ),
//                   ),
//                 ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
//
//
