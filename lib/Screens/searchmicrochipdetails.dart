//  import 'package:flutter/cupertino.dart';
// import 'package:flutter/material.dart';
// import 'package:fluttertoast/fluttertoast.dart';
// import 'package:provider/provider.dart';
// import 'package:url_launcher/url_launcher.dart';
//
// import '../api/microchipsearch_service.dart';
// import '../theme_notifier.dart';
//
// class Searchmicrochip extends StatefulWidget{
//
// const Searchmicrochip({super.key});
//
//   @override
//   State<Searchmicrochip> createState() => Searchmicrochipstate();
// }
//
//
//  class Searchmicrochipstate extends State<Searchmicrochip> {
//    final TextEditingController _chipController = TextEditingController();
//    final _formKey = GlobalKey<FormState>();
//
//    bool _loading = false;
//    Map<String, dynamic>? _result;
//
//    Future<void> _searchMicrochip() async {
//      if (!_formKey.currentState!.validate()) return;
//
//      setState(() {
//        _loading = true;
//        _result = null;
//      });
//
//      try {
//        final data = await MicrochipSearchService().getmicrochipdetails(
//          microchipnumber: _chipController.text.trim(),
//        );
//
//        if (data == null) {
//          Fluttertoast.showToast(msg: "No pet found with this ID");
//        } else {
//          setState(() => _result = data);
//        }
//      } catch (e) {
//        Fluttertoast.showToast(msg: "Search failed. Check connection.");
//      } finally {
//        setState(() => _loading = false);
//      }
//    }
//
//    @override
//    @override
//    Widget build(BuildContext context) {
//      final isDark = Provider.of<ThemeNotifier>(context).isDark;
//
//      // Your exact gradients preserved
//      final gradient = isDark
//          ? const LinearGradient(
//        colors: [Color(0xFF0F1724), Color(0xFF122231)],
//        begin: Alignment.topCenter,
//        end: Alignment.bottomCenter,
//      )
//          : const LinearGradient(
//        colors: [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
//        begin: Alignment.topCenter,
//        end: Alignment.bottomCenter,
//      );
//
//      final primaryText = isDark ? Colors.white : Colors.black;
//      final secondaryText = isDark ? Colors.grey.shade300 : Colors.black87;
//      final cardColor = isDark ? Colors.white.withOpacity(.08) : Colors.white.withOpacity(.9);
//      final accent = isDark ? const Color(0xFF60A5FA) : const Color(0xFF3AA0FF);
//
//      return Container(
//        // FIXED: This ensures the background covers 100% of the screen height
//        width: double.infinity,
//        height: double.infinity,
//        decoration: BoxDecoration(gradient: gradient),
//        child: Scaffold(
//          backgroundColor: Colors.transparent, // Background comes from the Container
//          extendBodyBehindAppBar: true,
//          body: SafeArea(
//            child: SingleChildScrollView(
//              physics: const BouncingScrollPhysics(),
//              padding: const EdgeInsets.symmetric(horizontal: 24),
//              child: Column(
//                crossAxisAlignment: CrossAxisAlignment.start,
//                children: [
//                  _buildHeader(primaryText),
//                  const SizedBox(height: 25),
//
//                  // -------- HELPER NOTE (PRESERVED) --------
//                  Container(
//                    padding: const EdgeInsets.all(16),
//                    decoration: BoxDecoration(
//                      color: primaryText.withOpacity(0.05),
//                      borderRadius: BorderRadius.circular(15),
//                    ),
//                    child: Column(
//                      crossAxisAlignment: CrossAxisAlignment.start,
//                      children: [
//                        Text(
//                          "Found someone's pet?",
//                          style: TextStyle(
//                            color: primaryText,
//                            fontSize: 18,
//                            fontWeight: FontWeight.bold,
//                          ),
//                        ),
//                        const SizedBox(height: 12),
//                        _stepRow("1️⃣", "Search its collar for microchip.", secondaryText),
//                        _stepRow("2️⃣", "Take it to a nearby vet and get it scanned.", secondaryText),
//                        _stepRow("3️⃣", "Enter the 10-digit microchip number below.", secondaryText),
//                        _stepRow("4️⃣", "Contact the owner to help in reuniting the pet.", secondaryText),
//                      ],
//                    ),
//                  ),
//
//                  const SizedBox(height: 30),
//
//                  // -------- SEARCH CARD --------
//                  _buildSearchCard(cardColor, accent, isDark, primaryText),
//
//                  const SizedBox(height: 30),
//
//                  // -------- RESULT CARD WITH ANIMATION --------
//                  AnimatedSwitcher(
//                    duration: const Duration(milliseconds: 500),
//                    transitionBuilder: (Widget child, Animation<double> animation) {
//                      return FadeTransition(
//                        opacity: animation,
//                        child: SlideTransition(
//                          position: Tween<Offset>(
//                            begin: const Offset(0, 0.1),
//                            end: Offset.zero,
//                          ).animate(animation),
//                          child: child,
//                        ),
//                      );
//                    },
//                    child: _result != null
//                        ? _buildResultCard(cardColor, primaryText, accent)
//                        : const SizedBox.shrink(),
//                  ),
//
//                  const SizedBox(height: 40),
//                ],
//              ),
//            ),
//          ),
//        ),
//      );
//    }
//
// // Helper for the steps list
//    Widget _stepRow(String emoji, String text, Color color) {
//      return Padding(
//        padding: const EdgeInsets.only(bottom: 8.0),
//        child: Row(
//          crossAxisAlignment: CrossAxisAlignment.start,
//          children: [
//            Text(emoji, style: const TextStyle(fontSize: 14)),
//            const SizedBox(width: 10),
//            Expanded(
//              child: Text(
//                text,
//                style: TextStyle(color: color, fontSize: 14, height: 1.4),
//              ),
//            ),
//          ],
//        ),
//      );
//    }
//    Widget _buildAppBar(Color color) {
//      return Padding(
//        padding: const EdgeInsets.symmetric(vertical: 10),
//        child: Row(
//          children: [
//            IconButton(
//              icon: Icon(Icons.arrow_back_ios_new, color: color, size: 20),
//              onPressed: () => Navigator.pop(context),
//            ),
//            Expanded(
//              child: Text(
//                "Microchip Registry",
//                textAlign: TextAlign.center,
//                style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 20, letterSpacing: -0.5),
//              ),
//            ),
//            const SizedBox(width: 48),
//          ],
//        ),
//      );
//    }
//
//    Widget _buildHeader(Color color) {
//      return Column(
//        children: [
//          const Icon(Icons.pets, size: 40, color: Colors.black),
//          const SizedBox(height: 12),
//          Text(
//            "Help in reuniting the pet",
//            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18),
//          ),
//          const SizedBox(height: 8),
//          Text(
//            "Every second counts. Enter the microchip ID to find the owner's contact information immediately.",
//            textAlign: TextAlign.center,
//            style: TextStyle(color: color.withOpacity(0.8), fontSize: 13),
//          ),
//        ],
//      );
//    }
//
//    Widget _buildSearchCard(Color cardColor, Color accent, bool isDark, Color primary) {
//      return Container(
//        padding: const EdgeInsets.all(22),
//        decoration: BoxDecoration(
//          color: cardColor,
//          borderRadius: BorderRadius.circular(24),
//          boxShadow: [
//            BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10))
//          ],
//        ),
//        child: Form(
//          key: _formKey,
//          child: Column(
//            children: [
//              TextFormField(
//                controller: _chipController,
//                maxLength: 10,
//                style: TextStyle(color: primary, fontWeight: FontWeight.bold),
//                decoration: InputDecoration(
//                  labelText: "Microchip Number",
//                  labelStyle: TextStyle(color: primary.withOpacity(0.7)),
//                  prefixIcon: Icon(Icons.search, color: accent),
//                  enabledBorder: OutlineInputBorder(
//                    borderRadius: BorderRadius.circular(16),
//                    borderSide: BorderSide(color: primary.withOpacity(0.1)),
//                  ),
//                  focusedBorder: OutlineInputBorder(
//                    borderRadius: BorderRadius.circular(16),
//                    borderSide: BorderSide(color: accent, width: 2),
//                  ),
//                ),
//                validator: (v) => (v == null || v.length != 10) ? "Please enter 10 digits" : null,
//              ),
//              const SizedBox(height: 10),
//              SizedBox(
//                width: double.infinity,
//                height: 56,
//                child: ElevatedButton(
//                  style: ElevatedButton.styleFrom(
//                    backgroundColor: Colors.blueAccent,
//                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//                  ),
//                  onPressed: _loading ? null : _searchMicrochip,
//                  child: _loading
//                      ? const CircularProgressIndicator(color: Colors.white)
//                      : const Text("SEARCH REGISTRY", style: TextStyle(color:Colors.white,fontWeight: FontWeight.bold, letterSpacing: 1)),
//                ),
//              ),
//            ],
//          ),
//        ),
//      );
//    }
//    Widget _buildResultCard(Color cardColor, Color primary, Color accent) {
//      return Container(
//        width: double.infinity,
//        padding: const EdgeInsets.all(24),
//        decoration: BoxDecoration(
//          color: cardColor,
//          borderRadius: BorderRadius.circular(24),
//          border: Border.all(color: Colors.green.withOpacity(0.3), width: 1.5),
//        ),
//        child: Column(
//          children: [
//            Text("PET FOUND", style: TextStyle(color: primary, fontWeight: FontWeight.w900, fontSize: 18)),
//            const Divider(height: 30),
//            _detailRow("Pet Name", _result!["PetName"].toString().toUpperCase(), primary),
//            _detailRow("Breed", "${_result!["Species"]} - ${_result!["Breed"]}", primary),
//            const Divider(height: 30),
//            Text("OWNER DETAILS", style: TextStyle(color: primary, fontWeight: FontWeight.w900, fontSize: 18)),
//            _detailRow("OWNER NAME", _result!["OwnerName"].toString().toUpperCase(), primary),
//            _detailRow("OWNER ADDRESS", "${_result!["OwnerAddress"]} - ${_result!["City"]}-${_result!["State"]}", primary),
//            Text("Help in reuniting the pet by calling the owner below:",
//                textAlign: TextAlign.center,
//                style: TextStyle(color: primary.withOpacity(0.7), fontSize: 13, fontStyle: FontStyle.italic)),
//            const SizedBox(height: 20),
//            SizedBox(
//              width: double.infinity,
//              height: 58,
//              child: ElevatedButton.icon(
//                onPressed: () => _opendialpad(context),
//                icon: const Icon(Icons.phone_forwarded, color: Colors.white),
//                label: const Text("CALL OWNER", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
//                style: ElevatedButton.styleFrom(
//                  backgroundColor: Colors.green.shade600,
//                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
//                ),
//              ),
//            ),
//          ],
//        ),
//      );
//    }
//    Widget _detailRow(String title, String value, Color textColor) {
//      return Padding(
//        padding: const EdgeInsets.only(bottom: 12),
//        child: Row(
//          mainAxisAlignment: MainAxisAlignment.spaceBetween,
//          children: [
//            Text(title, style: TextStyle(color: textColor.withOpacity(0.6), fontWeight: FontWeight.w500)),
//            Text(value, style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
//          ],
//        ),
//      );
//    }
//
//    void _opendialpad(BuildContext context) async {
//      final phone = _result!["MobileNo"];
//      if (phone == null) return;
//      final Uri phoneUri = Uri(scheme: 'tel', path: phone);
//      if (await canLaunchUrl(phoneUri)) {
//        await launchUrl(phoneUri);
//      } else {
//        Fluttertoast.showToast(msg: "Could not open dialer");
//      }
//    }
//  }
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../api/microchipsearch_service.dart';
import '../session_manager.dart';
import '../theme_notifier.dart';

// Note: Ensure your SessionManager, MicrochipSearchService, and ThemeNotifier are imported correctly.

class Searchmicrochip extends StatefulWidget {
  const Searchmicrochip({super.key});

  @override
  State<Searchmicrochip> createState() => Searchmicrochipstate();
}

class Searchmicrochipstate extends State<Searchmicrochip> {
  final TextEditingController _chipController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _loading = false;
  Map<String, dynamic>? _result;
  String? _userRole; // Role 'D' for Doctor, null/blank for others

  @override
  void initState() {
    super.initState();
    _checkRole();
  }

  Future<void> _checkRole() async {
    // Replace with your actual session fetching logic
    // e.g., final role = await SessionManager.getUserRole();
    final role = await SessionManager.getUserRole();
    setState(() {
      _userRole = role;
    });
  }

  // Future<void> _searchMicrochip() async {
  //   if (!_formKey.currentState!.validate()) return;
  //
  //   setState(() {
  //     _loading = true;
  //     _result = null;
  //   });
  //
  //   try {
  //     final data = await MicrochipSearchService().getmicrochipdetails(
  //       microchipnumber: _chipController.text.trim(),
  //     );
  //
  //     if (data == null) {
  //       Fluttertoast.showToast(msg: "No pet found with this ID");
  //     } else {
  //       setState(() => _result = data);
  //     }
  //   } catch (e) {
  //     Fluttertoast.showToast(msg: "Search failed. Check connection.");
  //   } finally {
  //     setState(() => _loading = false);
  //   }
  // }
  Future<void> _searchMicrochip() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _result = null;
    });

    try {
      final data = await MicrochipSearchService().getmicrochipdetails(
        microchipnumber: _chipController.text.trim(),
      );

      // 🔥 If API returned null OR missing PetName
      if (data == null ||
          data["PetName"] == null ||
          data["PetName"].toString().isEmpty) {

        setState(() => _result = {"error": true});

        return;
      }

      setState(() => _result = data);

    } catch (e) {
      setState(() => _result = {"error": true});
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeNotifier>(context).isDark;
    final isDoctor = _userRole == 'D';

    final gradient = isDark
        ? const LinearGradient(
      colors: [Color(0xFF0F1724), Color(0xFF122231)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    )
        : const LinearGradient(
      colors: [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );

    final primaryText = isDark ? Colors.white : Colors.black;
    final secondaryText = isDark ? Colors.grey.shade300 : Colors.black87;
    final cardColor = isDark ? Colors.white.withOpacity(.08) : Colors.white.withOpacity(.9);
    final accent = isDark ? const Color(0xFF60A5FA) : const Color(0xFF3AA0FF);

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(gradient: gradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: _buildAppBar(primaryText),
        body: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),

                // --- HEADER LOGIC ---
                if (isDoctor)
                  _buildDoctorHeader(primaryText, accent)
                else
                  _buildGuestHeader(primaryText, secondaryText),

                const SizedBox(height: 30),

                // --- SEARCH INPUT CARD ---
                _buildSearchCard(cardColor, accent, isDark, primaryText),

                const SizedBox(height: 30),

                // --- ANIMATED RESULT AREA ---
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 600),
                  transitionBuilder: (Widget child, Animation<double> animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.15),
                          end: Offset.zero,
                        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutQuart)),
                        child: child,
                      ),
                    );
                  },
                  // child: _result != null
                  //     ? (isDoctor
                  //     ? _buildDoctorProfessionalResult(cardColor, primaryText, accent)
                  //     : _buildGuestResultCard(cardColor, primaryText, accent))
                  //     : const SizedBox.shrink(),
                  child: _result != null
                      ? (_result!["error"] == true
                      ? _buildErrorBanner(accent)
                      : (isDoctor
                      ? _buildDoctorProfessionalResult(cardColor, primaryText, accent)
                      : _buildGuestResultCard(cardColor, primaryText, accent)))
                      : const SizedBox.shrink(),
                ),
                const SizedBox(height: 50),
              ],
            ),
          ),
        ),
      ),
    );
  }
  Widget _buildErrorBanner(Color accent) {
    return Container(
      key: const ValueKey('error_banner'),
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.red.withOpacity(.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 30),
          const SizedBox(width: 15),
          Expanded(
            child: Text(
              "No pet found with this microchip number.\nPlease enter the correct microchip ID.",
              style: const TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- DOCTOR SPECIFIC UI ----------------

  Widget _buildDoctorHeader(Color primary, Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.verified_user_rounded, color: accent, size: 28),
            const SizedBox(width: 10),
            Text(
              "MICROCHIP SEARCH",
              style: TextStyle(color: primary, fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          "UNITE PET WITH THERE OWNER",
          style: TextStyle(color: primary.withOpacity(0.6), fontSize: 13),
        ),
      ],
    );
  }

  Widget _buildDoctorProfessionalResult(Color cardColor, Color primary, Color accent) {
    return Container(
      key: const ValueKey('doctor_result'),
      width: double.infinity,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withOpacity(0.3), width: 1.5),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20)],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
            decoration: BoxDecoration(
              color: accent.withOpacity(0.1),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(" RECORD FOUND",
                    style: TextStyle(color: accent, fontWeight: FontWeight.bold, fontSize: 11)),
                const Icon(Icons.check_circle, color: Colors.green, size: 16),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                _doctorDataRow(Icons.pets, "Pet Name", _result!["PetName"].toString().toUpperCase(), primary),
                _doctorDataRow(Icons.category, "Breed/Species", "${_result!["Species"]} - ${_result!["Breed"]}", primary),
                const Divider(height: 30, thickness: 0.5),
                _doctorDataRow(Icons.person, "Owner Name", _result!["OwnerName"].toString().toUpperCase(), primary),
                _doctorDataRow(Icons.location_on, "Location", "${_result!["City"]}, ${_result!["State"]}", primary),
                _doctorDataRow(Icons.phone_android, "Contact No", _result!["MobileNo"] ?? "N/A", primary),
                const SizedBox(height: 25),
                _buildCallButton(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _doctorDataRow(IconData icon, String label, String value, Color primary) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Icon(icon, size: 20, color: primary.withOpacity(0.4)),
          const SizedBox(width: 15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: primary.withOpacity(0.5), fontSize: 11, fontWeight: FontWeight.w600)),
              Text(value, style: TextStyle(color: primary, fontSize: 15, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------- GUEST SPECIFIC UI ----------------

  Widget _buildGuestHeader(Color primary, Color secondary) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.pets, size: 40, color: Colors.black),
        const SizedBox(height: 12),
        Text("Found a Pet?", style: TextStyle(color: primary, fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 15),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: primary.withOpacity(0.05),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Column(
            children: [
              _stepRow("1️⃣", "Search collar for microchip ID.", secondary),
              _stepRow("2️⃣", "Scan at a nearby vet clinic.", secondary),
              _stepRow("3️⃣", "Enter the 10-digit ID below.", secondary),
              _stepRow("4️⃣", "Call the owner to reunite the pet.", secondary),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGuestResultCard(Color cardColor, Color primary, Color accent) {
    return Container(
      key: const ValueKey('guest_result'),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(24)),
      child: Column(
        children: [
          Text("PET FOUND", style: TextStyle(color: primary, fontWeight: FontWeight.w900, fontSize: 18)),
          const Divider(height: 30),
          _simpleRow("Pet Name: ", _result!["PetName"].toString().toUpperCase(), primary),
          _simpleRow("Breed: ", _result!["Breed"], primary),
          const Divider(height: 30),
          Text("Owner Name: ${_result!["OwnerName"]}", style: TextStyle(color: primary, fontWeight: FontWeight.bold)),
          Text("Owner Address: ${_result!["OwnerAddress"]},${_result!["City"]} , ${_result!["State"]}", style: TextStyle(color: primary, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          _buildCallButton(),
        ],
      ),
    );

  }

  // ---------------- SHARED UI HELPERS ----------------

  Widget _buildSearchCard(Color cardColor, Color accent, bool isDark, Color primary) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              controller: _chipController,
              maxLength: 10,
              keyboardType: TextInputType.text,
              style: TextStyle(color: primary, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                labelText: "Microchip Number",
                prefixIcon: Icon(Icons.search, color: accent),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
              validator: (v) => (v == null || v.length != 10) ? "Please enter 10 digits" : null,
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: _loading ? null : _searchMicrochip,
                child: _loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("SEARCH PET", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCallButton() {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: ElevatedButton.icon(
        onPressed: () => _opendialpad(context),
        icon: const Icon(Icons.phone_forwarded, color: Colors.white),
        label: const Text("CALL OWNER", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green.shade600,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
    );
  }

  Widget _stepRow(String emoji, String text, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [Text(emoji), const SizedBox(width: 10), Text(text, style: TextStyle(color: color, fontSize: 13))]),
    );
  }

  Widget _simpleRow(String label, String value, Color primary) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [Text(label), Text(value ?? "N/A", style: const TextStyle(fontWeight: FontWeight.bold))]
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(Color color) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: color, size: 20),
          onPressed: () => Navigator.pop(context)
      ),
      title: Text("Search Pet", style: TextStyle(color: color, fontWeight: FontWeight.bold)),
      centerTitle: true,
    );
  }

  void _opendialpad(BuildContext context) async {
    final phone = _result?["MobileNo"];
    if (phone == null) return;
    final Uri phoneUri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(phoneUri)) {
      await launchUrl(phoneUri);
    } else {
      Fluttertoast.showToast(msg: "Could not open dialer");
    }
  }
}