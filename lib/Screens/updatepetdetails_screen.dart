import 'dart:typed_data';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../api/pet_breed_service.dart';
import '../api/pet_species_service.dart';
import '../api/petdetails_update_service.dart';

import '../theme_notifier.dart';

class UpdatePetDetailsPage extends StatefulWidget {
  final Map<String, dynamic> petData;

  const UpdatePetDetailsPage({required this.petData});

  @override
  _UpdatePetDetailsPageState createState() => _UpdatePetDetailsPageState();
}

class _UpdatePetDetailsPageState extends State<UpdatePetDetailsPage> {
  bool isEditing = false;

  final _formKey = GlobalKey<FormState>();

  Uint8List? currentImageBytes;
  File? newImageFile;
  late String finalPhotoHex;

  List<Map<String, dynamic>> speciesList = [];
  List<Map<String, dynamic>> breedListAPI = [];

  final TextEditingController nameCtrl = TextEditingController();
  final TextEditingController genderCtrl = TextEditingController();
  final TextEditingController dobCtrl = TextEditingController();
  final TextEditingController colorCtrl = TextEditingController();

  final TextEditingController weightCtrl = TextEditingController();


  String? selectedSpecies;
  String? selectedBreed;

  bool isSpeciesLoading = true;
  bool isBreedLoading = false;

  @override
  void initState() {
    super.initState();
    _fillInitialData();
  }

  // ---------------- INITIAL DATA ----------------
  Future<void> _fillInitialData() async {
    finalPhotoHex = widget.petData["Photo"] ?? "";

    nameCtrl.text =
        (widget.petData["PetName"] ?? "").toString().toUpperCase();
    genderCtrl.text =
        (widget.petData["Gender"] ?? "").toString().toUpperCase();
    dobCtrl.text = widget.petData["DateOfBirth"] ?? "";
    colorCtrl.text =
        (widget.petData["Color"] ?? "").toString().toUpperCase();

    weightCtrl.text = widget.petData["Weight"]?.toString() ?? "";

    _convertHexToBytes();

    await loadSpecies();

    final speciesMatch = speciesList.firstWhere(
          (s) =>
      s["SpeciesName"].toString().toLowerCase() ==
          widget.petData["SpeciesName"].toString().toLowerCase(),
      orElse: () => {},
    );

    if (speciesMatch.isNotEmpty) {
      selectedSpecies = speciesMatch["SpeciesID"].toString();
      await loadBreeds(selectedSpecies!);
    }

    final breedMatch = breedListAPI.firstWhere(
          (b) =>
      b["BreedName"].toString().toLowerCase() ==
          widget.petData["BreedName"].toString().toLowerCase(),
      orElse: () => {},
    );

    if (breedMatch.isNotEmpty) {
      selectedBreed = breedMatch["BreedID"].toString();
    }

    setState(() {});
  }
  Future<void> _pickNewImage() async {
    if (!isEditing) return;

    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    File file = File(picked.path);

    final compressed = await FlutterImageCompress.compressWithFile(
      file.path,
      quality: 60,
      minWidth: 600,
      minHeight: 600,
    );

    if (compressed != null) {
      file = await File("${file.path}_compressed.jpg")
          .writeAsBytes(compressed);
    }

    newImageFile = file;

    final bytes = await newImageFile!.readAsBytes();
    finalPhotoHex =
        bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

    setState(() {});
  }


  Future<void> loadSpecies() async {
    speciesList = await SpeciesService().getSpeciesList();
    setState(() => isSpeciesLoading = false);
  }

  Future<void> loadBreeds(String speciesId) async {
    setState(() => isBreedLoading = true);
    breedListAPI = await BreedService().getBreeds(speciesId);
    setState(() => isBreedLoading = false);
  }

  void _convertHexToBytes() {
    try {
      final hex = widget.petData["Photo"] ?? "";
      if (hex.isEmpty) return;

      currentImageBytes = Uint8List.fromList([
        for (int i = 0; i < hex.length; i += 2)
          int.parse(hex.substring(i, i + 2), radix: 16),
      ]);
    } catch (_) {}
  }

  // ---------------- DOB PICKER ----------------
  Future<void> _pickDob() async {
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      initialDate: DateTime.now(),
    );

    if (picked != null) {
      dobCtrl.text =
      "${picked.day.toString().padLeft(2, '0')}/"
          "${picked.month.toString().padLeft(2, '0')}/"
          "${picked.year}";
    }
  }

  // ---------------- UPDATE ----------------
  Future<void> updatePet() async {
    if (!_formKey.currentState!.validate()) return;

    final response = await PetdetailsUpdate().updatepetdetails(
      petid: widget.petData["PetID"],
      ownerid: widget.petData["OwnerID"],
      petname: nameCtrl.text.trim().toUpperCase(),
      speciesID: int.parse(selectedSpecies!),
      breedID: int.parse(selectedBreed!),
      gender: genderCtrl.text.trim().toUpperCase(),
      dob: dobCtrl.text.trim(),
      color: colorCtrl.text.trim().toUpperCase(),
      photo: finalPhotoHex,
      microchip: "",
      microchipdate: "",
      doctorID: 0,
      status: "Y",
      flag: "U",
      weight: double.parse(weightCtrl.text),
    );

    if (response["OutPutResult"].toLowerCase().contains("success")) {
      Fluttertoast.showToast(msg: "UPDATED SUCCESSFULLY");
      Navigator.pop(context, true);
    }
  }

  // ---------------- INPUT DECORATION ----------------
  InputDecoration _decor(String label, bool isDark) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        fontWeight: FontWeight.w600,
        color: isDark ? Colors.white70 : Colors.blueGrey.shade700,
        letterSpacing: 1,
      ),
      filled: true,
      fillColor:
      isDark ? const Color(0xFF1F2937) : Colors.white,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark ? Colors.white24 : Colors.blueGrey.shade200,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Colors.blueAccent,
          width: 1.8,
        ),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    );
  }

  Widget _textField({
    required String label,
    required TextEditingController ctrl,
    bool enabled = false,
    VoidCallback? onTap,
  }) {
    final isDark = Provider.of<ThemeNotifier>(context).isDark;
    final isWeight = label.toLowerCase().contains("weight");

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextFormField(
        controller: ctrl,
        enabled: enabled,
        readOnly: onTap != null,
        onTap: onTap,
        keyboardType: isWeight
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        validator: (v) {
          if (v == null || v.isEmpty) return "ENTER $label";
          if (isWeight && double.tryParse(v) == null) {
            return "ENTER VALID WEIGHT";
          }
          return null;
        },
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: isDark ? Colors.white : Colors.black87,
          letterSpacing: 1,
        ),
        decoration: _decor(label, isDark).copyWith(
          suffixText: isWeight ? "kg" : null,
          suffixIcon: onTap != null
              ? Icon(Icons.calendar_today,
              color: isDark ? Colors.white70 : Colors.blueGrey)
              : null,
        ),
      ),
    );
  }


  Widget _dropdown({
    required String label,
    required String? value,
    required List<Map<String, dynamic>> list,
    required bool enabled,
    required Function(String?) onChanged,
    required String nameKey,
    required String idKey,
  }) {
    final isDark = Provider.of<ThemeNotifier>(context).isDark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: DropdownButtonFormField<String>(
        value: value,
        onChanged: enabled ? onChanged : null,
        validator: (v) => v == null ? "SELECT $label" : null,
        items: list
            .map((e) => DropdownMenuItem(
          value: e[idKey].toString(),
          child: Text(
            e[nameKey].toString().toUpperCase(),
          ),
        ))
            .toList(),
        dropdownColor:
        isDark ? const Color(0xFF1F2937) : Colors.white,
        style: TextStyle(
          color: isDark ? Colors.white : Colors.black87,
          fontWeight: FontWeight.w600,
          letterSpacing: 1,
        ),
        decoration: _decor(label, isDark),
      ),
    );
  }

  // ---------------- BUILD ----------------
  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeNotifier>(context).isDark;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text("UPDATE PET DETAILS"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(isEditing ? Icons.lock_open : Icons.edit),
            onPressed: () => setState(() => isEditing = !isEditing),
          )
        ],
      ),

      // ✅ FULL-SCREEN GRADIENT CONTAINER
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [Color(0xFF0F1724), Color(0xFF122231)]
                : [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),

        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 120, 20, 40),
          child: Container(
            padding: const EdgeInsets.all(26),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withOpacity(.10)
                  : Colors.white.withOpacity(.35),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isDark ? .6 : .08),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),

            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  // 🔥 IMAGE (FIXED & VISIBLE)
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 85,
                        backgroundImage: newImageFile != null
                            ? FileImage(newImageFile!)
                            : (currentImageBytes != null
                            ? MemoryImage(currentImageBytes!)
                            : const AssetImage("assets/pet_placeholder.png"))
                        as ImageProvider,
                      ),

                      if (isEditing)
                        GestureDetector(
                          onTap: _pickNewImage,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.blueAccent,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(
                              Icons.camera_alt,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                    ],
                  ),


                  const SizedBox(height: 30),

                  _textField(
                      label: "PET NAME",
                      ctrl: nameCtrl,
                      enabled: isEditing),

                  _dropdown(
                    label: "SPECIES",
                    value: selectedSpecies,
                    list: speciesList,
                    enabled: isEditing,
                    onChanged: (v) async {
                      selectedSpecies = v;
                      selectedBreed = null;
                      await loadBreeds(v!);
                      setState(() {});
                    },
                    nameKey: "SpeciesName",
                    idKey: "SpeciesID",
                  ),

                  _dropdown(
                    label: "BREED",
                    value: selectedBreed,
                    list: breedListAPI,
                    enabled: isEditing,
                    onChanged: (v) =>
                        setState(() => selectedBreed = v),
                    nameKey: "BreedName",
                    idKey: "BreedID",
                  ),

                  _textField(
                      label: "GENDER",
                      ctrl: genderCtrl,
                      enabled: isEditing),

                  _textField(
                    label: "DATE OF BIRTH",
                    ctrl: dobCtrl,
                    enabled: false,
                    onTap: isEditing ? _pickDob : null,
                  ),

                  _textField(
                      label: "COLOR",
                      ctrl: colorCtrl,
                      enabled: isEditing),

                  _textField(
                    label: "WEIGHT (KG)",
                    ctrl: weightCtrl,
                    enabled: isEditing,
                  ),


                  if (isEditing) const SizedBox(height: 20),

                  if (isEditing)
                    ElevatedButton(
                      onPressed: updatePet,
                      child: const Text("UPDATE CHANGES"),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
