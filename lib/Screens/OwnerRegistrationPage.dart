// OwnerRegistrationPage.dart//
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pet_alert/Screens/owner_login_page.dart';
import 'package:pet_alert/firebase_analytics_service.dart';
import 'package:pet_alert/session_manager.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../theme_notifier.dart';
import '../api/city_service.dart';
import '../api/doctor_registration_service.dart';
import '../api/owner_registration_service.dart';
import '../api/state_service.dart';
import '../meta_event_service.dart';
import '../service/locationpickerscreen_service.dart';
import '../service/log_file_manager.dart';
//again
class OwnerRegistrationPage extends StatefulWidget {
  const OwnerRegistrationPage({super.key});

  @override
  _OwnerRegistrationPageState createState() => _OwnerRegistrationPageState();
}

///new
class _OwnerRegistrationPageState extends State<OwnerRegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  String _selectedRole = "OWNER";
  final _prefixController = TextEditingController();
  final _clinicAddressController = TextEditingController();
  final _experienceController = TextEditingController();
  String _selectedGender = "Male";
  Set<String> workingDays = {};
  TimeOfDay? startTime;
  TimeOfDay? endTime;
  TimeOfDay? lunchStart;
  TimeOfDay? lunchEnd;
  int slotDuration = 30;
  Timer? _pinDebounce;

  File? _licenceImage;
  String _registrationNo = "";


  // OWNER / DOCTOR

  // Form controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  final TextEditingController _mobileController = TextEditingController();

  final TextEditingController _registrationNoController =
  TextEditingController();



  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  // Selected items

  final String _selectedCountry = "India";
  String? _selectedState;
  String? _selectedCity;

// Loaded lists (API based)
  List<String> states = [];
  List<String> cities = [];

  bool loadingStates = false;
  bool loadingCities = false;

  final StateService _stateService = StateService();
  final CityService _cityService = CityService();

  File? _profileImage;
  Uint8List? _profileImageBytes;


  double? _clinicLat;
  double? _clinicLng;
  bool _locationConfirmed = false;
  String? _clinicSelectedAddress;
  bool _mapExpanded = false;
  GoogleMapController? _mapController;
  final TextEditingController _mapSearchController = TextEditingController();

  bool _isSearchingPlace = false;

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadStates();

    _pinController.addListener(_onPinChanged);
  }


  Future<void> _loadStates() async {
    try {
      setState(() => loadingStates = true);
      states = await _stateService.getStates();
      states.sort();
    } catch (e) {
      _showToast("Failed to load states");
      LogFileManager.writeLog('Loading state error $e');

    } finally {
      setState(() => loadingStates = false);
    }
  }

  Future<void> _loadCities() async {
    if (_selectedState == null || _selectedState!.isEmpty) {
      _showToast("Select state first");
      return;
    }

    try {
      setState(() => loadingCities = true);

      final result = await _cityService.getCities(
        stateName: _selectedState!, // ✅ PASS SELECTED STATE
      );

      setState(() {
        cities = result;
      });
    } catch (e) {
      LogFileManager.writeLog('Loading city error $e');
      _showToast("Failed to load cities");
    } finally {
      setState(() => loadingCities = false);
    }
  }

  void _clearFormFieldsForRole() {
    _nameController.clear();
    _addressController.clear();
    _clinicAddressController.clear();
    _pinController.clear();
    _phoneController.clear();
    _emailController.clear();
    _passwordController.clear();
    _confirmPasswordController.clear();
    _experienceController.clear();
    _mobileController.clear();

    _selectedState = null;
    _selectedCity = null;
    _selectedGender = "Male";

    // Doctor-only
    _clinicLat = null;
    _clinicLng = null;
    _locationConfirmed = false;
  }


  Future<void> _pickProfileImage() async {
    showModalBottomSheet(
      context: context,
      builder: (_) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [

              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text("Take Photo"),
                onTap: () {
                  Navigator.pop(context);
                  _getImage(ImageSource.camera);
                },
              ),

              ListTile(
                leading: const Icon(Icons.photo),
                title: const Text("Choose from Gallery"),
                onTap: () {
                  Navigator.pop(context);
                  _getImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _getImage(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      imageQuality: 100, // 🔥 take full quality first
    );

    if (picked == null) return;

    File file = File(picked.path);
    int size = await file.length();

    print("Original size: ${(size / 1024 / 1024).toStringAsFixed(2)} MB");

    /// 🔥 IF > 3MB → COMPRESS
    if (size > 3 * 1024 * 1024) {
      final dir = await getTemporaryDirectory();
      final targetPath =
          "${dir.path}/${DateTime.now().millisecondsSinceEpoch}.jpg";

      final compressedFile = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        targetPath,
        quality: 60, // 🔥 stronger compression
      );

      if (compressedFile == null) {
        _showToast("Image compression failed");
        return;
      }

      file = File(compressedFile.path);
      size = await file.length();

      print("Compressed size: ${(size / 1024 / 1024).toStringAsFixed(2)} MB");
    }

    /// ❌ STILL > 3MB → REJECT
    if (size > 3 * 1024 * 1024) {
      _showToast("Image too large even after compression");
      return;
    }

    /// ✅ SAVE IMAGE
    setState(() {
      _profileImage = file;
    });
  }

  String? _validatePhoneOptional(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // ✅ Not required
    }

    if (!RegExp(r'^[0-9]{10}$').hasMatch(value.trim())) {
      return "Enter a valid 10-digit phone number";
    }

    return null;
  }

  ///-------adress to geocoding-----
  Widget _roleSelector(bool isDark) {
    final selectedColor = const Color(0xFF3AA0FF);
    final unselectedColor = isDark ? Colors.grey : Colors.black;

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.grey.shade800.withOpacity(.6)
            : Colors.white.withOpacity(.85),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _roleItem(
            "Pet Owner",
            "OWNER",
            Icons.pets,
            selectedColor,
            unselectedColor,
          ),
          _roleItem(
            "Doctor",
            "DOCTOR",
            Icons.medical_services,
            selectedColor,
            unselectedColor,
          ),
        ],
      ),
    );
  }

  Widget _roleItem(
    String label,
    String value,
    IconData icon,
    Color selectedColor,
    Color unselectedColor,
  ) {
    final bool selected = _selectedRole == value;

    return Expanded(
      child: GestureDetector(
        // onTap: () => setState(() => _selectedRole = value),
        onTap: () {
          if (_selectedRole != value) {
            _clearFormFieldsForRole();
          }
          setState(() => _selectedRole = value);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? selectedColor : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? Colors.white : unselectedColor,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : unselectedColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // -----------------------------------------
  // SEARCHABLE MODAL
  // -----------------------------------------
  Future<T?> _showSearchableModal<T>(
    List<T> items,
    String title,
    String Function(T) label,
  ) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final TextEditingController searchCtl = TextEditingController();
        final ValueNotifier<List<T>> filtered = ValueNotifier<List<T>>(
          List.from(items),
        );

        searchCtl.addListener(() {
          final q = searchCtl.text.trim().toLowerCase();
          filtered.value = q.isEmpty
              ? List.from(items)
              : items.where((e) => label(e).toLowerCase().contains(q)).toList();
        });

        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.7,
            child: Column(
              children: [
                // HEADER
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),

                // SEARCH BOX
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: TextField(
                    controller: searchCtl,
                    decoration: const InputDecoration(
                      hintText: 'Search...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const Divider(height: 1),

                // LIST
                Expanded(
                  child: ValueListenableBuilder<List<T>>(
                    valueListenable: filtered,
                    builder: (context, list, _) {
                      if (list.isEmpty) {
                        return const Center(child: Text('No results'));
                      }
                      return ListView.separated(
                        itemCount: list.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1, thickness: .3),
                        itemBuilder: (context, i) {
                          final item = list[i];
                          return ListTile(
                            title: Text(label(item)),
                            onTap: () => Navigator.pop(context, item),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // -----------------------------------------
  // PICK COUNTRY
  // -----------------------------------------


  Future<void> pickState() async {
    final chosen = await _showSearchableModal<String>(
      states,
      "Select State",
          (s) => s,
    );

    if (chosen != null) {
      setState(() {
        _selectedState = chosen;
        _selectedCity = null; // reset city
      });

      await _loadCities(); // ✅ now sends selected state
    }
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Email is required";
    }

    final email = value.trim().toLowerCase();

    // More accurate email regex
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );

    if (!emailRegex.hasMatch(email)) {
      return "Enter a valid email address";
    }

    // Additional validation for domain part
    final parts = email.split('@');
    if (parts.length != 2) return "Enter a valid email address";

    final domain = parts[1];
    final domainParts = domain.split('.');

    // Check if domain has at least one dot
    if (domainParts.length < 2) {
      return "Enter a valid email address";
    }

    // Get TLD (last part after last dot)
    final tld = domainParts.last;

    // Validate TLD length (2-14 characters for most real TLDs)
    if (tld.length < 2 || tld.length > 14) {
      return "Enter a valid email address";
    }

    //Optional: Check against common TLDs if you want strict validation
    final validTlds = {'com', 'org', 'net', 'edu', 'gov', 'io', 'co', 'uk', 'de', 'fr', 'au'};
    if (!validTlds.contains(tld)) {
      return "Enter a valid email address";
    }

    return null;
  }

  String? _validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Phone number is required";
    }

    if (!RegExp(r'^[0-9]{10}$').hasMatch(value.trim())) {
      return "Enter a valid 10-digit phone number";
    }

    return null;
  }

  Future<void> _onPinChanged() async {
    final pin = _pinController.text.trim();

    // Only trigger when full 6-digit PIN entered
    if (pin.length != 6) return;

    _pinDebounce?.cancel();

    _pinDebounce = Timer(const Duration(milliseconds: 500), () async {
      final pin = _pinController.text.trim();
      if (pin.length != 6) return;

      try {
        final response =
        await Dio().get("https://api.postalpincode.in/pincode/$pin");

        if (response.data != null &&
            response.data is List &&
            response.data[0]['Status'] == "Success") {
          final postOffice = response.data[0]['PostOffice'][0];

          final apiState =
          postOffice['State']?.toString().trim();
          final apiDistrict =
          postOffice['District']?.toString().trim();

          if (apiState == null || apiDistrict == null) return;

          // 🔥 Match state from your existing states list
          final matchedState = states.firstWhere(
                (s) => s.toLowerCase() == apiState.toLowerCase(),
            orElse: () => "",
          );

          if (matchedState.isEmpty) return;

          setState(() {
            _selectedState = matchedState;
            _selectedCity = null;
          });

          // 🔥 Load cities using your existing API
          await _loadCities();

          // 🔥 Smart city matching (handles slight naming differences)
          final matchedCity = cities.firstWhere(
                (c) =>
            apiDistrict.toLowerCase().contains(c.toLowerCase()) ||
                c.toLowerCase().contains(apiDistrict.toLowerCase()),
            orElse: () => "",
          );

          if (matchedCity.isNotEmpty) {
            setState(() {
              _selectedCity = matchedCity;
            });
Fluttertoast.showToast(msg: 'State & City auto-detected from PIN');
            // _showToast(
            //   "State & City auto-detected from PIN",
            //   isError: false,
            // );
          }
        }
      } catch (e) {
      LogFileManager.writeLog("PIN lookup failed: $e");
    }
    });
  }

  String? _validatePin(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Pin code is required";
    }

    if (!RegExp(r'^[0-9]{6}$').hasMatch(value.trim())) {
      return "Enter a valid 6-digit pin code";
    }

    return null;
  }

  String? _validateAddress(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Address is required";
    }

    if (value.length > 150) {
      return "Address cannot exceed 150 characters";
    }

    return null;
  }

  String extractOutputMessage(dynamic response) {
    if (response == null) return "Unknown response";

    // ✅ List response
    if (response is List && response.isNotEmpty) {
      final item = response[0];
      return item['OutPutResult']?.toString() ??
          item['OutputResult']?.toString() ??
          "Unknown response";
    }

    // ✅ Map response
    if (response is Map) {
      return response['OutPutResult']?.toString() ??
          response['OutputResult']?.toString() ??
          "Unknown response";
    }

    return response.toString();
  }
  Future<String> _imageToHex(File image) async {
    try {
      final dir = await getTemporaryDirectory();

      final targetPath =
          "${dir.path}/hex_${DateTime.now().millisecondsSinceEpoch}.jpg";

      /// 🔥 AGGRESSIVE COMPRESS
      final compressedFile =
      await FlutterImageCompress.compressAndGetFile(
        image.absolute.path,
        targetPath,

        format: CompressFormat.jpeg,

        quality: 25,

        /// 🔥 resize
        minWidth: 720,
        minHeight: 720,
      );

      final finalFile = compressedFile != null
          ? File(compressedFile.path)
          : image;

      final size = await finalFile.length();

      print(
        "HEX image compressed size: ${(size / 1024).toStringAsFixed(0)} KB",
      );

      final bytes = await finalFile.readAsBytes();

      /// 🔥 FAST HEX CONVERSION
      final StringBuffer buffer = StringBuffer();

      for (final b in bytes) {
        buffer.write(
          b.toRadixString(16).padLeft(2, '0'),
        );
      }

      return buffer.toString();

    } catch (e) {
      print("HEX conversion error: $e");
      rethrow;
    }//
  }

  bool _validateBeforeSubmit() {
    // ---------- COMMON ----------
    if (_nameController.text.trim().isEmpty) {
      _showToast("Please enter full name");
      return false;
    }

    if (_selectedGender == null || _selectedGender!.isEmpty) {
      _showToast("Please select gender");
      return false;
    }

    if (_selectedRole == "DOCTOR") {
      if (_mobileController.text.trim().length != 10) {
        _showToast("Please enter valid 10-digit mobile number");
        return false;
      }
    }


    if (_emailController.text.trim().isEmpty ||
        !_emailController.text.contains("@")) {
      _showToast("Please enter valid email");
      return false;
    }

    if (_passwordController.text.length < 6) {
      _showToast("Password must be at least 6 characters");
      return false;
    }

    if (_pinController.text.trim().length < 4) {
      _showToast("Please enter valid PIN code");
      return false;
    }

    // ---------- OWNER ----------
    if (_selectedRole == "OWNER") {
      if (_addressController.text.trim().isEmpty) {
        _showToast("Please enter address");
        return false;
      }
    }

    // ---------- DOCTOR ----------
    if (_selectedRole == "DOCTOR") {
      // if (_profileImage == null) {
      //   _showToast("Please upload profile photo");
      //   return false;
      // }

      if (_experienceController.text.trim().isEmpty) {
        _showToast("Please enter experience");
        return false;
      }

      if (!_locationConfirmed || _clinicLat == null || _clinicLng == null) {
        _showToast("Please select clinic location on map");
        return false;
      }

      // if (_clinicSelectedAddress == null ||
      //     _clinicSelectedAddress!.isEmpty) {
      //   _showToast("Clinic address not available");
      //   return false;
      // }
      if (_clinicAddressController.text.trim().isEmpty) {
        _showToast("Please enter clinic address");
        return false;
      }
    }

    return true;
  }



  void _submit() async {

    if (_isSubmitting) return;

    if (!(_formKey.currentState?.validate() ?? false)) return;

    /// 🔥 HARD VALIDATION
    if (!_validateBeforeSubmit()) return;

    setState(() => _isSubmitting = true);

    String photoHex = "";

    final city = _selectedCity ?? '';
    final state = _selectedState ?? '';
    final country = _selectedCountry;

    final devicetoken =
    await FirebaseMessaging.instance.getToken();

    print("device token $devicetoken");

    try {

      /// =========================================================
      /// ================= OWNER REGISTRATION ====================
      /// =========================================================
      if (_selectedRole == "OWNER") {

        /// 🔥 CONVERT IMAGE TO HEX
        if (_profileImage != null) {
          photoHex =
          await _imageToHex(_profileImage!);
        }

        final result =
        await OwnerRegistrationService()
            .registerOwner(
          fullName:
          _nameController.text.trim(),

          gender:
          _selectedGender == "Male"
              ? "M"
              : _selectedGender == "Female"
              ? "F"
              : "O",

          address:
          _addressController.text.trim(),

          zipCode:
          _pinController.text.trim(),

          mobileNo:
          _phoneController.text.trim(),

          city: city.isNotEmpty
              ? city
              : _addressController.text.trim(),

          state: state.isNotEmpty
              ? state
              : country,

          email:
          _emailController.text.trim(),

          password:
          _passwordController.text,

          Photo: photoHex, // ✅ CORRECTED

          devicetoken: devicetoken.toString(),
        );

        final out =
        extractOutputMessage(result);

        if (out
            .toLowerCase()
            .contains('success')) {

          try {

            print("ownerMETA EVENT");

            await MetaEventService
                .trackOwnerRegistration();

            await AnalyticsService
                .logSignup(
              method: "Owner Registered",
            );

          } catch (e) {

            print(
                "ownerMETA EVENT ERROR: $e");
          }

          _showSuccessDialog();

        } else {

          _showToast(out);
        }
      }

      /// =========================================================
      /// ================= DOCTOR REGISTRATION ===================
      /// =========================================================
      else {

        if (!_locationConfirmed ||
            _clinicLat == null ||
            _clinicLng == null) {

          _showToast(
              "Please select clinic location on map");

          setState(
                  () => _isSubmitting = false);

          return;
        }

        if (_clinicSelectedAddress == null ||
            _clinicSelectedAddress!
                .isEmpty) {

          _showToast(
              "Clinic address not available");

          setState(
                  () => _isSubmitting = false);

          return;
        }

        // if (_profileImage == null) {
        //
        //   _showToast(
        //       "Please upload profile photo");
        //
        //   setState(
        //           () => _isSubmitting = false);
        //
        //   return;
        // }

        /// 🔥 PROFILE IMAGE HEX
        // photoHex =
        // await _imageToHex(_profileImage!);
        String photoHex = "";

        if (_profileImage != null) {
          photoHex = await _imageToHex(_profileImage!) ?? "";
        }
        final mobile =
        _mobileController.text.trim();

        final phone =
        _phoneController.text.trim();

        /// 🔥 LICENCE IMAGE HEX
        String licenceHex = "";

        if (_licenceImage != null) {

          licenceHex =
          await _imageToHex(_licenceImage!) ?? "";
        }

        final result =
        await DoctorRegistrationService()
            .registerDoctor(

          doctorName:
          _nameController.text.trim(),

          mobileNo: mobile,

          phoneNo: phone,

          email:
          _emailController.text.trim(),

          gender:
          _selectedGender == "Male"
              ? "M"
              : _selectedGender == "Female"
              ? "F"
              : "O",

          clinicAddress:
          _clinicAddressController.text
              .trim(),

          zipCode:
          _pinController.text.trim(),

          city: city,

          state: state,

          /// 🔥 PROFILE PHOTO HEX
          photo: photoHex,

          experience:
          _experienceController.text
              .trim(),

          password:
          _passwordController.text,

          latitude:
          _clinicLat.toString(),

          longitude:
          _clinicLng.toString(),

          devicetoken: devicetoken.toString(),

          /// 🔥 NEW
          registrationNo:
          _registrationNoController.text
              .trim(),

          /// 🔥 LICENCE HEX
          licence: licenceHex,

          flag: "I",
        );

        final out =
        extractOutputMessage(result);

        if (out
            .toLowerCase()
            .contains('success')) {

          try {

            await MetaEventService
                .trackDoctorRegistration();

            print(
                "doctorMETA EVENT SUCCESS");

            await AnalyticsService
                .logSignup(
              method: "Doctor Registered",
            );

          } catch (e) {

            print("META EVENT ERROR: $e");
          }

          LogFileManager.writeLog(
              'registration successful');

          _showSuccessDialog();

        } else if (out
            .toLowerCase()
            .contains('exist')) {

          LogFileManager.writeLog(
              'registration exist');

          _showToast(
            out,
            isError: false,
          );

        } else {

          _showToast(out);
        }
      }

    } on TimeoutException {

      _showToast(
          "Registration timed out. Please try again");

      LogFileManager.writeLog(
          'Registration timed out. Please try again');

    } on DioException catch (e) {

      final msg =
          e.response?.data?.toString() ??
              e.message ??
              "Network error";

      print(
          "REGISTRATION ERROR RESPONSE: ${e.response?.data}");

      print(
          "REGISTRATION ERROR STATUS: ${e.response?.statusCode}");

      _showToast(
          "Registration failed: $msg");

      LogFileManager.writeLog(
          'Registration failed dio exception: $e');

    } catch (e) {

      _showToast(
          "Something went wrong. Please try again");

      LogFileManager.writeLog(
          'Registration failed: $e');

    } finally {

      if (mounted) {
        setState(
                () => _isSubmitting = false);
      }
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 70),
              const SizedBox(height: 15),
              const Text(
                "Registration Successful",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 25),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    // Close the dialog
                    Navigator.of(context, rootNavigator: true).pop();

                    // Navigate to login & clear stack
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => OwnerLoginPage()),
                          (route) => false,
                    );
                  },

                  child: const Text(
                    "Continue to Login",
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showToast(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : Colors.green,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Widget _pickerDisabled(
    String title,
    String value,
    Color fillColor,
    Color iconColor,
    Color hintColor,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        enabled: false,
        decoration: _decoration(
          title,
          Icons.public,
          fillColor,
          iconColor,
          hintColor,
        ).copyWith(hintText: value),
        // don't require selection for disabled field
        validator: (_) => null,
        style: TextStyle(
          color: fillColor.computeLuminance() > 0.5
              ? Colors.black
              : Colors.white,
        ),
      ),
    );
  }


  Future<void> _autoFillStateCity(double lat, double lng) async {
    try {
      List<Placemark> placemarks =
      await placemarkFromCoordinates(lat, lng);

      if (placemarks.isEmpty) return;

      final place = placemarks.first;

      final detectedState = place.administrativeArea?.trim();
      final detectedCity = place.locality?.trim() ??
          place.subAdministrativeArea?.trim() ??
          place.subLocality?.trim();

      final detectedPin = place.postalCode?.trim();

      print("Google State: $detectedState");
      print("Google City: $detectedCity");
      print("Google PIN: $detectedPin");

      if (detectedState == null) return;

      // ---------- MATCH STATE ----------
      final matchedState = states.firstWhere(
            (s) =>
        s.toLowerCase().trim() ==
            detectedState.toLowerCase().trim(),
        orElse: () => "",
      );

      if (matchedState.isEmpty) return;

      setState(() {
        _selectedState = matchedState;
        _selectedCity = null;
      });

      await _loadCities();

      // ---------- MATCH CITY ----------
      if (detectedCity != null && cities.isNotEmpty) {
        final matchedCity = cities.firstWhere(
              (c) =>
          c.toLowerCase().contains(detectedCity.toLowerCase()) ||
              detectedCity.toLowerCase().contains(c.toLowerCase()),
          orElse: () => "",
        );

        if (matchedCity.isNotEmpty) {
          setState(() {
            _selectedCity = matchedCity;
          });
        }
      }

      // ---------- AUTO FILL PIN ----------
      if (detectedPin != null && detectedPin.isNotEmpty) {
        setState(() {
          _pinController.text = detectedPin;
        });
      }

    } catch (e) {
      LogFileManager.writeLog("Auto state/city/pin detect error: $e");
    }
  }   // -----------------------------------------
  // UI
  // -----------------------------------------
  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);
    final isDark = themeNotifier.isDark;

    // theme-driven colors
    final backgroundGradient = isDark
        ? const LinearGradient(
            colors: [Color(0xFF071028), Color(0xFF0F1724)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
        : const LinearGradient(
      colors: [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          );

    final cardColor = isDark
        ? Colors.grey.shade900.withOpacity(.6)
        : Colors.white.withOpacity(.1);
    final inputFill = isDark
        ? Colors.grey.shade800.withOpacity(.6)
        : Colors.white.withOpacity(.9);
    final primaryText = isDark ? Colors.white : Colors.white;
    final secondaryText = isDark ? Colors.grey.shade300 : Colors.white70;
    final hintColor = isDark ? Colors.grey.shade400 : Colors.grey.shade700;
    final iconColor = isDark ? Colors.white70 : Colors.black87;
    final buttonColor = isDark
        ? const Color(0xFF3AA0FF)
        : const Color(0xFF3AA0FF);
    final buttonTextColor = Colors.white;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: backgroundGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Card(
              elevation: 12,
              color: cardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      // Text("Owner Registration",
                      //     style: TextStyle(
                      //         color: primaryText,
                      //         fontSize: 26,
                      //         fontWeight: FontWeight.w700)),
                      const SizedBox(height: 18),
                      Text(
                        _selectedRole == "OWNER"
                            ? "Owner Registration"
                            : "Doctor Registration",
                        style: TextStyle(
                          color: primaryText,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 14),

                      _roleSelector(isDark),

                      const SizedBox(height: 20),

                      if (_selectedRole == "OWNER") ...[
                        _buildOwnerForm(inputFill, iconColor, hintColor),
                      ] else ...[
                        _buildDoctorForm(inputFill, iconColor, hintColor),
                      ],
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _isSubmitting ? null : _submit,
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                elevation: 8,
                                backgroundColor: buttonColor,
                              ),
                              child: _isSubmitting
                                  ? SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation(
                                          buttonTextColor,
                                        ),
                                      ),
                                    )
                                  : Text(
                                      'Create Account',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: buttonTextColor,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      // TextButton(
                      //   onPressed: () => Navigator.push(
                      //     context,
                      //     MaterialPageRoute(builder: (_) => OwnerLoginPage()),
                      //   ),
                      //   child: Text(
                      //     "Already have an account? Sign in",
                      //     style: TextStyle(color: secondaryText),
                      //   ),
                      // ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Already have an account? ',
                            style: TextStyle(color: secondaryText),
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) =>
                                        OwnerLoginPage()),
                              );
                            },
                            child: Text(
                              'Sign in',
                              style: TextStyle(
                                color: buttonTextColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
  String? _validateExperience(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Experience is required";
    }

    // ✅ allows 1–99 or 1 decimal (e.g. 1.5)
    final regex = RegExp(r'^\d{1,2}(\.\d{1})?$');

    if (!regex.hasMatch(value.trim())) {
      return "Enter valid experience (e.g. 1, 5, 10, 1.5)";
    }

    return null;
  }
  final experienceFormatter = [
    FilteringTextInputFormatter.allow(
      RegExp(r'^\d{0,2}(\.\d{0,1})?$'),
    ),
  ];


  Widget _buildOwnerForm(Color inputFill, Color iconC, Color hintC) {
    return Column(
      children: [

        Center(
          child: GestureDetector(
            onTap: _pickProfileImage,
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                CircleAvatar(
                  radius: 55,
                  backgroundColor: Colors.white24,
                  backgroundImage:
                  _profileImage != null ? FileImage(_profileImage!) : null,
                  child: _profileImage == null
                      ? const Icon(Icons.person, size: 40, color: Colors.white70)
                      : null,
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3AA0FF),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(
                    Icons.camera_alt,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        _input(
          "Full Name",
          Icons.person,
          _nameController,
          fill: inputFill,
          iconC: iconC,
          hintC: hintC,
        ),

        _genderSelector(),

        _multilineInput(
          "Address",
          Icons.home,
          _addressController,
          inputFill,
          iconC,
          hintC,
        ),
        _input(
          "Pin Code",
          Icons.confirmation_num,
          _pinController,
          keyboard: TextInputType.number,
          validator: _validatePin,
          fill: inputFill,
          iconC: iconC,
          hintC: hintC,
        ),
        _picker(
          "City",
          _selectedCity,
          pickCity,
          inputFill,
          iconC,
          hintC,
        ),
        _picker(
          "State",
          _selectedState,
          pickState,
          inputFill,
          iconC,
          hintC,
        ),

        // ✅ FIXED: Country is String
        _pickerDisabled(
          "Country",
          _selectedCountry,   // String
          inputFill,
          iconC,
          hintC,
        ),



        _input(
          "Phone Number",
          Icons.phone,
          _phoneController,
          keyboard: TextInputType.phone,
          validator: _validatePhone,
          fill: inputFill,
          iconC: iconC,
          hintC: hintC,
        ),

        _input(
          "Email",
          Icons.email,
          _emailController,
          keyboard: TextInputType.emailAddress,
          validator: _validateEmail,
          fill: inputFill,
          iconC: iconC,
          hintC: hintC,
        ),

        _passwordField(
          "Password",
          _passwordController,
          true,
          inputFill,
          iconC,
          hintC,
        ),

        _passwordField(
          "Confirm Password",
          _confirmPasswordController,
          false,
          inputFill,
          iconC,
          hintC,
        ),
      ],
    );
  }

  Future<void> _pickLicenceImage() async {
    showModalBottomSheet(
      context: context,
      builder: (_) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [

              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text("Take Photo"),
                onTap: () {
                  Navigator.pop(context);
                  _getLicenceImage(ImageSource.camera);
                },
              ),

              ListTile(
                leading: const Icon(Icons.photo),
                title: const Text("Choose from Gallery"),
                onTap: () {
                  Navigator.pop(context);
                  _getLicenceImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }



  Future<void> _getLicenceImage(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      imageQuality: 100,
    );

    if (picked == null) return;

    File originalFile = File(picked.path);

    try {
      final dir = await getTemporaryDirectory();

      final targetPath =
          "${dir.path}/licence_${DateTime.now().millisecondsSinceEpoch}.jpg";

      /// 🔥 ALWAYS RE-ENCODE IMAGE
      final compressedFile =
      await FlutterImageCompress.compressAndGetFile(
        originalFile.absolute.path,
        targetPath,

        format: CompressFormat.jpeg,

        quality: 80,
        minWidth: 1280,
        minHeight: 1280,
      );

      if (compressedFile == null) {
        Fluttertoast.showToast(
          msg: "Failed to process image",
        );
        return;
      }

      File finalFile = File(compressedFile.path);

      int size = await finalFile.length();

      print(
        "Final licence size: ${(size / 1024 / 1024).toStringAsFixed(2)} MB",
      );

      /// ❌ TOO LARGE
      if (size > 1024 * 1024) {
        Fluttertoast.showToast(
          msg: "Licence image must be under 1 MB",
        );
        return;
      }

      /// ✅ SAVE
      setState(() {
        _licenceImage = finalFile;
      });

    } catch (e) {
      print("Licence image error: $e");

      Fluttertoast.showToast(
        msg: "Invalid image format",
      );
    }
  }

  Widget _buildDoctorForm(Color inputFill, Color iconC, Color hintC) {
    return Column(
      children: [

        Center(
          child: GestureDetector(
            onTap: _pickProfileImage,
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                CircleAvatar(
                  radius: 55,
                  backgroundColor: Colors.white24,
                  backgroundImage: _profileImage != null
                      ? FileImage(_profileImage!)
                      : null,
                  child: _profileImage == null
                      ? const Icon(Icons.local_hospital,
                      size: 40, color: Colors.white70)
                      : null,
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3AA0FF),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(
                    Icons.camera_alt,
                    size: 16,
                    color: Colors.white,
                  ),
                )
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // _input("Prefix (Dr.)", Icons.badge, _prefixController, fill: inputFill, iconC: iconC, hintC: hintC),
        _input(
          "Doctor Name",
          Icons.person,
          _nameController,
          fill: inputFill,
          iconC: iconC,
          hintC: hintC,
        ),
        _genderSelector(),
        _input(
          "Clinic Number",
          Icons.phone_android,
          _mobileController,
          keyboard: TextInputType.phone,
          validator: _validatePhone,
          fill: inputFill,
          iconC: iconC,
          hintC: hintC,
        ),

        _input(
          "Phone Number",
          Icons.phone,
          _phoneController,
          keyboard: TextInputType.phone,
          validator: _validatePhoneOptional, // optional
          fill: inputFill,
          iconC: iconC,
          hintC: hintC,
        ),

        _input(
          "Email",
          Icons.email,
          _emailController,
          keyboard: TextInputType.emailAddress,
          validator: _validateEmail,
          fill: inputFill,
          iconC: iconC,
          hintC: hintC,
        ),

        _input(
          "Experience (Years)",
          Icons.timeline,
          _experienceController,
          keyboard: const TextInputType.numberWithOptions(
              decimal: true),
          validator: _validateExperience,
          fill: inputFill,
          iconC: iconC,
          hintC: hintC,
        ),

        const SizedBox(height: 16),

        /// REGISTRATION NUMBER
        _input(
          "Registration Number",
          Icons.badge,
          _registrationNoController,
          fill: inputFill,
          iconC: iconC,
          hintC: hintC,
        ),

        const SizedBox(height: 16),

        /// LICENCE IMAGE
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            "Doctor Licence",
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
        ),

        const SizedBox(height: 10),

        GestureDetector(
          onTap: _pickLicenceImage,
          child: Container(
            width: double.infinity,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white24,
              ),
            ),
            child: _licenceImage != null
                ? Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [

                  /// SMALL PREVIEW
                  FutureBuilder<Uint8List>(
                    future: _licenceImage!.readAsBytes(),
                    builder: (context, snapshot) {

                      if (!snapshot.hasData) {
                        return const SizedBox(
                          width: 55,
                          height: 55,
                          child: Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          ),
                        );
                      }

                      return /// SMALL PREVIEW
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.file(
                            _licenceImage!,
                            width: 55,
                            height: 55,
                            fit: BoxFit.cover,

                            errorBuilder: (_, __, ___) {
                              return Container(
                                width: 55,
                                height: 55,
                                decoration: BoxDecoration(
                                  color: Colors.white10,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.image_not_supported,
                                  color: Colors.white70,
                                ),
                              );
                            },
                          ),
                        );
                    },
                  ),

                  const SizedBox(width: 8),

                  /// TEXT
                  const Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        Text(
                          "Licence Uploaded",
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        SizedBox(height: 4),

                        Text(
                          "Tap to change image",
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),

                  /// SUCCESS ICON
                  Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Icon(
                      Icons.check_circle,
                      color: Colors.green,
                      size: 20,
                    ),
                  ),
                ],//
              ),
            )
                : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(
                  Icons.upload_file,
                  size: 20,
                  color: Colors.white70,
                ),
                SizedBox(height: 10),
                Text(
                  "Upload Licence",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  "Camera or Gallery",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 10),

        // _multilineInput(
        //   "Clinic Address",
        //   Icons.local_hospital,
        //   _clinicAddressController,
        //   inputFill,
        //   iconC,
        //   hintC,
        // ),

        // ElevatedButton.icon(
        //   icon: const Icon(Icons.search),
        //   label: const Text("Search Clinic Location"),
        //   onPressed: () async {
        //     final result = await Navigator.push(
        //       context,
        //       MaterialPageRoute(
        //         builder: (_) => LocationPickerScreen(),
        //       ),
        //     );
        //
        //     if (result != null) {
        //       setState(() {
        //         _clinicLat = result['pickedLocation'].latitude;
        //         _clinicLng = result['pickedLocation'].longitude;
        //         _clinicSelectedAddress = result['pickedAddress'];
        //
        //         _clinicAddressController.text = _clinicSelectedAddress!;
        //         _locationConfirmed = true;
        //       });
        //
        //       _showToast("Clinic location selected", isError: false);
        //
        //       LogFileManager.writeLog(
        //         "Clinic selected: $_clinicSelectedAddress "
        //             "($_clinicLat, $_clinicLng)",
        //       );
        //     }
        //   },
        // ),
        ElevatedButton.icon(
          icon: const Icon(Icons.location_on),
          label: const Text("Pick Clinic Location"),
          onPressed: () async {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => LocationPickerScreen()),
            );

            if (result != null) {
              setState(() {
                _clinicLat = result['pickedLocation'].latitude;
                _clinicLng = result['pickedLocation'].longitude;
                _clinicSelectedAddress = result['pickedAddress'];
                _clinicAddressController.text = _clinicSelectedAddress!;
                _locationConfirmed = true;
              });

              // 🔥 AUTO FILL STATE & CITY
              await _autoFillStateCity(_clinicLat!, _clinicLng!);

              _showToast("Clinic location selected", isError: false);
            }
          },
        ),//
        // TextFormField(
        //   controller: _clinicAddressController,
        //   readOnly: true,
        //   onTap: () {
        //     setState(() {
        //       _mapExpanded = true;
        //     });
        //   },
        //   decoration: _decoration(
        //     "Clinic Address",
        //     Icons.local_hospital,
        //     inputFill,
        //     iconC,
        //     hintC,
        //   ),
        //   validator: (_) {
        //     if (!_locationConfirmed) {
        //       return "Please select clinic location on map";
        //     }
        //     return null;
        //   },
        // ),
        /*TextFormField(
          controller: _clinicAddressController,
          readOnly: !_locationConfirmed, // 🔥 editable only after map select
          maxLines: 3,
          decoration: _decoration(
            "Clinic Address (enter your whole address after selecting from map)",
            Icons.local_hospital,
            inputFill,
            iconC,
            hintC,
          ),
          validator: (_) {
            if (!_locationConfirmed) {
              return "Please select clinic location on map";
            }
            if (_clinicAddressController.text.trim().isEmpty) {
              return "Please enter clinic address";
            }
            return null;
          },
        ),

        const SizedBox(height: 8),
        _pickerDisabled(
          "Country",
          _selectedCountry,   // ✅ String
                   inputFill,
          iconC,
          hintC,
        ),
        _picker(
          "State",
          _selectedState,
          pickState,
          inputFill,
          iconC,
          hintC,
        ),
        _picker("City", _selectedCity, pickCity, inputFill, iconC, hintC),

        _input(
          "Pin Code",
          Icons.confirmation_num,
          _pinController,
          keyboard: TextInputType.number,
          validator: _validatePin,
          fill: inputFill,
          iconC: iconC,
          hintC: hintC,
        ),*/
        if (_locationConfirmed) ...[

          const SizedBox(height: 12),

          Text(
            "Clinic Address Details",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 10),

          /// Editable Address
          _multilineInput(
            "Clinic Address",
            Icons.local_hospital,
            _clinicAddressController,
            inputFill,
            iconC,
            hintC,
          ),

          _pickerDisabled(
            "Country",
            _selectedCountry,
            inputFill,
            iconC,
            hintC,
          ),

          _picker(
            "State",
            _selectedState,
            pickState,
            inputFill,
            iconC,
            hintC,
          ),

          _picker(
            "City",
            _selectedCity,
            pickCity,
            inputFill,
            iconC,
            hintC,
          ),

          _input(
            "Pin Code",
            Icons.confirmation_num,
            _pinController,
            keyboard: TextInputType.number,
            validator: _validatePin,
            fill: inputFill,
            iconC: iconC,
            hintC: hintC,
          ),
        ],

        const SizedBox(height: 10),

        _passwordField(
          "Password",
          _passwordController,
          true,
          inputFill,
          iconC,
          hintC,
        ),
        _passwordField(
          "Confirm Password",
          _confirmPasswordController,
          false,
          inputFill,
          iconC,
          hintC,
        ),

        const SizedBox(height: 16),

        // SizedBox(
        //   width: double.infinity,
        //   child: ElevatedButton.icon(
        //     icon: const Icon(Icons.schedule),
        //     label: const Text(
        //       "ENTER VISITING DETAILS",
        //       style: TextStyle(fontWeight: FontWeight.bold),
        //     ),
        //     onPressed: () => _openVisitingDetailsCard(context),
        //   ),
        // ),const SizedBox(height: 16),

        // Card(
        //
        //   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        //   child: ExpansionTile(
        //     leading: const Icon(Icons.schedule, color: Colors.blue),
        //     title: const Text(
        //       "Visiting Schedule",
        //       style: TextStyle(fontWeight: FontWeight.bold),
        //     ),
        //     subtitle: Text(
        //       _scheduleSummary(),
        //       style: const TextStyle(fontSize: 13),
        //     ),
        //     childrenPadding: const EdgeInsets.all(16),
        //     children: [
        //       _workingDaysTile(),
        //       _workingHoursTile(),
        //       _slotDurationTile(),
        //       _lunchTile(),
        //
        //       const SizedBox(height: 16),
        //
        //       SizedBox(
        //         width: double.infinity,
        //         child: ElevatedButton(
        //           onPressed: () {
        //             Fluttertoast.showToast(
        //               msg: "Schedule details submitted",
        //             );
        //           },
        //           child: const Text(
        //             "SUBMIT",
        //             style: TextStyle(fontWeight: FontWeight.bold),
        //           ),
        //         ),
        //       ),
        //     ],
        //   ),
        // ),
      ],
    );
  }



  void _selectWorkingDays(BuildContext context) {
    final days = [
      "Monday","Tuesday","Wednesday",
      "Thursday","Friday","Saturday","Sunday"
    ];

    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text("Select Working Days"),
          content: StatefulBuilder(
            builder: (context, setState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: days.map((d) {
                  return CheckboxListTile(
                    value: workingDays.contains(d),
                    title: Text(d),
                    onChanged: (v) {
                      setState(() {
                        v == true
                            ? workingDays.add(d)
                            : workingDays.remove(d);
                      });
                    },
                  );
                }).toList(),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("DONE"),
            ),
          ],
        );
      },
    );
  }



  Future<void> pickCity() async {
    if (_selectedState == null) {
      _showToast("Select state first");
      return;
    }

    if (loadingCities) return;

    final chosen = await _showSearchableModal<String>(
      cities,
      "Select City",
          (c) => c,
    );

    if (chosen != null) {
      setState(() => _selectedCity = chosen);
    }
  }

  Widget _genderSelector() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: ["Male", "Female", "Other"].map((g) {
          final selected = _selectedGender == g;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedGender = g),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFF3AA0FF)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white30),
                ),
                child: Text(
                  g,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: selected ? Colors.white : Colors.white70,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // -----------------------------------------
  // UI Helpers
  // -----------------------------------------
  Widget _picker(
    String title,
    String? value,
    VoidCallback onTap,
    Color fillColor,
    Color iconColor,
    Color hintColor,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: onTap,
        child: AbsorbPointer(
          child: TextFormField(
            decoration: _decoration(
              title,
              Icons.public,
              fillColor,
              iconColor,
              hintColor,
            ).copyWith(hintText: value ?? "Select $title"),
            validator: (v) => value == null ? "Please select $title" : null,
            style: TextStyle(
              color: fillColor.computeLuminance() > 0.5
                  ? Colors.black
                  : Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _input(
    String label,
    IconData icon,
    TextEditingController ctl, {
    TextInputType keyboard = TextInputType.text,
    String? Function(String?)? validator,
    Color? fill,
    Color? iconC,
    Color? hintC,
  }) {
    final fillColor = fill ?? Colors.white.withOpacity(.9);
    final iconColor = iconC ?? Colors.black87;
    final hintColor = hintC ?? Colors.grey.shade700;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctl,
        validator:
            validator ?? (v) => v!.trim().isEmpty ? "$label required" : null,
        keyboardType: keyboard,
        decoration: _decoration(label, icon, fillColor, iconColor, hintColor),
        style: TextStyle(
          color: fillColor.computeLuminance() > 0.5
              ? Colors.black
              : Colors.white,
        ),
      ),
    );
  }

  Widget _multilineInput(
    String label,
    IconData icon,
    TextEditingController ctl,
    Color fill,
    Color iconC,
    Color hintC,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctl,
        maxLines: 3,
        validator: _validateAddress,
        decoration: _decoration(label, icon, fill, iconC, hintC),
        style: TextStyle(
          color: fill.computeLuminance() > 0.5 ? Colors.black : Colors.white,
        ),
      ),
    );
  }

  Widget _passwordField(
    String label,
    TextEditingController ctl,
    bool isMain,
    Color fill,
    Color iconC,
    Color hintC,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctl,
        obscureText: isMain ? _obscurePassword : _obscureConfirm,
        validator: (v) {
          if (v == null || v.trim().isEmpty) return "$label required";
          if (isMain && v.trim().length < 6) return "Min 6 characters";
          if (!isMain && v != _passwordController.text) {
            return "Passwords do not match";
          }
          return null;
        },
        decoration: _decoration(label, Icons.lock, fill, iconC, hintC).copyWith(
          suffixIcon: IconButton(
            icon: Icon(
              isMain
                  ? (_obscurePassword ? Icons.visibility_off : Icons.visibility)
                  : (_obscureConfirm ? Icons.visibility_off : Icons.visibility),
              color: iconC,
            ),
            onPressed: () => setState(() {
              if (isMain) {
                _obscurePassword = !_obscurePassword;
              } else {
                _obscureConfirm = !_obscureConfirm;
              }
            }),
          ),
        ),
        style: TextStyle(
          color: fill.computeLuminance() > 0.5 ? Colors.black : Colors.white,
        ),
      ),
    );
  }

  InputDecoration _decoration(
    String hint,
    IconData icon,
    Color fillColor,
    Color iconColor,
    Color hintColor,
  ) {
    return InputDecoration(
      prefixIcon: Icon(icon, color: iconColor),
      filled: true,
      fillColor: fillColor,
      hintText: hint,
      hintStyle: TextStyle(color: hintColor),
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }
}

