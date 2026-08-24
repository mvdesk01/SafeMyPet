import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:pet_alert/firebase_analytics_service.dart';
import 'package:provider/provider.dart';

import '../api/app_logger.dart';
import '../api/pet_registration_service.dart';
import '../api/pet_breed_service.dart';
import '../api/pet_species_service.dart';
import '../session_manager.dart';
import '../theme_notifier.dart';

class PetRegistrationPage extends StatefulWidget {

  const PetRegistrationPage({super.key});

  @override
  State<PetRegistrationPage> createState() => _PetRegistrationPageState();
}

class _PetRegistrationPageState extends State<PetRegistrationPage> {
  final _formKey = GlobalKey<FormState>();

  File? _petImage;

  int? _ownerId;
  bool _isOwnerLoading = true;


  List<Map<String, dynamic>> speciesList = [];
  List<Map<String, dynamic>> breedListAPI = [];

  bool isSpeciesLoading = true;
  bool isBreedLoading = false;
  bool _isSubmitting = false;

  final petNameController = TextEditingController();
  final dobController = TextEditingController();
  final colorController = TextEditingController();
  final genderController = TextEditingController();

  String? selectedSpecies;
  String? selectedBreed;

  final weightController = TextEditingController();


  @override
  void initState() {
    super.initState();
    _loadOwnerId();
    loadSpecies();
  }

  @override
  void dispose() {
    petNameController.dispose();
    dobController.dispose();
    colorController.dispose();
    genderController.dispose();
    weightController.dispose();

    super.dispose();
  }


  Future<void> _loadOwnerId() async {
    try {
      final ownerIdStr = await SessionManager.getOwnerId();
      final id = int.tryParse(ownerIdStr ?? "");

      if (!mounted) return;

      if (id == null || id <= 0) {
        Fluttertoast.showToast(msg: "Owner not ready. Please wait.");
        setState(() => _isOwnerLoading = false);
        return;
      }

      setState(() {
        _ownerId = id;
        _isOwnerLoading = false;
      });
    } catch (e) {
      logger.e("Failed to load owner ID", error: e);
      if (mounted) setState(() => _isOwnerLoading = false);
    }
  }


  // -------------------------------------------------
  // LOAD DATA
  // -------------------------------------------------
  Future<void> loadSpecies() async {
    try {
      speciesList = await SpeciesService().getSpeciesList();
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to load species");
    } finally {
      setState(() => isSpeciesLoading = false);
    }
  }

  Future<void> loadBreeds(String speciesId) async {
    try {
      setState(() => isBreedLoading = true);
      breedListAPI = await BreedService().getBreeds(speciesId);
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to load breeds");
    } finally {
      setState(() => isBreedLoading = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 900,
        maxHeight: 900,
      );

      if (picked == null) return;//

      File file = File(picked.path);

      const int maxSizeInBytes = 250 * 1024;
      int quality = 50;

      Uint8List? compressedBytes =
      await FlutterImageCompress.compressWithFile(
        file.absolute.path,
        quality: quality,
        format: CompressFormat.jpeg, // 🔥 important
      );

      if (compressedBytes == null) {
        Fluttertoast.showToast(msg: "Image processing failed");
        return;
      }

      // 🔥 If still large, compress again from memory
      while (compressedBytes!.length > maxSizeInBytes && quality > 20) {
        quality -= 10;

        compressedBytes =
        await FlutterImageCompress.compressWithList(
          compressedBytes,
          quality: quality,
        );
      }

      if (compressedBytes.length > maxSizeInBytes) {
        Fluttertoast.showToast(
            msg: "Image too large. Please choose smaller image.");
        return;
      }

      final compressedFile = await File(
        "${file.path}_compressed.jpg",
      ).writeAsBytes(compressedBytes);

      setState(() {
        _petImage = compressedFile;
      });

      logger.i("Image optimized successfully: ${compressedBytes.length}");
    } catch (e) {
      logger.e("Image error", error: e);
      Fluttertoast.showToast(msg: "Image error. Try another photo.");
    }
  }


  Future<void> _openCamera() async {
    final status = await Permission.camera.request();

    if (!status.isGranted) {
      Fluttertoast.showToast(msg: "Camera permission denied");
      return;
    }

    _pickImage(ImageSource.camera);
  }

  Future<String> _imageToHex(File image) async {
    final bytes = await image.readAsBytes();
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  // -------------------------------------------------
  // REGISTER PET
  // -------------------------------------------------
  Future<void> registerPet() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_petImage == null) {
      Fluttertoast.showToast(msg: "Please select pet image");
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final photoHex = await _imageToHex(_petImage!);

      final species = speciesList.firstWhere(
            (e) => e["SpeciesName"] == selectedSpecies,
      );
      final breed = breedListAPI.firstWhere(
            (e) => e["BreedName"] == selectedBreed,
      );

      final resp = await PetRegistration().registerpet(
        petid: 0,
        ownerid: _ownerId!,
        petname: petNameController.text.trim(),
        speciesID: int.parse(species["SpeciesID"].toString()),
        breedID: int.parse(breed["BreedID"].toString()),
        gender: genderController.text.trim(),
        dob: dobController.text.trim(),
        color: colorController.text.trim(),
        photo: photoHex,
        microchip: "",
        microchipdate: "",
        doctorID: 0,
        status: "Y",
        flag: "I",
        weight: double.parse(weightController.text.trim()),  // ✅ added
      );


      final out = (resp['OutPutResult'] ?? '').toString().toLowerCase();
      if (out.contains("success")) {
        Fluttertoast.showToast(msg: "Pet registered successfully");
        // sent add pet event to firebase analytics
        await AnalyticsService.logAddPet(petType: species["SpeciesID"].toString(), breed: breed["BreedID"].toString());
        Navigator.pop(context, true);
      } else {
        Fluttertoast.showToast(msg: out);
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error: $e");
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _pickDOB(BuildContext context) async {
    final isDark = Provider.of<ThemeNotifier>(context, listen: false).isDark;
    final DateTime now = DateTime.now();

    final DateTime? picked = await showDatePicker(
      context: context,

      // ✅ TODAY WILL BE SELECTED BY DEFAULT
      initialDate: now,

      firstDate: DateTime(1990),
      lastDate: now,

      builder: (context, child) {
        return Theme(
          data: isDark
              ? ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Colors.blue,      // header + selected date
              onPrimary: Colors.white,   // header text
              onSurface: Colors.white,   // calendar text
            ),
            dialogBackgroundColor: const Color(0xFF1A1F2B),
          )
              : ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: Colors.blue,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
            dialogBackgroundColor: Colors.white,
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        dobController.text =
        "${picked.day.toString().padLeft(2, '0')}/"
            "${picked.month.toString().padLeft(2, '0')}/"
            "${picked.year}";
      });
    }
  }

  Future<bool> _checkPermission(ImageSource source) async {
    Permission permission;

    if (source == ImageSource.camera) {
      permission = Permission.camera;
    } else {
      permission = Permission.photos; // iOS
      if (Platform.isAndroid) {
        permission = Permission.storage; // Android
      }
    }

    final status = await permission.status;

    if (status.isGranted) {
      return true;
    }

    final result = await permission.request();

    if (result.isGranted) {
      return true;
    }

    if (result.isPermanentlyDenied) {
      openAppSettings();
    }

    return false;
  }

  void _showImageSourceOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text("Open Camera"),
                onTap: () {
                  Navigator.pop(context);
                  _openCamera(); // permission handled here
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text("Open Gallery"),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery); // no permission
                },
              ),
            ],
          ),
        );
      },
    );
  }
  // -------------------------------------------------
  // UI
  // -------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeNotifier>(context).isDark;

    final backgroundGradient = isDark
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

    final cardColor = isDark
        ? Colors.white.withOpacity(.06)
        : Colors.white.withOpacity(.95);
    final panelColor = isDark ? Colors.white.withOpacity(.08) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.black12;
    final focusColor = isDark ? Colors.blue.shade300 : Colors.blue.shade700;
    final textColor = isDark ? Colors.white : Colors.blue.shade900;
    final iconColor = isDark ? Colors.blue.shade200 : Colors.blueAccent;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          "Register Your Pet",
          style: TextStyle(color: textColor, fontWeight: FontWeight.w600,fontSize: 25),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
        centerTitle: true,
      ),
      body: Container(
        decoration: BoxDecoration(gradient: backgroundGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const SizedBox(height: 20),

                const SizedBox(height: 10),

                // TweenAnimationBuilder<double>(
                //   tween: Tween(begin: 0.9, end: 1.05),
                //   duration: const Duration(seconds: 2),
                //   curve: Curves.easeInOut,
                //   builder: (context, value, child) {
                //     return Transform.scale(
                //       scale: value,
                //       child: const Icon(
                //         Icons.pets,
                //         size: 42,
                //         color: Colors.white70,
                //       ),
                //     );
                //   },
                // ),

                const SizedBox(height: 10),


                // IMAGE PICKER
                // Stack(
                //   alignment: Alignment.bottomRight,
                //   children: [
                //     CircleAvatar(
                //       radius: 70,
                //       backgroundColor: Colors.white,
                //       backgroundImage: _petImage != null
                //           ? FileImage(_petImage!)
                //           : null,
                //       child: _petImage == null
                //           ? Icon(Icons.pets, size: 48, color: Colors.grey)
                //           : null,
                //     ),
                //     GestureDetector(
                //       onTap: pickImage,
                //       child: Container(
                //         padding: const EdgeInsets.all(6),
                //         decoration: BoxDecoration(
                //           color: iconColor,
                //           shape: BoxShape.circle,
                //           border: Border.all(color: Colors.white, width: 2),
                //         ),
                //         child: const Icon(
                //           Icons.camera_alt,
                //           color: Colors.white,
                //         ),
                //       ),
                //     ),
                //   ],
                // ),
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    Container(
                      height: 140,
                      width: 150,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: isDark
                              ? [Colors.white.withOpacity(.15), Colors.white.withOpacity(.05)]
                              : [Colors.white.withOpacity(.9), Colors.white.withOpacity(.7)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(.25),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: _petImage != null
                            ? Image.file(_petImage!, fit: BoxFit.cover)
                            : Icon(Icons.pets, size: 50, color: iconColor),
                      ),
                    ),
                    GestureDetector(
                      onTap: _showImageSourceOptions,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF3AA0FF), Color(0xFF0077FF)],
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                Text(
                  "Pet Details",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 20),
                // FORM CARD
                Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: LinearGradient(
                        colors: isDark
                            ? [
                          Colors.white.withOpacity(.08),
                          Colors.white.withOpacity(.03),
                        ]
                            : [
                          Colors.white.withOpacity(.85),
                          Colors.white.withOpacity(.65),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withOpacity(.2),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(.25),
                          blurRadius: 25,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        _field(
                          petNameController,
                          "Pet Name",
                          Icons.pets,
                          panelColor,
                          textColor,
                          iconColor,
                          borderColor,
                          focusColor,
                        ),
                        const SizedBox(height: 15),

                        isSpeciesLoading
                            ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )

                            : _dropdown(
                          "Species",
                          selectedSpecies,
                          speciesList
                              .map((e) => e["SpeciesName"].toString())
                              .toList(),
                              (v) {
                            setState(() {
                              selectedSpecies = v;
                              selectedBreed = null;
                            });
                            final s = speciesList.firstWhere(
                                  (e) => e["SpeciesName"] == v,
                            );
                            loadBreeds(s["SpeciesID"].toString());
                          },
                          panelColor,
                          textColor,
                          iconColor,
                          borderColor,
                          focusColor,
                          isDark,
                        ),

                        const SizedBox(height: 15),

                        isBreedLoading
                            ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                            : _dropdown(
                          "Breed",
                          selectedBreed,
                          breedListAPI
                              .map((e) => e["BreedName"].toString())
                              .toList(),
                              (v) => setState(() => selectedBreed = v),
                          panelColor,
                          textColor,
                          iconColor,
                          borderColor,
                          focusColor,
                          isDark,
                        ),

                        const SizedBox(height: 15),

                        _dropdown(
                          "Gender",
                          genderController.text.isEmpty
                              ? null
                              : genderController.text,
                          const ["Male", "Female"],
                              (v) =>
                              setState(() => genderController.text = v ?? ""),
                          panelColor,
                          textColor,
                          iconColor,
                          borderColor,
                          focusColor,
                          isDark,
                        ),

                        const SizedBox(height: 15),

                        GestureDetector(
                          onTap: () => _pickDOB(context),
                          child: AbsorbPointer(
                            child: _field(
                              dobController,
                              "Date of Birth",
                              Icons.cake,
                              panelColor,
                              textColor,
                              iconColor,
                              borderColor,
                              focusColor,
                              hint: "DD/MM/YYYY",
                            ),
                          ),
                        ),

                        const SizedBox(height: 15),


                        _field(
                          weightController,
                          "Weight (kg)",
                          Icons.monitor_weight,
                          panelColor,
                          textColor,
                          iconColor,
                          borderColor,
                          focusColor,
                          hint: "Enter weight in kg",
                          isNumber: true,
                        ),
                        const SizedBox(height: 15),

                        _field(
                          colorController,
                          "Color",
                          Icons.color_lens,
                          panelColor,
                          textColor,
                          iconColor,
                          borderColor,
                          focusColor,
                        ),

                        const SizedBox(height: 25),

                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: (_isSubmitting || _isOwnerLoading || _ownerId == null)
                                ? null
                                : registerPet,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                            ).copyWith(
                              backgroundColor: MaterialStateProperty.all(
                                isDark ? const Color(0xFF3AA0FF) : const Color(0xFF0077FF),
                              ),
                            ),
                            // style: ElevatedButton.styleFrom(
                            //   padding: const EdgeInsets.symmetric(vertical: 15),
                            //   backgroundColor: isDark
                            //       ? Colors.blue.shade600
                            //       : Colors.blue,
                            //   shape: RoundedRectangleBorder(
                            //     borderRadius: BorderRadius.circular(14),
                            //   ),
                            // ),
                            child: _isSubmitting
                                ?  const SizedBox(
                              height: 18,
                              width: 18,
                              child:
                              CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                                : const Text(
                              "Register Pet",
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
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

  // -------------------------------------------------
  // HELPERS
  // -------------------------------------------------
  Widget _field(
      TextEditingController c,
      String label,
      IconData icon,
      Color fill,
      Color text,
      Color iconColor,
      Color border,
      Color focus, {
        String? hint,
        bool isNumber = false,
      }) {
    return TextFormField(
      controller: c,
      keyboardType:
      isNumber ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
      validator: (v) {
        if (v == null || v.isEmpty) return "Required";
        if (isNumber) {
          if (double.tryParse(v) == null) return "Enter valid number";
        }
        return null;
      },
      style: TextStyle(color: text),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: iconColor),
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: fill,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: focus, width: 1.5),
        ),
      ),
    );
  }


  Widget _dropdown(
      String label,
      String? value,
      List<String> items,
      Function(String?) onChanged,
      Color fill,
      Color text,
      Color iconColor,
      Color border,
      Color focus,
      bool isDark,
      ) {
    return DropdownButtonFormField<String>(
      value: value,
      onChanged: onChanged,
      validator: (v) => v == null ? "Select $label" : null,
      decoration: InputDecoration(
        prefixIcon: Icon(Icons.list, color: iconColor),
        labelText: label,
        filled: true,
        fillColor: fill,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: focus, width: 1.5),
        ),
      ),
      dropdownColor: isDark ? const Color(0xFF1A1F2B) : Colors.white,
      style: TextStyle(color: text),
      items: items
          .map(
            (e) => DropdownMenuItem(
          value: e,
          child: Text(e, style: TextStyle(color: text)),
        ),
      )
          .toList(),
    );
  }
}
