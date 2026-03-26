import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'Doctorprofilescreen.dart';
import 'doctor_main_navigator.dart';

class DoctorBottomNavScreen extends StatefulWidget {
  const DoctorBottomNavScreen({Key? key}) : super(key: key);

  @override
  State<DoctorBottomNavScreen> createState() =>
      _DoctorBottomNavScreenState();
}
class _DoctorBottomNavScreenState extends State<DoctorBottomNavScreen> {
  int _currentIndex = 0;
  DateTime? _lastBackPressTime;

  final List<Widget> _pages = const [
    Doctorhomescreen(),
    DoctorProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return WillPopScope(
      onWillPop: _handleBackPress, // 👈 BACK PRESS LOGIC ADDED HERE
      child: Scaffold(
        body: _pages[_currentIndex],

        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() => _currentIndex = index);
          },
          backgroundColor: isDark ? Colors.black : Colors.white,
          elevation: 10,
          selectedItemColor: isDark ? Colors.tealAccent : Colors.blueAccent,
          unselectedItemColor: isDark ? Colors.white70 : Colors.black54,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              label: "Home",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_rounded),
              label: "Account",
            ),
          ],
        ),
      ),
    );
  }

  /// ----------- BACK BUTTON HANDLER -----------
  Future<bool> _handleBackPress() async {
    // CASE 1️⃣ → If NOT on home screen → Go to home screen
    if (_currentIndex != 0) {
      setState(() => _currentIndex = 0);
      return false; // prevent exiting app
    }

    // CASE 2️⃣ → If on home screen → Press twice to exit
    DateTime now = DateTime.now();

    if (_lastBackPressTime == null ||
        now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
      _lastBackPressTime = now;
      Fluttertoast.showToast(
        msg: "Press back again to exit",
        backgroundColor: Colors.black87,
        textColor: Colors.white,
      );

      return false; // don't exit
    }

    // Second back press → exit the app
    return true;
  }
}

// class _DoctorBottomNavScreenState extends State<DoctorBottomNavScreen> {
//   int _currentIndex = 0;
//   DateTime? _lastBackPressTime;
//
//
//   final List<Widget> _pages = const [
//     Doctorhomescreen(),
//     DoctorProfileScreen(),
//   ];
//
//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//
//     return WillPopScope(
//         onWillPop: _handleBackPress, // 👈 BACK PRESS LOGIC ADDED HERE
//         child: Scaffold(
//       body: IndexedStack(
//         index: _currentIndex,
//         children: _pages,
//       ),
//
//       bottomNavigationBar: Container(
//         decoration: BoxDecoration(
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withOpacity(0.08),
//               blurRadius: 10,
//             ),
//           ],
//         ),
//         child: BottomNavigationBar(
//           currentIndex: _currentIndex,
//           onTap: (index) {
//             setState(() => _currentIndex = index);
//           },
//           type: BottomNavigationBarType.fixed,
//           selectedItemColor: Colors.blue,
//           unselectedItemColor:
//           isDark ? Colors.white60 : Colors.grey,
//           backgroundColor:
//           isDark ? const Color(0xFF122231) : Colors.white,
//           elevation: 0,
//           items: const [
//             BottomNavigationBarItem(
//               icon: Icon(Icons.home_rounded),
//               label: "Home",
//             ),
//             BottomNavigationBarItem(
//               icon: Icon(Icons.person_rounded),
//               label: "Account",
//             ),
//           ],
//         ),
//       ),
//     )
//     );
//   }
// }
// Future<bool> _handleBackPress() async {
//   // CASE 1️⃣ → If NOT on home screen → Go to home screen
//   if (_currentIndex != 0) {
//     setState(() => _currentIndex = 0);
//     return false; // prevent exiting app
//   }
//
//   // CASE 2️⃣ → If on home screen → Press twice to exit
//   DateTime now = DateTime.now();
//
//   if (_lastBackPressTime == null ||
//       now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
//     _lastBackPressTime = now;
//     Fluttertoast.showToast(
//       msg: "Press back again to exit",
//       backgroundColor: Colors.black87,
//       textColor: Colors.white,
//     );
//
//     return false; // don't exit
//   }
//
//   // Second back press → exit the app
//   return true;
// }
