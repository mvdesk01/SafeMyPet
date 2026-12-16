import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

import '../api/city_service.dart';
import '../api/doctor_profile_service.dart';
import '../api/doctor_registration_service.dart';
import '../api/state_service.dart';
import '../service/log_file_manager.dart';
import '../session_manager.dart';
import '../theme_notifier.dart';

//again
class DoctorProfileUpdatePage extends StatefulWidget {
  final String email;

  const DoctorProfileUpdatePage({super.key, required this.email});

  @override
  State<DoctorProfileUpdatePage> createState() =>
      _DoctorProfileUpdatePageState();
}

class _DoctorProfileUpdatePageState extends State<DoctorProfileUpdatePage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  bool _loading = true;
  bool _submitting = false;
  bool _isEditing = true;

  File? _petImage;

  int? _doctorId;
  String _existingPassword = "";
  String _gender = "M";
  bool _mapReady = false;

  String? _photoUrl;

  double? _clinicLat;
  double? _clinicLng;
  String? _clinicSelectedAddress;

  bool _mapExpanded = false;
  bool _locationConfirmed = false;
  File? _licenceImage;
  String? _licenceUrl;

  String _registrationNo = "";

  String _existingPhoto = "";

  GoogleMapController? _mapController;
  final TextEditingController _mapSearchController = TextEditingController();
  bool _isSearchingPlace = false;

  // ---------------- CONTROLLERS ----------------
  final nameCtrl = TextEditingController();
  final mobileCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final clinicCtrl = TextEditingController();
  final zipCtrl = TextEditingController();
  final experienceCtrl = TextEditingController();

  final phoneCtrl = TextEditingController();

  bool loadingStates = false;
  bool loadingCities = false;

  List<String> states = [];
  List<String> cities = [];

  final StateService _stateService = StateService();
  final CityService _cityService = CityService();

  final String _selectedCountry = "India";
  String? _selectedState;
  String? _selectedCity;

  LatLng? _previewLatLng;

  // 🔥 NEW

  @override
  void initState() {
    super.initState();
    _fetchDoctor();
    _loadStates();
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

  // ---------------- FETCH DOCTOR ----------------
  Future<void> _fetchDoctor() async {
    try {
      final doctor = await DoctorProfileService().getDoctorByEmail(
        email: widget.email,
      );

      if (doctor == null) {
        Fluttertoast.showToast(msg: "Doctor not found");
        Navigator.pop(context);
        return;
      }

      _doctorId = doctor["DoctorID"];
      nameCtrl.text = doctor["DoctorName"] ?? "";
      mobileCtrl.text = doctor["MobileNo"] ?? "";
      emailCtrl.text = doctor["EmailID"] ?? "";
      clinicCtrl.text = doctor["ClinicAddress"] ?? "";
      zipCtrl.text = doctor["ZipCode"] ?? "";
      experienceCtrl.text = doctor["Experience"]?.toString() ?? "";
      _gender = doctor["Gender"] ?? "M";
      _existingPassword = doctor["Password"] ?? "";
      _selectedState = doctor["State"]; // exact key from API
      _selectedCity = doctor["City"];
      final phone = doctor["PhoneNumber"]?.toString().trim() ?? "";
      phoneCtrl.text = phone.isEmpty ? "N/A" : phone;
      //phoneCtrl.text = doctor["PhoneNumber"] ?? "N/A";

      if (_selectedState != null && _selectedState!.isNotEmpty) {
        await _loadCities();
      }

      if ((doctor["Photo"] ?? "").toString().isNotEmpty) {
        _photoUrl =
        "${doctor["Photo"]}?t=${DateTime.now().millisecondsSinceEpoch}";
      }
      final licence = doctor["Licence"]?.toString().trim() ?? "";

      _licenceUrl = licence.isNotEmpty &&
          licence.toLowerCase() != "null"
          ? "$licence?t=${DateTime.now().millisecondsSinceEpoch}"
          : null;

      _registrationNo = doctor["RegistrationNo"]?.toString() ?? "";

      _clinicLat = doctor["Latitude"] != null
          ? double.tryParse(doctor["Latitude"].toString())
          : null;

      _clinicLng = doctor["Longitude"] != null
          ? double.tryParse(doctor["Longitude"].toString())
          : null;

      _clinicSelectedAddress = doctor["ClinicAddress"];
      clinicCtrl.text = _clinicSelectedAddress ?? "";

      _locationConfirmed = _clinicLat != null && _clinicLng != null;
      if (_clinicLat != null && _clinicLng != null && _mapController != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _mapController!.animateCamera(
            CameraUpdate.newLatLngZoom(LatLng(_clinicLat!, _clinicLng!), 16),
          );
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ---------------- IMAGE PICKER ----------------
  // Future<void> pickImage() async {
  //   if (!_isEditing) return;
  //
  //   showModalBottomSheet(
  //     context: context,
  //     builder: (_) {
  //       return SafeArea(
  //         child: Column(
  //           mainAxisSize: MainAxisSize.min,
  //           children: [
  //             ListTile(
  //               leading: const Icon(Icons.camera_alt),
  //               title: const Text("Take Photo"),
  //               onTap: () {
  //                 Navigator.pop(context);
  //                 _getImage(ImageSource.camera);
  //               },
  //             ),
  //
  //             ListTile(
  //               leading: const Icon(Icons.photo),
  //               title: const Text("Choose from Gallery"),
  //               onTap: () {
  //                 Navigator.pop(context);
  //                 _getImage(ImageSource.gallery);
  //               },
  //             ),
  //           ],
  //         ),
  //       );
  //     },
  //   );
  // }
  //
  // Future<void> _getImage(ImageSource source) async {
  //   try {
  //     final picked = await ImagePicker().pickImage(
  //       source: source,
  //       imageQuality: 100,
  //     );
  //
  //     if (picked == null) return;
  //
  //     File file = File(picked.path);
  //
  //     int originalSize = await file.length();
  //
  //     print(
  //       "Original size: "
  //       "${(originalSize / 1024 / 1024).toStringAsFixed(2)} MB",
  //     );
  //
  //     /// 🔥 ALWAYS RE-ENCODE TO JPG
  //     final dir = await getTemporaryDirectory();
  //
  //     final targetPath =
  //         "${dir.path}/${DateTime.now().millisecondsSinceEpoch}.jpg";
  //
  //     final compressedFile = await FlutterImageCompress.compressAndGetFile(
  //       file.absolute.path,
  //       targetPath,
  //
  //       /// 🔥 IMPORTANT
  //       format: CompressFormat.jpeg,
  //
  //       /// QUALITY
  //       quality: 85,
  //
  //       /// SAFE SIZE
  //       minWidth: 1080,
  //       minHeight: 1080,
  //     );
  //
  //     if (compressedFile == null) {
  //       Fluttertoast.showToast(msg: "Image processing failed");
  //       return;
  //     }
  //
  //     file = File(compressedFile.path);
  //
  //     int finalSize = await file.length();
  //
  //     print(
  //       "Processed size: "
  //       "${(finalSize / 1024 / 1024).toStringAsFixed(2)} MB",
  //     );
  //
  //     /// ❌ STILL TOO LARGE
  //     if (finalSize > 3 * 1024 * 1024) {
  //       Fluttertoast.showToast(msg: "Image too large");
  //       return;
  //     }
  //
  //     /// ✅ SAVE IMAGE
  //     setState(() {
  //       _petImage = file;
  //     });
  //   } catch (e) {
  //     print("IMAGE PICK ERROR: $e");
  //
  //     Fluttertoast.showToast(msg: "Failed to load image");
  //   }
  // }

  Future<void> pickImage({bool isLicence = false}) async {
    if (!_isEditing || _submitting) return;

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

                  _getImage(
                    ImageSource.camera,
                    isLicence: isLicence,
                  );
                },
              ),

              ListTile(
                leading: const Icon(Icons.photo),
                title: const Text("Choose from Gallery"),
                onTap: () {
                  Navigator.pop(context);

                  _getImage(
                    ImageSource.gallery,
                    isLicence: isLicence,
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _getImage(ImageSource source, {bool isLicence = false,}) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 100,
      );

      if (picked == null) return;

      final originalFile = File(picked.path);
      final originalSize = await originalFile.length();

      final imageType = isLicence ? "LICENCE" : "PROFILE";

      debugPrint(
        "$imageType Original size: "
            "${(originalSize / 1024).toStringAsFixed(2)} KB",
      );

      final dir = await getTemporaryDirectory();

      // Different compression settings for photo and licence
      int quality = isLicence ? 60 : 40;

      final int dimension = isLicence ? 1280 : 640;

      final int maxSize = isLicence
          ? 500 * 1024
          : 200 * 1024;

      final int minQuality = isLicence ? 40 : 20;

      File? file;
      int finalSize = 0;

      // Compress until the target size is achieved
      while (quality >= minQuality) {
        final targetPath =
            "${dir.path}/${imageType}_"
            "${DateTime.now().microsecondsSinceEpoch}.jpg";

        final compressedFile =
        await FlutterImageCompress.compressAndGetFile(
          originalFile.absolute.path,
          targetPath,
          format: CompressFormat.jpeg,
          quality: quality,
          minWidth: dimension,
          minHeight: dimension,
          keepExif: false,
        );

        if (compressedFile == null) {
          Fluttertoast.showToast(
            msg: "Image processing failed",
          );
          return;
        }

        final candidate = File(compressedFile.path);

        finalSize = await candidate.length();

        debugPrint(
          "$imageType Quality: $quality, "
              "Size: ${(finalSize / 1024).toStringAsFixed(2)} KB",
        );

        if (finalSize <= maxSize && finalSize > 0) {
          file = candidate;
          break;
        }

        // Remove unsuccessful temporary compressed file
        await candidate.delete();

        quality -= 10;
      }

      if (file == null) {
        Fluttertoast.showToast(
          msg: isLicence
              ? "Licence image too large. Please select a smaller image."
              : "Profile image too large. Please select a smaller image.",
        );
        return;
      }

      debugPrint(
        "$imageType Final size: "
            "${(finalSize / 1024).toStringAsFixed(2)} KB",
      );

      debugPrint(
        "$imageType Size reduced by: "
            "${((1 - finalSize / originalSize) * 100).toStringAsFixed(2)}%",
      );

      if (!mounted || !_isEditing || _submitting) return;

      setState(() {
        if (isLicence) {
          _licenceImage = file;
        } else {
          _petImage = file;
        }
      });

    } catch (e) {
      debugPrint("IMAGE PICK ERROR: $e");

      Fluttertoast.showToast(
        msg: "Failed to load image",
      );
    }
  }

  Widget _buildLicenceSection(bool isDark) {
    final bool hasLicence =
        _licenceUrl != null && _licenceUrl!.isNotEmpty;

    final bool hasSelectedImage = _licenceImage != null;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.black.withOpacity(0.2)
            : Colors.white.withOpacity(0.6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Doctor Licence (Optional)",
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),

          const SizedBox(height: 12),

          // Newly selected licence
          if (hasSelectedImage)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                _licenceImage!,
                width: double.infinity,
                height: 160,
                fit: BoxFit.contain,
              ),
            )

          // Existing licence
          else if (hasLicence)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                _licenceUrl!,
                width: double.infinity,
                height: 160,
                fit: BoxFit.contain,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;

                  return const SizedBox(
                    height: 160,
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                },
                errorBuilder: (_, __, ___) {
                  return const Center(
                    child: Text("Unable to load licence"),
                  );
                },
              ),
            )

          // No licence available
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                children: [
                  Icon(
                    Icons.description_outlined,
                    size: 42,
                    color: Colors.grey.shade500,
                  ),

                  const SizedBox(height: 8),

                  Text(
                    "No Licence",
                    style: TextStyle(
                      color: isDark
                          ? Colors.white70
                          : Colors.black54,
                    ),
                  ),
                ],
              ),
            ),

          // Upload or change licence only in edit mode
          if (_isEditing) ...[
            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _submitting
                    ? null
                    : () => pickImage(isLicence: true),
                icon: const Icon(Icons.upload_file),
                label: Text(
                  hasLicence || hasSelectedImage
                      ? "Change Licence"
                      : "Upload Licence",
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }



  Future<String> _imageToHex(File image) async {
    final bytes = await image.readAsBytes();
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  Future<String> _networkImageToHex(String imageUrl) async {
    try {
      final response = await Dio().get(
        imageUrl,
        options: Options(responseType: ResponseType.bytes),
      );

      final Uint8List bytes = Uint8List.fromList(response.data);

      return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    } catch (e) {
      debugPrint("HEX convert error: $e");
      return "";
    }
  }

  // Future<void> _submit() async {
  //   if (!_formKey.currentState!.validate()) return;
  //   if (_doctorId == null) return;
  //
  //   if (_isEditing &&
  //       (!_locationConfirmed || _clinicLat == null || _clinicLng == null)) {
  //     Fluttertoast.showToast(msg: "Please select clinic location on map");
  //     setState(() => _submitting = false);
  //     return;
  //   }
  //
  //   setState(() => _submitting = true); //
  //   final devicetoken = await FirebaseMessaging.instance.getToken();
  //   print("device token doctor update $devicetoken");
  //   try {
  //     String photoHex = "";
  //
  //     if (_petImage != null) {
  //       // ✅ New image selected
  //       photoHex = await _imageToHex(_petImage!);
  //     } else if (_photoUrl != null && _photoUrl!.isNotEmpty) {
  //       // ✅ Convert OLD NETWORK IMAGE to HEX
  //       photoHex = await _networkImageToHex(_photoUrl!);
  //     } //
  //     await DoctorRegistrationService().updateDoctor(
  //       doctorId: _doctorId!,
  //       doctorName: nameCtrl.text.trim(),
  //       //
  //       mobileNo: mobileCtrl.text.trim(),
  //       email: emailCtrl.text.trim(),
  //       gender: _gender,
  //
  //       clinicAddress: clinicCtrl.text.trim(),
  //
  //       zipCode: zipCtrl.text.trim(),
  //       city: _selectedCity ?? "",
  //       state: _selectedState ?? "",
  //
  //       photo: photoHex,
  //
  //       experience: experienceCtrl.text.trim(),
  //
  //       password: _existingPassword,
  //
  //       latitude: _clinicLat?.toString() ?? "",
  //       longitude: _clinicLng?.toString() ?? "",
  //
  //       phoneNo: phoneCtrl.text.trim() == "N/A" ? "" : phoneCtrl.text.trim(),
  //
  //       devicetoken: devicetoken.toString(),
  //     );
  //
  //     // ✅ SUCCESS UX
  //     Fluttertoast.showToast(msg: "Profile updated successfully");
  //
  //     setState(() {
  //       _isEditing = false;
  //
  //       _petImage = null;
  //     });
  //     Navigator.pop(context, {"updated": true});
  //   } catch (e) {
  //     Fluttertoast.showToast(msg: "Update failed");
  //   } finally {
  //     if (mounted) setState(() => _submitting = false);
  //   }
  // }

  Future<void> _submit() async {
    if (_submitting || !_isEditing) return;

    if (!_formKey.currentState!.validate()) return;

    if (_doctorId == null) return;

    if (!_locationConfirmed ||
        _clinicLat == null ||
        _clinicLng == null) {
      Fluttertoast.showToast(
        msg: "Please select clinic location on map",
      );
      return;
    }

    setState(() => _submitting = true);

    try {
      final devicetoken =
      await FirebaseMessaging.instance.getToken();

      // Profile photo is optional
      final String photoHex = _petImage != null
          ? await _imageToHex(_petImage!)
          : "";

      // Licence is optional
      final String licenceHex = _licenceImage != null
          ? await _imageToHex(_licenceImage!)
          : "";

      final result =
      await DoctorRegistrationService().updateDoctor(
        doctorId: _doctorId!,
        doctorName: nameCtrl.text.trim(),
        mobileNo: mobileCtrl.text.trim(),
        email: emailCtrl.text.trim(),
        gender: _gender,

        clinicAddress: clinicCtrl.text.trim(),

        zipCode: zipCtrl.text.trim(),
        city: _selectedCity ?? "",
        state: _selectedState ?? "",

        photo: photoHex,

        experience: experienceCtrl.text.trim(),

        password: _existingPassword,

        latitude: _clinicLat?.toString() ?? "",
        longitude: _clinicLng?.toString() ?? "",

        phoneNo: phoneCtrl.text.trim() == "N/A"
            ? ""
            : phoneCtrl.text.trim(),

        devicetoken: devicetoken ?? "",

        // Preserve registration number
        registrationNo: _registrationNo,

        // Send new licence if selected
        licence: licenceHex,
      );

      final out = extractOutputMessage(result);

      debugPrint("Doctor Update Response: $out");

      final message = out.trim().toLowerCase();

      if (!message.contains("successfully") ||
          message.contains("unsuccessful") ||
          message.contains("not successful")) {
        Fluttertoast.showToast(
          msg: out.isNotEmpty ? out : "Update failed",
        );
        return;
      }

      Fluttertoast.showToast(
        msg: "Profile updated successfully",
      );

      if (!mounted) return;

      Navigator.pop(context, {
        "updated": true,
      });

    } catch (e) {
      LogFileManager.writeLog("Doctor profile update error: $e");

      Fluttertoast.showToast(msg: "Update failed");

    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }
  String extractOutputMessage(dynamic response) {
    if (response == null) return "";

    if (response is List && response.isNotEmpty) {
      response = response.first;
    }

    if (response is Map) {
      return response['OutputResult']?.toString() ??
          response['OutPutResult']?.toString() ??
          response['OutMsg']?.toString() ??
          "";
    }

    return response.toString();
  }

  Widget _shimmerBox({
    double height = 16,
    double width = double.infinity,
    double radius = 12,
  }) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  Widget _shimmerProfileImage() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Container(
        width: 140,
        height: 140,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _shimmerFormCard() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            _shimmerBox(height: 22),
            const SizedBox(height: 16),
            _shimmerBox(height: 22),
            const SizedBox(height: 16),
            _shimmerBox(height: 22),
            const SizedBox(height: 16),
            _shimmerBox(height: 22),
            const SizedBox(height: 16),
            _shimmerBox(height: 22),
            const SizedBox(height: 16),
            _shimmerBox(height: 22),
          ],
        ),
      ),
    );
  }

  Widget _loadingShimmerPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          _shimmerProfileImage(),
          const SizedBox(height: 20),
          _shimmerFormCard(),
        ],
      ),
    );
  }

  Future<void> pickState() async {
    if (!_isEditing) return;

    final chosen = await _showSearchableModal<String>(
      states,
      "Select State",
      (s) => s,
    );

    if (chosen != null) {
      setState(() {
        _selectedState = chosen;
        _selectedCity = null;
        cities.clear();
      });

      await _loadCities();
    }
  }

  Future<void> pickCity() async {
    if (!_isEditing) return;

    if (_selectedState == null) {
      _showToast("Select state first");
      return;
    }

    final chosen = await _showSearchableModal<String>(
      cities,
      "Select City",
      (c) => c,
    );

    if (chosen != null) {
      setState(() => _selectedCity = chosen);
    }
  }

  Future<T?> _showSearchableModal<T>(
    List<T> items,
    String title,
    String Function(T) label,
  ) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final searchCtl = TextEditingController();
        final filtered = ValueNotifier<List<T>>(List.from(items));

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
                Padding(
                  padding: const EdgeInsets.all(12),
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
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: TextField(
                    controller: searchCtl,
                    decoration: const InputDecoration(
                      hintText: "Search...",
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ValueListenableBuilder<List<T>>(
                    valueListenable: filtered,
                    builder: (_, list, __) {
                      return ListView.builder(
                        itemCount: list.length,
                        itemBuilder: (_, i) => ListTile(
                          title: Text(label(list[i])),
                          onTap: () => Navigator.pop(context, list[i]),
                        ),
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

  // ---------------- UI ----------------
  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeNotifier>(context).isDark;

    final gradient = LinearGradient(
      colors: isDark
          ? const [Color(0xFF0F1724), Color(0xFF122231)]
          : const [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
    final inputFill = isDark
        ? Colors.black.withOpacity(0.2)
        : Colors.white.withOpacity(0.6);

    final iconC = isDark ? Colors.white70 : Colors.black87;
    final hintC = isDark ? Colors.grey.shade400 : Colors.grey.shade700;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: gradient),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: const Text(
              "DOCTOR PROFILE",
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            actions: [
              IconButton(
                icon: Icon(_isEditing ? Icons.lock_open : Icons.edit),
                onPressed: () => setState(() => _isEditing = !_isEditing),
              ),
            ],
          ),
          body: SafeArea(
            child: _loading
                ? _loadingShimmerPage()
                : Column(
                    children: [
                      // ---------- EDIT MODE BADGE ----------
                      if (_isEditing)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0FB9B1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              "EDIT MODE",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        ),

                      const SizedBox(height: 14),

                      // ---------- PROFILE IMAGE ----------
                      Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.blueAccent,
                                width: 3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.25),
                                  blurRadius: 10,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: CircleAvatar(
                              radius: 70,
                              backgroundColor: Colors.grey.shade300,
                              backgroundImage: _petImage != null
                                  ? FileImage(_petImage!)
                                  : (_photoUrl != null && _photoUrl!.isNotEmpty)
                                  ? NetworkImage(_photoUrl!)
                                  : null,
                              child:
                                  _petImage == null &&
                                      (_photoUrl == null || _photoUrl!.isEmpty)
                                  ? const Icon(
                                      Icons.person,
                                      size: 50,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                          ),
                          if (_isEditing)
                            GestureDetector(
                              onTap: pickImage,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.blueAccent,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.camera_alt,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // ---------- FORM ----------
                      Expanded(
                        child: Scrollbar(
                          thumbVisibility: true,
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(20),
                            child: Form(
                              key: _formKey,
                              child: Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.black.withOpacity(0.25)
                                      : Colors.white.withOpacity(0.4),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Column(
                                  children: [
                                    _field("Doctor Name", nameCtrl, isDark),
                                    _field(
                                      "Mobile Number",
                                      mobileCtrl,
                                      isDark,
                                      keyboard: TextInputType.phone,
                                    ),
                                    _field(
                                      "Phone Number",
                                      phoneCtrl,
                                      isDark,
                                      keyboard: TextInputType.phone,
                                    ),

                                    _field(
                                      "Email",
                                      emailCtrl,
                                      isDark,
                                      readOnly: true,
                                    ),
                                    _genderDropdown(isDark),
                                    // _field("Clinic Address", clinicCtrl, isDark),

                                    // TextFormField(
                                    //   controller: clinicCtrl,
                                    //   readOnly: true,
                                    //   onTap: _isEditing
                                    //       ? () => setState(() => _mapExpanded = true)
                                    //       : null,
                                    //   decoration: InputDecoration(
                                    //     labelText: "Clinic Address",
                                    //     filled: true,
                                    //     fillColor: isDark
                                    //         ? Colors.black.withOpacity(0.2)
                                    //         : Colors.white.withOpacity(0.6),
                                    //     border: OutlineInputBorder(
                                    //       borderRadius: BorderRadius.circular(14),
                                    //       borderSide: BorderSide.none,
                                    //     ),
                                    //   ),
                                    //   validator: (_) {
                                    //     if (_isEditing && !_locationConfirmed) {
                                    //       return "Please select clinic location on map";
                                    //     }
                                    //     return null;
                                    //   },
                                    // ),
                                    if (_isEditing && !_locationConfirmed)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 12,
                                        ),
                                        child: ElevatedButton.icon(
                                          icon: const Icon(Icons.location_on),
                                          label: const Text(
                                            "Pick Clinic Location",
                                          ),
                                          onPressed: () {
                                            setState(() => _mapExpanded = true);
                                          },
                                        ),
                                      ),

                                    AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 350,
                                      ),
                                      curve: Curves.easeInOut,
                                      height: _mapExpanded ? 380 : 120,
                                      margin: const EdgeInsets.only(bottom: 16),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        color: Colors.grey.shade200,
                                      ),
                                      child: Stack(
                                        children: [
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                            child:
                                                /* GoogleMap(
                                        initialCameraPosition: CameraPosition(
                                          target: _clinicLat != null
                                              ? LatLng(_clinicLat!, _clinicLng!)
                                              : const LatLng(20.5937, 78.9629),
                                          zoom: _mapExpanded ? 16 : 5,
                                        ),
                                        // onMapCreated: (c) => _mapController = c,
                                        onMapCreated: (c) {
                                          _mapController = c;
                                          _mapReady = true;

                                          // 👇 if data already loaded
                                          _moveCameraToClinicIfAvailable();
                                        },

                                          markers: {
                                            if (_previewLatLng != null)
                                              Marker(
                                                markerId: const MarkerId("preview"),
                                                position: _previewLatLng!,
                                                icon: BitmapDescriptor.defaultMarkerWithHue(
                                                  BitmapDescriptor.hueAzure,
                                                ),
                                              )
                                            else if (_clinicLat != null && _clinicLng != null)
                                              Marker(
                                                markerId: const MarkerId("clinic"),
                                                position: LatLng(_clinicLat!, _clinicLng!),
                                              ),
                                          },

                                        // onTap: !_isEditing ? null : (latLng) async {
                                        //   if (!_mapExpanded) {
                                        //     setState(() => _mapExpanded = true);
                                        //     return;
                                        //   }
                                        //
                                        //   _previewLatLng = latLng; // 🔥 update preview
                                        //
                                        //   setState(() {
                                        //     _clinicLat = latLng.latitude;
                                        //     _clinicLng = latLng.longitude;
                                        //   });
                                        //
                                        //   final address = await _reverseGeocodeLatLng(
                                        //     latLng.latitude,
                                        //     latLng.longitude,
                                        //   );
                                        //
                                        //   if (!mounted) return;
                                        //
                                        //   setState(() {
                                        //     _clinicSelectedAddress = address;
                                        //     clinicCtrl.text = address;
                                        //   });
                                        // },
                                        onTap: !_isEditing
                                            ? null
                                            : (latLng) {
                                          if (!_mapExpanded) {
                                            setState(() => _mapExpanded = true);
                                            return;
                                          }

                                          setState(() {
                                            _previewLatLng = latLng;
                                          });
                                        },



                                        myLocationButtonEnabled: false,
                                        zoomControlsEnabled: false,
                                      )*/
                                                GoogleMap(
                                                  initialCameraPosition:
                                                      CameraPosition(
                                                        target:
                                                            _clinicLat != null
                                                            ? LatLng(
                                                                _clinicLat!,
                                                                _clinicLng!,
                                                              )
                                                            : const LatLng(
                                                                20.5937,
                                                                78.9629,
                                                              ),
                                                        zoom: _mapExpanded
                                                            ? 16
                                                            : 5,
                                                      ),

                                                  onMapCreated: (c) {
                                                    _mapController = c;
                                                    _mapReady = true;
                                                    _moveCameraToClinicIfAvailable();
                                                  },

                                                  markers: {
                                                    if (_previewLatLng != null)
                                                      Marker(
                                                        markerId:
                                                            const MarkerId(
                                                              "preview",
                                                            ),
                                                        position:
                                                            _previewLatLng!,
                                                        icon:
                                                            BitmapDescriptor.defaultMarkerWithHue(
                                                              BitmapDescriptor
                                                                  .hueAzure,
                                                            ),
                                                      )
                                                    else if (_clinicLat !=
                                                            null &&
                                                        _clinicLng != null)
                                                      Marker(
                                                        markerId:
                                                            const MarkerId(
                                                              "clinic",
                                                            ),
                                                        position: LatLng(
                                                          _clinicLat!,
                                                          _clinicLng!,
                                                        ),
                                                      ),
                                                  },

                                                  onTap: !_isEditing
                                                      ? null
                                                      : (latLng) {
                                                          if (!_mapExpanded) {
                                                            setState(
                                                              () =>
                                                                  _mapExpanded =
                                                                      true,
                                                            );
                                                            return;
                                                          }
                                                          setState(() {
                                                            _previewLatLng =
                                                                latLng;
                                                          });
                                                        },

                                                  zoomGesturesEnabled: true,
                                                  scrollGesturesEnabled: true,
                                                  rotateGesturesEnabled: true,
                                                  tiltGesturesEnabled: true,

                                                  myLocationButtonEnabled:
                                                      false,
                                                  zoomControlsEnabled: false,

                                                  // 🔥 THIS IS THE FIX
                                                  gestureRecognizers: {
                                                    Factory<
                                                      OneSequenceGestureRecognizer
                                                    >(
                                                      () =>
                                                          EagerGestureRecognizer(),
                                                    ),
                                                  },
                                                ),
                                          ),

                                          // 🔍 SEARCH BAR (only when expanded & editing)
                                          if (_mapExpanded && _isEditing)
                                            Positioned(
                                              top: 12,
                                              left: 12,
                                              right: 12,
                                              child: Material(
                                                elevation: 4,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                child: TextField(
                                                  controller:
                                                      _mapSearchController,
                                                  textInputAction:
                                                      TextInputAction.search,
                                                  onSubmitted: _searchPlace,
                                                  decoration: const InputDecoration(
                                                    hintText:
                                                        "Search clinic location",
                                                    prefixIcon: Icon(
                                                      Icons.search,
                                                    ),
                                                    border: InputBorder.none,
                                                    filled: true,
                                                    fillColor: Colors.white,
                                                  ),
                                                ),
                                              ),
                                            ),

                                          // ✅ CONFIRM BUTTON
                                          if (_mapExpanded && _isEditing)
                                            Positioned(
                                              bottom: 12,
                                              right: 12,
                                              child: ElevatedButton.icon(
                                                icon: const Icon(Icons.check),
                                                label: const Text(
                                                  "Confirm Location",
                                                ),
                                                // onPressed: () {
                                                //   if (_clinicLat == null) {
                                                //     Fluttertoast.showToast(
                                                //         msg: "Please select a location");
                                                //     return;
                                                //   }
                                                //
                                                //   setState(() {
                                                //     _mapExpanded = false;
                                                //     _locationConfirmed = true;
                                                //   });
                                                //
                                                //   Fluttertoast.showToast(
                                                //       msg: "Clinic location updated");
                                                // },
                                                onPressed: () async {
                                                  if (_previewLatLng == null) {
                                                    Fluttertoast.showToast(
                                                      msg:
                                                          "Please select a location",
                                                    );
                                                    return;
                                                  }

                                                  setState(() {
                                                    _clinicLat = _previewLatLng!
                                                        .latitude;
                                                    _clinicLng = _previewLatLng!
                                                        .longitude;
                                                    _locationConfirmed = true;
                                                    _mapExpanded = false;
                                                  });

                                                  final address =
                                                      await _reverseGeocodeLatLng(
                                                        _clinicLat!,
                                                        _clinicLng!,
                                                      );
                                                  await _autoFillStateCity(
                                                    _clinicLat!,
                                                    _clinicLng!,
                                                  );

                                                  if (!mounted) return;

                                                  setState(() {
                                                    _clinicSelectedAddress =
                                                        address;
                                                    clinicCtrl.text = address;
                                                    _previewLatLng =
                                                        null; // 🔥 clear preview
                                                  });

                                                  Fluttertoast.showToast(
                                                    msg:
                                                        "Clinic location updated",
                                                  );
                                                },
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),

                                    // _pickerDisabled(
                                    //   "Country",
                                    //   _selectedCountry,   // ✅ String
                                    //   inputFill,
                                    //   iconC,
                                    //   hintC,
                                    // ),
                                    /* _picker(
                                "State",
                                _selectedState,
                                pickState,
                                inputFill,
                                iconC,
                                hintC,
                              ),
                              _picker("City", _selectedCity, pickCity, inputFill, iconC, hintC),

                              _field("Zip Code", zipCtrl, isDark,
                                  keyboard: TextInputType.number),*/
                                    if (_locationConfirmed) ...[
                                      const SizedBox(height: 12),

                                      // _field(
                                      //   "Clinic Address",
                                      //   clinicCtrl,
                                      //   isDark,
                                      //   readOnly: !_isEditing,   // editable only in edit mode
                                      // ),
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 16,
                                        ),
                                        child: TextFormField(
                                          controller: clinicCtrl,
                                          readOnly: !_isEditing,
                                          maxLines: 4,
                                          // 🔥 increase height
                                          style: TextStyle(
                                            color: isDark
                                                ? Colors.white
                                                : Colors.black,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          decoration: InputDecoration(
                                            labelText: "Clinic Address",
                                            filled: true,
                                            fillColor: isDark
                                                ? Colors.black.withOpacity(0.2)
                                                : Colors.white.withOpacity(0.6),
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              borderSide: BorderSide.none,
                                            ),
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 16,
                                                  vertical: 20,
                                                ),
                                          ),
                                        ),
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

                                      _field(
                                        "Zip Code",
                                        zipCtrl,
                                        isDark,
                                        keyboard: TextInputType.number,
                                      ),
                                    ],
                                    _field(
                                      "Experience (years)",
                                      experienceCtrl,
                                      isDark,
                                      keyboard:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                    ),
                                    _buildLicenceSection(isDark),
                                    if (_isEditing)
                                      SizedBox(
                                        width: double.infinity,
                                        height: 52,
                                        child: ElevatedButton(
                                          onPressed: _submitting
                                              ? null
                                              : _submit,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                Colors.blueAccent, // ✅ BLUE
                                            elevation: 6,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                            ),
                                          ),
                                          child: _submitting
                                              ? const SizedBox(
                                                  height: 22,
                                                  width: 22,
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        color: Colors.white,
                                                      ),
                                                )
                                              : const Text(
                                                  "UPDATE PROFILE",
                                                  style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w700,
                                                    letterSpacing: 1.0,
                                                    color:
                                                        Colors.white, // ✅ TEXT
                                                  ),
                                                ),
                                        ),
                                      ),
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

  Future<void> _autoFillStateCity(double lat, double lng) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(lat, lng);

      if (placemarks.isEmpty) return;

      final place = placemarks.first;

      final detectedState = place.administrativeArea?.trim();
      final detectedCity =
          place.locality?.trim() ?? place.subAdministrativeArea?.trim();

      final detectedPin = place.postalCode?.trim();

      if (detectedState == null) return;

      final matchedState = states.firstWhere(
        (s) => s.toLowerCase().trim() == detectedState.toLowerCase().trim(),
        orElse: () => "",
      );

      if (matchedState.isEmpty) return;

      setState(() {
        _selectedState = matchedState;
        _selectedCity = null;
      });

      await _loadCities();

      if (detectedCity != null) {
        final matchedCity = cities.firstWhere(
          (c) =>
              c.toLowerCase().contains(detectedCity.toLowerCase()) ||
              detectedCity.toLowerCase().contains(c.toLowerCase()),
          orElse: () => "",
        );

        if (matchedCity.isNotEmpty) {
          setState(() => _selectedCity = matchedCity);
        }
      }

      if (detectedPin != null) {
        setState(() => zipCtrl.text = detectedPin);
      }
    } catch (e) {
      LogFileManager.writeLog("Auto detect error: $e");
    }
  }

  void _moveCameraToClinicIfAvailable() {
    if (_mapController == null ||
        !_mapReady ||
        _clinicLat == null ||
        _clinicLng == null)
      return;

    _mapController!.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(_clinicLat!, _clinicLng!), 16),
    );
  }

  Future<String> _reverseGeocodeLatLng(double lat, double lng) async {
    try {
      final uri = Uri.parse(
        "https://nominatim.openstreetmap.org/reverse"
        "?format=json"
        "&lat=$lat"
        "&lon=$lng",
      );

      final response = await Dio().get(
        uri.toString(),
        options: Options(
          headers: {
            "User-Agent": "pet-alert-app", // REQUIRED by Nominatim
          },
        ),
      );

      if (response.data != null && response.data['display_name'] != null) {
        return response.data['display_name'];
      }
    } catch (e) {
      LogFileManager.writeLog("Reverse geocoding failed: $e");
    }

    return "Selected clinic location";
  }

  // Widget _picker(
  //     String title,
  //     String? value,
  //     VoidCallback onTap,
  //     Color fillColor,
  //     Color iconColor,
  //     Color hintColor,
  //     ) {
  //   return Padding(
  //     padding: const EdgeInsets.only(bottom: 12),
  //     child: GestureDetector(
  //       onTap: _isEditing ? onTap : null, // 🔥 KEY LINE
  //       child: AbsorbPointer(
  //         child: TextFormField(
  //           decoration: _decoration(
  //             title,
  //             Icons.public,
  //             fillColor,
  //             iconColor,
  //             hintColor,
  //           ).copyWith(hintText: value ?? "Select $title"),
  //           validator: (v) {
  //             if (_isEditing && value == null) {
  //               return "Please select $title";
  //             }
  //             return null;
  //           },
  //           style: TextStyle(
  //             color: fillColor.computeLuminance() > 0.5
  //                 ? Colors.black
  //                 : Colors.white,
  //           ),
  //         ),
  //       ),
  //     ),
  //   );
  // }
  Widget _picker(
    String title,
    String? value,
    VoidCallback onTap,
    Color fillColor,
    Color iconColor,
    Color hintColor,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        onTap: _isEditing ? onTap : null,
        child: AbsorbPointer(
          child: TextFormField(
            controller: TextEditingController(text: value ?? ""),
            readOnly: true,
            style: TextStyle(
              color: fillColor.computeLuminance() > 0.5
                  ? Colors.black
                  : Colors.white,
              fontWeight: FontWeight.w600, // 🔥 make bold
            ),
            decoration: InputDecoration(
              labelText: title,
              filled: true,
              fillColor: fillColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
            validator: (v) {
              if (_isEditing && (value == null || value.isEmpty)) {
                return "Please select $title";
              }
              return null;
            },
          ),
        ),
      ),
    );
  }

  Future<void> _searchPlace(String query) async {
    if (query.trim().isEmpty) return;

    setState(() => _isSearchingPlace = true);

    try {
      final locations = await locationFromAddress(query);

      if (locations.isEmpty) {
        _showToast("Location not found");
        return;
      }

      final loc = locations.first;

      // 🔥 PREVIEW ONLY
      setState(() {
        _previewLatLng = LatLng(loc.latitude, loc.longitude);
      });

      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(_previewLatLng!, 16),
      );
    } catch (_) {
      _showToast("Location not found");
    } finally {
      if (mounted) setState(() => _isSearchingPlace = false);
    }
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

  // ---------------- FIELD ----------------
  Widget _field(
    String label,
    TextEditingController ctrl,
    bool isDark, {
    TextInputType keyboard = TextInputType.text,
    bool readOnly = false,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    final lock = !_isEditing || readOnly;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: ctrl,
        readOnly: lock,
        keyboardType: keyboard,
        // validator: (v) =>
        // v == null || v.trim().isEmpty ? "Required" : null,
        inputFormatters: inputFormatters,
        validator:
            validator ??
            (v) {
              if (v == null || v.trim().isEmpty) return "Required";
              return null;
            },
        style: TextStyle(
          color: isDark ? Colors.white : Colors.black,
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: isDark
              ? Colors.black.withOpacity(0.2)
              : Colors.white.withOpacity(0.6), // ✅ TRANSPARENT
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _genderDropdown(bool isDark) {
    final lock = !_isEditing;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Theme(
        data: Theme.of(
          context,
        ).copyWith(disabledColor: isDark ? Colors.white : Colors.black),
        child: DropdownButtonFormField<String>(
          value: _gender,
          dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          iconEnabledColor: isDark ? Colors.white : Colors.black87,
          iconDisabledColor: isDark ? Colors.white : Colors.black87,
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black,
            fontWeight: FontWeight.w600,
          ),
          onChanged: lock ? null : (v) => setState(() => _gender = v!),
          items: const [
            DropdownMenuItem(value: "M", child: Text("Male")),
            DropdownMenuItem(value: "F", child: Text("Female")),
            DropdownMenuItem(value: "O", child: Text("Other")),
          ],
          decoration: InputDecoration(
            labelText: "Gender",
            labelStyle: TextStyle(color: isDark ? Colors.white : Colors.black),
            floatingLabelStyle: TextStyle(
              color: isDark ? Colors.white : Colors.blue,
              fontWeight: FontWeight.w600,
            ),
            filled: true,
            fillColor: isDark
                ? Colors.black.withOpacity(0.2)
                : Colors.white.withOpacity(0.6),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ),
    );
  }
}
