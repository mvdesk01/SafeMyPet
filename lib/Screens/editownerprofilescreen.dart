import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'dart:ui';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../api/city_service.dart';
import '../api/owner_details_service.dart';
import '../api/owner_registration_service.dart';
import '../api/state_service.dart';
import '../session_manager.dart';
import '../theme_notifier.dart';

class OwnerUpdateProfileScreen extends StatefulWidget {
  final String email;

  const OwnerUpdateProfileScreen({Key? key, required this.email})
    : super(key: key);

  @override
  State<OwnerUpdateProfileScreen> createState() =>
      _OwnerUpdateProfileScreenState();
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
  String _profileUrl = "";

  final StateService _stateService = StateService();
  final CityService _cityService = CityService();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final data = await OwnerDetailsService().getOwnerDetails(
        email: widget.email,
      );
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

      _profileUrl = data["Photo"] ?? data["photo"] ?? "";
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
      return states.firstWhere(
        (s) => s.toLowerCase().trim() == apiState.toLowerCase().trim(),
      );
    } catch (_) {
      return null;
    }
  }

  String? _matchCity(String? apiCity) {
    if (apiCity == null || apiCity.isEmpty) return null;
    try {
      return cities.firstWhere(
        (c) => c.toLowerCase().trim() == apiCity.toLowerCase().trim(),
      );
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
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 70, // initial control
        maxWidth: 1024,
      );

      if (picked == null) return;

      File file = File(picked.path);

      int originalSize = await file.length();
      print(
        "Original size: ${(originalSize / 1024 / 1024).toStringAsFixed(2)} MB",
      );

      /// 🔥 ALWAYS COMPRESS (IMPORTANT CHANGE)
      final dir = await getTemporaryDirectory();
      final targetPath =
          "${dir.path}/${DateTime.now().millisecondsSinceEpoch}.jpg";

      final compressedFile = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        targetPath,
        quality: 60,
        format: CompressFormat.jpeg, // 🔥 FIX FOR CAMERA FILES
      );

      if (compressedFile == null) {
        Fluttertoast.showToast(msg: "Image compression failed");
        return;
      }

      file = File(compressedFile.path);

      int compressedSize = await file.length();
      print(
        "Compressed size: ${(compressedSize / 1024 / 1024).toStringAsFixed(2)} MB",
      );

      /// ❌ FINAL SAFETY CHECK
      if (compressedSize > 3 * 1024 * 1024) {
        Fluttertoast.showToast(msg: "Image too large even after compression");
        return;
      }

      /// ✅ SAVE IMAGE
      setState(() {
        _newImage = file;
      });
    } catch (e) {
      debugPrint("Image error: $e");
      Fluttertoast.showToast(msg: "Failed to load image");
    }
  }

  Future<String> _imageToHex(File image) async {
    try {
      final dir = await getTemporaryDirectory();

      final targetPath =
          "${dir.path}/hex_${DateTime.now().millisecondsSinceEpoch}.jpg";

      final compressedFile = await FlutterImageCompress.compressAndGetFile(
        image.absolute.path,
        targetPath,

        format: CompressFormat.jpeg,

        quality: 25,

        minWidth: 720,
        minHeight: 720,
      );

      final finalFile = compressedFile != null
          ? File(compressedFile.path)
          : image;

      final bytes = await finalFile.readAsBytes();

      final StringBuffer buffer = StringBuffer();

      for (final b in bytes) {
        buffer.write(b.toRadixString(16).padLeft(2, '0'));
      }

      return buffer.toString();
    } catch (e) {
      debugPrint("HEX conversion error: $e");
      rethrow;
    }
  }

  Future<String> _networkImageToHex(String imageUrl) async {
    try {
      final response = await Dio().get(
        imageUrl,
        options: Options(responseType: ResponseType.bytes),
      );

      final Uint8List bytes = Uint8List.fromList(response.data);

      final StringBuffer buffer = StringBuffer();

      for (final b in bytes) {
        buffer.write(b.toRadixString(16).padLeft(2, '0'));
      }

      return buffer.toString();
    } catch (e) {
      debugPrint("Network HEX error: $e");
      return "";
    }
  }

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedState == null || _selectedCity == null) {
      Fluttertoast.showToast(msg: "Select state and city");
      return;
    }
    final devicetoken = await FirebaseMessaging.instance.getToken();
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
        Photo: _newImage != null
            ? await _imageToHex(_newImage!)
            : (_profileUrl.trim().isNotEmpty
                  ? await _networkImageToHex(_profileUrl)
                  : ""),
        devicetoken: devicetoken.toString(),
      );
      Fluttertoast.showToast(msg: "Profile updated successfully!");

      /// 🔥 CLEAR OLD IMAGE CACHE
      if (_profileUrl.trim().isNotEmpty) {
        await CachedNetworkImage.evictFromCache(_profileUrl);
      }

      /// 🔥 RELOAD PROFILE API
      await _loadProfile();

      setState(() {
        _isEditing = false;
      });

      /// 🔥 RETURN SUCCESS
      Navigator.pop(context, {"updated": true});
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
    final cardColor = isDark
        ? Colors.white.withOpacity(0.05)
        : Colors.white.withOpacity(0.4);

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
              : SingleChildScrollView(
                  // Changed to SingleChildScrollView for auto-shrink
                  padding: const EdgeInsets.only(bottom: 30),
                  child: Column(
                    children: [
                      // --- Custom App Bar ---
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8.0,
                          vertical: 10,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: Icon(
                                Icons.arrow_back_ios_new,
                                color: primaryText,
                                size: 20,
                              ),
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
                                  _isEditing
                                      ? Icons.check_circle
                                      : Icons.edit_note,
                                  key: ValueKey(_isEditing),
                                  color: _isEditing
                                      ? Colors.greenAccent
                                      : primaryText,
                                  size: 28,
                                ),
                              ),
                              onPressed: () =>
                                  setState(() => _isEditing = !_isEditing),
                            ),
                          ],
                        ),
                      ),

                      // --- Profile Image ---
                      const SizedBox(height: 10),
                      _buildProfileImage(_isEditing, _gender, primaryText),
                      const SizedBox(height: 10),
                      Text(
                        widget.email,
                        style: TextStyle(
                          color: primaryText.withOpacity(0.7),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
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
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.2),
                                ),
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  // This collapses the glass
                                  children: [
                                    _buildField(
                                      "Full Name",
                                      nameCtrl,
                                      Icons.person_outline,
                                      primaryText,
                                    ),
                                    _buildField(
                                      "Mobile Number",
                                      phoneCtrl,
                                      Icons.phone_android,
                                      primaryText,
                                      keyboard: TextInputType.phone,
                                    ),

                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildGenderDropdown(
                                            primaryText,
                                          ),
                                        ),
                                        const SizedBox(width: 15),
                                        Expanded(
                                          child: _buildZipField(primaryText),
                                        ),
                                      ],
                                    ),

                                    _buildStateDropdown(primaryText),
                                    _buildCityDropdown(primaryText),
                                    _buildField(
                                      "Address",
                                      addressCtrl,
                                      Icons.location_on_outlined,
                                      primaryText,
                                      maxLines: 2,
                                    ),

                                    // SAVE BUTTON - Only takes space when visible
                                    if (_isEditing) ...[
                                      const SizedBox(height: 20),
                                      SizedBox(
                                        width: double.infinity,
                                        height: 55,
                                        child: ElevatedButton(
                                          onPressed: _updating
                                              ? null
                                              : _updateProfile,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: isDark
                                                ? const Color(0xFF60A5FA)
                                                : const Color(0xFF1A237E),
                                            elevation: 5,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                            ),
                                          ),
                                          child: _updating
                                              ? const CupertinoActivityIndicator(
                                                  color: Colors.white,
                                                )
                                              : const Text(
                                                  "SAVE CHANGES",
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 16,
                                                  ),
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

  Widget _buildField(
    String label,
    TextEditingController ctrl,
    IconData icon,
    Color textColor, {
    TextInputType keyboard = TextInputType.text,
    int maxLines = 1,
  }) {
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
          labelStyle: TextStyle(
            color: textColor.withOpacity(0.7),
            fontSize: 14,
          ),
          filled: true,
          fillColor: Colors.white.withOpacity(0.1),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: textColor.withOpacity(0.1)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: textColor.withOpacity(0.3)),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
        ),
        validator: (v) => v == null || v.isEmpty ? "Required" : null,
      ),
    );
  }

  Widget _buildZipField(Color textColor) {
    return _buildField(
      "Zip Code",
      zipCtrl,
      Icons.pin_drop_outlined,
      textColor,
      keyboard: TextInputType.number,
    );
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
        onChanged: !_isEditing
            ? null
            : (v) async {
                setState(() {
                  _selectedState = v;
                  _selectedCity = null;
                });
                await _loadCities(v!);
              },
        items: states
            .map(
              (s) => DropdownMenuItem(
                value: s,
                child: Text(s, overflow: TextOverflow.ellipsis),
              ),
            )
            .toList(),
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
        onChanged: !_isEditing
            ? null
            : (v) => setState(() => _selectedCity = v),
        items: cities
            .map(
              (c) => DropdownMenuItem(
                value: c,
                child: Text(c, overflow: TextOverflow.ellipsis),
              ),
            )
            .toList(),
        style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
        decoration: _dropdownDecoration("City", Icons.location_city, textColor),
      ),
    );
  }

  InputDecoration _dropdownDecoration(
    String label,
    IconData icon,
    Color textColor,
  ) {
    return InputDecoration(
      prefixIcon: Icon(icon, color: textColor.withOpacity(0.6), size: 20),
      labelText: label,
      labelStyle: TextStyle(color: textColor.withOpacity(0.7), fontSize: 14),
      filled: true,
      fillColor: Colors.white.withOpacity(0.1),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: textColor.withOpacity(0.1)),
      ),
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
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: CircleAvatar(
            radius: 65,
            backgroundColor: Colors.grey.shade200,
            child: ClipOval(
              child: _newImage != null
                  ? Image.file(
                      _newImage!,
                      width: 130,
                      height: 130,
                      fit: BoxFit.cover,
                    )
                  : _profileUrl.trim().isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: _profileUrl,
                      width: 130,
                      height: 130,
                      fit: BoxFit.cover,

                      placeholder: (_, __) => const Center(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),

                      errorWidget: (_, __, ___) {
                        return Image.asset("assets/img.png", fit: BoxFit.cover);
                      },
                    )
                  : Image.asset("assets/img.png", fit: BoxFit.cover),
            ),
          ),
        ),
        if (editing)
          GestureDetector(
            onTap: _pickImage,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Colors.blueAccent,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.camera_alt,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
      ],
    );
  }
}
