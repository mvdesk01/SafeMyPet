// import 'dart:io';
// import 'dart:typed_data';
// import 'dart:ui';
//
// import 'package:flutter/cupertino.dart';
// import 'package:flutter/material.dart';
// import 'package:fluttertoast/fluttertoast.dart';
// import 'package:image_picker/image_picker.dart';
// import 'package:provider/provider.dart';
//
// import '../api/city_service.dart';
// import '../api/owner_details_service.dart';
// import '../api/owner_registration_service.dart';
// import '../api/state_service.dart';
// import '../session_manager.dart';
// import '../theme_notifier.dart';
//
// class OwnerUpdateProfileScreen extends StatefulWidget {
//   final String email;
//
//   const OwnerUpdateProfileScreen({Key? key, required this.email})
//       : super(key: key);
//
//   @override
//   State<OwnerUpdateProfileScreen> createState() =>
//       _OwnerUpdateProfileScreenState();
// }
//
// class _OwnerUpdateProfileScreenState extends State<OwnerUpdateProfileScreen> {
//
//   final _formKey = GlobalKey<FormState>();
//
//   bool _loading = true;
//   bool _updating = false;
//   bool _isEditing = false;
//
//   final nameCtrl = TextEditingController();
//   final phoneCtrl = TextEditingController();
//   final addressCtrl = TextEditingController();
//   final zipCtrl = TextEditingController();
//
//   String _gender = "M";
//   String? _selectedState;
//   String? _selectedCity;
//
//   List<String> states = [];
//   List<String> cities = [];
//
//   File? _newImage;
//   Uint8List? _profileBytes;
//
//   final StateService _stateService = StateService();
//   final CityService _cityService = CityService();
//
//   @override
//   void initState() {
//     super.initState();
//     _loadProfile();
//     _loadStates();
//   }
//   Uint8List? hexToUint8List(String hex) {
//     try {
//       final cleaned = hex.replaceAll(RegExp(r'\s+'), '');
//       if (cleaned.length < 20) return null;
//
//       final bytes = <int>[];
//       for (int i = 0; i < cleaned.length; i += 2) {
//         bytes.add(int.parse(cleaned.substring(i, i + 2), radix: 16));
//       }
//       return Uint8List.fromList(bytes);
//     } catch (_) {
//       return null;
//     }
//   }
//   // ---------------- LOAD PROFILE ----------------
//   Future<void> _loadProfile() async {
//     try {
//       final data = await OwnerDetailsService()
//           .getOwnerDetails(email: widget.email);
//
//       nameCtrl.text = data["fullName"] ?? "";
//       phoneCtrl.text = data["mobileNo"] ?? "";
//       addressCtrl.text = data["address"] ?? "";
//       zipCtrl.text = data["zipCode"] ?? "";
//
//       _gender = (data["gender"] ?? "M") == "F" ? "F" : "M";
//
//       // 🔥 LOAD STATES FIRST
//       await _loadStates();
//
//       // 🔥 MATCH STATE
//       _selectedState = _matchState(data["state"]);
//
//       if (_selectedState != null) {
//         await _loadCities(_selectedState!);
//
//         // 🔥 MATCH CITY AFTER CITIES LOADED
//         _selectedCity = _matchCity(data["city"]);
//       }
//
//       if ((data["Photo"] ?? "").isNotEmpty) {
//         _profileBytes = hexToUint8List(data["Photo"]!);
//       }
//
//     } catch (_) {
//       Fluttertoast.showToast(msg: "Failed to load profile");
//     } finally {
//       setState(() => _loading = false);
//     }
//   }
//
//   // ---------------- LOAD STATES ----------------
//   Future<void> _loadStates() async {
//     try {
//       final rawStates = await _stateService.getStates();
//
//       // 🔥 REMOVE DUPLICATES + SORT
//       states = rawStates
//           .map((e) => e.trim())
//           .toSet()                 // removes duplicates
//           .toList()
//         ..sort();                  // sort alphabetically
//
//       setState(() {});
//     } catch (e) {
//       Fluttertoast.showToast(msg: "Failed to load states");
//     }
//   }
//   String? _matchState(String? apiState) {
//     if (apiState == null || apiState.isEmpty) return null;
//
//     try {
//       return states.firstWhere(
//             (s) => s.toLowerCase().trim() ==
//             apiState.toLowerCase().trim(),
//       );
//     } catch (_) {
//       return null;
//     }
//   }
//   String? _matchCity(String? apiCity) {
//     if (apiCity == null || apiCity.isEmpty) return null;
//
//     try {
//       return cities.firstWhere(
//             (c) => c.toLowerCase().trim() ==
//             apiCity.toLowerCase().trim(),
//       );
//     } catch (_) {
//       return null;
//     }
//   }
//
//   Future<void> _loadCities(String state) async {
//     try {
//       final rawCities =
//       await _cityService.getCities(stateName: state);
//
//       cities = rawCities
//           .map((e) => e.trim())
//           .toSet()
//           .toList()
//         ..sort();
//
//       setState(() {});
//     } catch (e) {
//       Fluttertoast.showToast(msg: "Failed to load cities");
//     }
//   }
//   // ---------------- IMAGE PICK ----------------
//   Future<void> _pickImage() async {
//     if (!_isEditing) return;
//
//     final picked = await ImagePicker().pickImage(
//       source: ImageSource.gallery,
//       imageQuality: 80,
//     );
//
//     if (picked == null) return;
//
//     setState(() {
//       _newImage = File(picked.path);
//     });
//   }
//
//   // ---------------- UPDATE ----------------
//   Future<void> _updateProfile() async {
//     if (!_formKey.currentState!.validate()) return;
//
//     if (_selectedState == null || _selectedCity == null) {
//       Fluttertoast.showToast(msg: "Select state and city");
//       return;
//     }
//     final devicetoken = SessionManager.fetchFCMToken();
//     print("device token owner update $devicetoken");
//
//     setState(() => _updating = true);
//
//     try {
//       await OwnerRegistrationService().updateOwner(
//         fullName: nameCtrl.text.trim(),
//         gender: _gender, // M or F
//         address: addressCtrl.text.trim(),
//         zipCode: zipCtrl.text.trim(),
//         mobileNo: phoneCtrl.text.trim(),
//         city: _selectedCity!,
//         state: _selectedState!,
//         email: widget.email,
//         password: "", // unchanged
//         Photo: _newImage,
//         devicetoken: devicetoken.toString()
//       );
//
//       Fluttertoast.showToast(msg: "Profile updated");
//
//       setState(() {
//         _isEditing = false; // 🔒 lock after update
//       });
//     } catch (_) {
//       Fluttertoast.showToast(msg: "Update failed");
//     } finally {
//       setState(() => _updating = false);
//     }
//   }
//
//   // ---------------- UI ----------------
//   @override
//   Widget build(BuildContext context) {
//     final isDark =
//         Provider.of<ThemeNotifier>(context).isDark;
//
//     final gradient = isDark
//         ? const LinearGradient(
//       colors: [Color(0xFF0F1724), Color(0xFF122231)],
//       begin: Alignment.topCenter,
//       end: Alignment.bottomCenter,
//     )
//         : const LinearGradient(
//       colors: [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
//       begin: Alignment.topCenter,
//       end: Alignment.bottomCenter,
//     );
//
//     final primaryText =
//     isDark ? Colors.white : Colors.blue.shade900;
//
//     final accent =
//     isDark ? const Color(0xFF60A5FA) : const Color(0xFF3AA0FF);
//
//     return Scaffold(
//       body: Container(
//         decoration: BoxDecoration(gradient: gradient),
//         child: SafeArea(
//           child: _loading
//               ? const Center(child: CircularProgressIndicator())
//               : Column(
//             children: [
//
//               // APP BAR
//               Row(
//                 children: [
//                   IconButton(
//                     icon: Icon(Icons.arrow_back,
//                         color: primaryText),
//                     onPressed: () => Navigator.pop(context),
//                   ),
//                   Expanded(
//                     child: Text(
//                       "Update Profile",
//                       textAlign: TextAlign.center,
//                       style: TextStyle(
//                         color: primaryText,
//                         fontWeight: FontWeight.w700,
//                         fontSize: 18,
//                       ),
//                     ),
//                   ),
//                   IconButton(
//                     icon: Icon(
//                       _isEditing
//                           ? Icons.lock_open
//                           : Icons.lock,
//                       color: accent,
//                     ),
//                     onPressed: () {
//                       setState(() {
//                         _isEditing = !_isEditing;
//                       });
//                     },
//                   )
//                 ],
//               ),
//
//               const SizedBox(height: 20),
//
//               // PROFILE IMAGE
//               GestureDetector(
//                 onTap: _pickImage,
//                 child: CircleAvatar(
//                   radius: 60,
//                   backgroundColor: Colors.white,
//                   backgroundImage: _newImage != null
//                       ? FileImage(_newImage!)
//                       : _profileBytes != null
//                       ? MemoryImage(_profileBytes!)
//                       : AssetImage(
//                     _gender == "M"
//                         ? "assets/male.png"
//                         : "assets/female.png",
//                   )
//                   as ImageProvider,
//                 ),
//               ),
//
//               const SizedBox(height: 20),
//
//               Expanded(
//                 child: SingleChildScrollView(
//                   padding: const EdgeInsets.all(20),
//                   child: Form(
//                     key: _formKey,
//                     child: Column(
//                       children: [
//
//                         _field("Full Name",
//                             nameCtrl, primaryText),
//
//                         _field("Mobile Number",
//                             phoneCtrl, primaryText,
//                             keyboard: TextInputType.phone),
//
//                         _genderDropdown(primaryText),
//
//                         _stateDropdown(primaryText),
//
//                         _cityDropdown(primaryText),
//
//                         _field("Address",
//                             addressCtrl, primaryText,
//                             maxLines: 2),
//
//                         _field("Zip Code",
//                             zipCtrl, primaryText,
//                             keyboard: TextInputType.number),
//
//                         const SizedBox(height: 25),
//
//                         if (_isEditing)
//                           SizedBox(
//                             width: double.infinity,
//                             height: 50,
//                             child: ElevatedButton(
//                               onPressed:
//                               _updating ? null : _updateProfile,
//                               style: ElevatedButton.styleFrom(
//                                 backgroundColor: accent,
//                                 shape:
//                                 RoundedRectangleBorder(
//                                   borderRadius:
//                                   BorderRadius.circular(14),
//                                 ),
//                               ),
//                               child: _updating
//                                   ? const CircularProgressIndicator(
//                                 color: Colors.white,
//                               )
//                                   : const Text(
//                                 "UPDATE PROFILE",
//                                 style: TextStyle(
//                                     color: Colors.white),
//                               ),
//                             ),
//                           ),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   // ---------------- FIELD ----------------
//   Widget _field(String label, TextEditingController ctrl,
//       Color textColor,
//       {TextInputType keyboard = TextInputType.text,
//         int maxLines = 1}) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 16),
//       child: TextFormField(
//         controller: ctrl,
//         readOnly: !_isEditing,
//         keyboardType: keyboard,
//         maxLines: maxLines,
//         validator: (v) =>
//         v == null || v.isEmpty ? "Required" : null,
//         style: TextStyle(color: textColor),
//         decoration: InputDecoration(
//           labelText: label,
//           filled: true,
//           fillColor: Colors.white.withOpacity(.2),
//           border: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(14),
//             borderSide: BorderSide.none,
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _genderDropdown(Color textColor) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 16),
//       child: DropdownButtonFormField<String>(
//         value: _gender,
//         onChanged: !_isEditing
//             ? null
//             : (v) => setState(() => _gender = v!),
//         items: const [
//           DropdownMenuItem(value: "M", child: Text("Male")),
//           DropdownMenuItem(value: "F", child: Text("Female")),
//         ],
//         decoration: InputDecoration(
//           labelText: "Gender",
//           filled: true,
//           fillColor: Colors.white.withOpacity(.2),
//           border: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(14),
//             borderSide: BorderSide.none,
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _stateDropdown(Color textColor) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 16),
//       child: DropdownButtonFormField<String>(
//         value: _selectedState,
//         onChanged: !_isEditing
//             ? null
//             : (v) async {
//           setState(() {
//             _selectedState = v;
//             _selectedCity = null;
//           });
//           await _loadCities(v!);
//         },
//         items: states
//             .map((s) => DropdownMenuItem(
//           value: s,
//           child: Text(s),
//         ))
//             .toList(),
//         decoration: InputDecoration(
//           labelText: "State",
//           filled: true,
//           fillColor: Colors.white.withOpacity(.2),
//           border: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(14),
//             borderSide: BorderSide.none,
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _cityDropdown(Color textColor) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 16),
//       child: DropdownButtonFormField<String>(
//         value: _selectedCity,
//         onChanged:
//         !_isEditing ? null : (v) => setState(() => _selectedCity = v),
//         items: cities
//             .map((c) => DropdownMenuItem(
//           value: c,
//           child: Text(c),
//         ))
//             .toList(),
//         decoration: InputDecoration(
//           labelText: "City",
//           filled: true,
//           fillColor: Colors.white.withOpacity(.2),
//           border: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(14),
//             borderSide: BorderSide.none,
//           ),
//         ),
//       ),
//     );
//   }
// }
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../api/city_service.dart';
import '../api/owner_details_service.dart';
import '../api/owner_registration_service.dart';
import '../api/state_service.dart';
import '../session_manager.dart';
import '../theme_notifier.dart';

class OwnerUpdateProfileScreen extends StatefulWidget {
  final String email;

  const OwnerUpdateProfileScreen({Key? key, required this.email}) : super(key: key);

  @override
  State<OwnerUpdateProfileScreen> createState() => _OwnerUpdateProfileScreenState();
}

class _OwnerUpdateProfileScreenState extends State<OwnerUpdateProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  bool _loading = true;
  bool _updating = false;
  bool _isEditing = false;

  final nameCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final addressCtrl = TextEditingController();
  final zipCtrl = TextEditingController();

  String _gender = "M";
  String? _selectedState;
  String? _selectedCity;

  List<String> states = [];
  List<String> cities = [];

  File? _newImage;
  Uint8List? _profileBytes;

  final StateService _stateService = StateService();
  final CityService _cityService = CityService();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Uint8List? hexToUint8List(String hex) {
    try {
      final cleaned = hex.replaceAll(RegExp(r'\s+'), '');
      if (cleaned.length < 20) return null;
      final bytes = <int>[];
      for (int i = 0; i < cleaned.length; i += 2) {
        bytes.add(int.parse(cleaned.substring(i, i + 2), radix: 16));
      }
      return Uint8List.fromList(bytes);
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadProfile() async {
    try {
      final data = await OwnerDetailsService().getOwnerDetails(email: widget.email);
      nameCtrl.text = data["fullName"] ?? "";
      phoneCtrl.text = data["mobileNo"] ?? "";
      addressCtrl.text = data["address"] ?? "";
      zipCtrl.text = data["zipCode"] ?? "";
      _gender = (data["gender"] ?? "M") == "F" ? "F" : "M";

      await _loadStates();
      _selectedState = _matchState(data["state"]);
      if (_selectedState != null) {
        await _loadCities(_selectedState!);
        _selectedCity = _matchCity(data["city"]);
      }

      if ((data["Photo"] ?? "").isNotEmpty) {
        _profileBytes = hexToUint8List(data["Photo"]!);
      }
    } catch (_) {
      Fluttertoast.showToast(msg: "Failed to load profile");
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _loadStates() async {
    try {
      final rawStates = await _stateService.getStates();
      states = rawStates.map((e) => e.trim()).toSet().toList()..sort();
      setState(() {});
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to load states");
    }
  }

  String? _matchState(String? apiState) {
    if (apiState == null || apiState.isEmpty) return null;
    try {
      return states.firstWhere((s) => s.toLowerCase().trim() == apiState.toLowerCase().trim());
    } catch (_) {
      return null;
    }
  }

  String? _matchCity(String? apiCity) {
    if (apiCity == null || apiCity.isEmpty) return null;
    try {
      return cities.firstWhere((c) => c.toLowerCase().trim() == apiCity.toLowerCase().trim());
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadCities(String state) async {
    try {
      final rawCities = await _cityService.getCities(stateName: state);
      cities = rawCities.map((e) => e.trim()).toSet().toList()..sort();
      setState(() {});
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to load cities");
    }
  }

  Future<void> _pickImage() async {
    if (!_isEditing) return;
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked == null) return;
    setState(() => _newImage = File(picked.path));
  }

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedState == null || _selectedCity == null) {
      Fluttertoast.showToast(msg: "Select state and city");
      return;
    }
    final devicetoken = await SessionManager.fetchFCMToken();
    print("device token $devicetoken");
    setState(() => _updating = true);
    try {
      await OwnerRegistrationService().updateOwner(
          fullName: nameCtrl.text.trim(),
          gender: _gender,
          address: addressCtrl.text.trim(),
          zipCode: zipCtrl.text.trim(),
          mobileNo: phoneCtrl.text.trim(),
          city: _selectedCity!,
          state: _selectedState!,
          email: widget.email,
          password: "",
          Photo: _newImage,
          devicetoken: devicetoken.toString()
      );
      Fluttertoast.showToast(msg: "Profile updated successfully!");
      setState(() => _isEditing = false);
    } catch (_) {
      Fluttertoast.showToast(msg: "Update failed");
    } finally {
      setState(() => _updating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeNotifier>(context).isDark;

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

    final primaryText = isDark ? Colors.white : const Color(0xFF1A237E);
    final cardColor = isDark ? Colors.white.withOpacity(0.05) : Colors.white.withOpacity(0.4);

    return Scaffold(
      // Extend body behind appBar to keep background consistent
      extendBodyBehindAppBar: true,
      body: Container(
        height: double.infinity,
        width: double.infinity,
        decoration: BoxDecoration(gradient: gradient),
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView( // Changed to SingleChildScrollView for auto-shrink
            padding: const EdgeInsets.only(bottom: 30),
            child: Column(
              children: [
                // --- Custom App Bar ---
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: Icon(Icons.arrow_back_ios_new, color: primaryText, size: 20),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Text(
                        "Owner Profile",
                        style: TextStyle(
                          color: primaryText,
                          fontWeight: FontWeight.w800,
                          fontSize: 22,
                          letterSpacing: 1.1,
                        ),
                      ),
                      IconButton(
                        icon: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: Icon(
                            _isEditing ? Icons.check_circle : Icons.edit_note,
                            key: ValueKey(_isEditing),
                            color: _isEditing ? Colors.greenAccent : primaryText,
                            size: 28,
                          ),
                        ),
                        onPressed: () => setState(() => _isEditing = !_isEditing),
                      )
                    ],
                  ),
                ),

                // --- Profile Image ---
                const SizedBox(height: 10),
                _buildProfileImage(_isEditing, _gender, primaryText),
                const SizedBox(height: 10),
                Text(
                  widget.email,
                  style: TextStyle(color: primaryText.withOpacity(0.7), fontSize: 14, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 25),

                // --- FORM WITH DYNAMIC GLASS ---
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: cardColor,
                          border: Border.all(color: Colors.white.withOpacity(0.2)),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min, // This collapses the glass
                            children: [
                              _buildField("Full Name", nameCtrl, Icons.person_outline, primaryText),
                              _buildField("Mobile Number", phoneCtrl, Icons.phone_android, primaryText, keyboard: TextInputType.phone),

                              Row(
                                children: [
                                  Expanded(child: _buildGenderDropdown(primaryText)),
                                  const SizedBox(width: 15),
                                  Expanded(child: _buildZipField(primaryText)),
                                ],
                              ),

                              _buildStateDropdown(primaryText),
                              _buildCityDropdown(primaryText),
                              _buildField("Address", addressCtrl, Icons.location_on_outlined, primaryText, maxLines: 2),

                              // SAVE BUTTON - Only takes space when visible
                              if (_isEditing) ...[
                                const SizedBox(height: 20),
                                SizedBox(
                                  width: double.infinity,
                                  height: 55,
                                  child: ElevatedButton(
                                    onPressed: _updating ? null : _updateProfile,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: isDark ? const Color(0xFF60A5FA) : const Color(0xFF1A237E),
                                      elevation: 5,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    ),
                                    child: _updating
                                        ? const CupertinoActivityIndicator(color: Colors.white)
                                        : const Text(
                                      "SAVE CHANGES",
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  // --- Styled Widgets ---

  Widget _buildField(String label, TextEditingController ctrl, IconData icon, Color textColor, {TextInputType keyboard = TextInputType.text, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextFormField(
        controller: ctrl,
        readOnly: !_isEditing,
        keyboardType: keyboard,
        maxLines: maxLines,
        style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: textColor.withOpacity(0.6), size: 20),
          labelText: label,
          labelStyle: TextStyle(color: textColor.withOpacity(0.7), fontSize: 14),
          filled: true,
          fillColor: Colors.white.withOpacity(0.1),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: textColor.withOpacity(0.1))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: textColor.withOpacity(0.3))),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
        validator: (v) => v == null || v.isEmpty ? "Required" : null,
      ),
    );
  }

  Widget _buildZipField(Color textColor) {
    return _buildField("Zip Code", zipCtrl, Icons.pin_drop_outlined, textColor, keyboard: TextInputType.number);
  }

  Widget _buildGenderDropdown(Color textColor) {
    final isDark = Provider.of<ThemeNotifier>(context).isDark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: DropdownButtonFormField<String>(
        value: _gender,
        dropdownColor: isDark ? Colors.blueGrey.shade900 : Colors.white,
        onChanged: !_isEditing ? null : (v) => setState(() => _gender = v!),
        items: const [
          DropdownMenuItem(value: "M", child: Text("Male")),
          DropdownMenuItem(value: "F", child: Text("Female")),
        ],
        style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
        decoration: _dropdownDecoration("Gender", Icons.wc, textColor),
      ),
    );
  }

  Widget _buildStateDropdown(Color textColor) {
    final isDark = Provider.of<ThemeNotifier>(context).isDark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: DropdownButtonFormField<String>(
        value: _selectedState,
        dropdownColor: isDark ? Colors.blueGrey.shade900 : Colors.white,
        onChanged: !_isEditing ? null : (v) async {
          setState(() { _selectedState = v; _selectedCity = null; });
          await _loadCities(v!);
        },
        items: states.map((s) => DropdownMenuItem(value: s, child: Text(s, overflow: TextOverflow.ellipsis))).toList(),
        style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
        decoration: _dropdownDecoration("State", Icons.map_outlined, textColor),
      ),
    );
  }

  Widget _buildCityDropdown(Color textColor) {
    final isDark = Provider.of<ThemeNotifier>(context).isDark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: DropdownButtonFormField<String>(
        value: _selectedCity,
        dropdownColor: isDark ? Colors.blueGrey.shade900 : Colors.white,
        onChanged: !_isEditing ? null : (v) => setState(() => _selectedCity = v),
        items: cities.map((c) => DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis))).toList(),
        style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
        decoration: _dropdownDecoration("City", Icons.location_city, textColor),
      ),
    );
  }

  InputDecoration _dropdownDecoration(String label, IconData icon, Color textColor) {
    return InputDecoration(
      prefixIcon: Icon(icon, color: textColor.withOpacity(0.6), size: 20),
      labelText: label,
      labelStyle: TextStyle(color: textColor.withOpacity(0.7), fontSize: 14),
      filled: true,
      fillColor: Colors.white.withOpacity(0.1),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: textColor.withOpacity(0.1))),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    );
  }
  Widget _buildProfileImage(bool editing, String gender, Color primaryText) {
    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 4),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, spreadRadius: 5)
            ],
          ),
          child: CircleAvatar(
            radius: 65,
            backgroundColor: Colors.grey.shade200,
            backgroundImage: _newImage != null
                ? FileImage(_newImage!)
                : _profileBytes != null
                ? MemoryImage(_profileBytes!)
                : AssetImage(gender == "M" ? "assets/img.png" : "assets/img.png") as ImageProvider,
          ),
        ),
        if (editing)
          GestureDetector(
            onTap: _pickImage,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(color: Colors.blueAccent, shape: BoxShape.circle),
              child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
            ),
          ),
      ],
    );
  }
}