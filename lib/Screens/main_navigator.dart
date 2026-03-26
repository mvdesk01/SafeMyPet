import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:pet_alert/Screens/doctor_main_navigator.dart';
import 'package:pet_alert/Screens/doctor_search_screen.dart';
import 'package:pet_alert/Screens/pet_screen.dart';

import 'Homescreen.dart';
import 'OwnerProfileScreen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;
  DateTime? _lastBackPressTime;

  final List<Widget> _screens = [
    Homescreen(),
    DoctorSearchScreen(), // Index 0     // Index 1
    OwnerProfileScreen(),
    // PetsScreen(),   // Index 2
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return WillPopScope(
      onWillPop: _handleBackPress, // 👈 BACK PRESS LOGIC ADDED HERE
      child: Scaffold(
        body: _screens[_currentIndex],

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
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: "Home",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.local_hospital_outlined),
              activeIcon: Icon(Icons.local_hospital),
              label: "Book Appointment",
            ),

            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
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
