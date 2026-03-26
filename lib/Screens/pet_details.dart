import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../api/PetMedicalService.dart';
import '../api/app_logger.dart';
import '../api/doctor_list_service.dart';
import '../api/insurance_display_service.dart';
import '../api/insurancelist_display_service.dart';
import '../api/insurane_register_service.dart';
import '../api/pet_breed_service.dart';
import '../api/pet_registration_service.dart';
import '../api/pet_species_service.dart';
import '../api/petdetails_update_service.dart';
import '../api/petvaccination_service.dart';
import '../api/vaccination_info_service.dart';
import '../service/pdf_viwer.dart';
import '../theme_notifier.dart';
import 'main_navigator.dart';

class MedicalHistoryCache {
  static final Map<int, List<Map<String, dynamic>>> _cache = {};



  static List<Map<String, dynamic>>? get(int petId) => _cache[petId];

  static void set(int petId, List<Map<String, dynamic>> data) {
    _cache[petId] = data;
  }

  static void clear(int petId) => _cache.remove(petId);

  // ✅ ADD THIS
  static void clearAll() => _cache.clear();
}

class InsuranceHistoryCache {
  static final Map<int, List<Map<String, dynamic>>> _cache = {};

  static List<Map<String, dynamic>>? get(int petId) => _cache[petId];

  static void set(int petId, List<Map<String, dynamic>> data) {
    _cache[petId] = data;
  }

  static void clear(int petId) => _cache.remove(petId);

  // ✅ ADD THIS
  static void clearAll() => _cache.clear();
}

class PetDetailsPage extends StatefulWidget {
  final Map<String, dynamic> pet;

  const PetDetailsPage({super.key, required this.pet});

  @override
  State<PetDetailsPage> createState() => _PetDetailsPageState();
}

class _PetDetailsPageState extends State<PetDetailsPage> {
  bool isEditing = false;
  bool _isUpdatingPet = false;
  bool _isDeactivatingPet = false;

  final _formKey = GlobalKey<FormState>();

  // ---------------- CONTROLLERS ----------------
  final nameCtrl = TextEditingController();
  final genderCtrl = TextEditingController();
  final dobCtrl = TextEditingController();
  final colorCtrl = TextEditingController();

  final microchipCtrl = TextEditingController();
  final microchipDateCtrl = TextEditingController();

  final vaccNameCtrl = TextEditingController();
  final vaccDateCtrl = TextEditingController();
  final vaccExpiryCtrl = TextEditingController();

  final diagnosisCtrl = TextEditingController();

  final weightCtrl = TextEditingController();


  bool _showAddInsuranceForm = false;

  // ---------------- DROPDOWNS ----------------
  List<Map<String, dynamic>> speciesList = [];
  List<Map<String, dynamic>> breedList = [];
  List<Map<String, dynamic>> insuranceList = [];

  String? selectedSpecies;
  String? selectedBreed;
  String? selectedinsurance;

  // ---------------- MEDIA ----------------
  Uint8List? petPhoto;
  File? pickedImage;

  bool hasExistingPdf = false;
  String? existingPdfName;

  bool get canEdit => isEditing;

  List<Map<String, dynamic>> vaccinationHistory = [];
  bool _loadingVaccinations = true;

  // ---------------- INSURANCE ----------------
  bool _insuranceExpanded = false;
  bool _loadingInsurance = false;

  List<Map<String, dynamic>> petInsuranceList = [];
  List<Map<String, dynamic>> insuranceMasterList = [];

  String? selectedInsuranceId;
  final insuranceExpiryCtrl = TextEditingController();

  // ---------------- INSURANCE ----------------

  bool _savingInsurance = false;

  List<Map<String, dynamic>> insuranceHistory = [];

  Uint8List? insurancePdfBytes;
  String? insurancePdfName;

  final medDateCtrl = TextEditingController();
  final medRemarkCtrl = TextEditingController();

  String? _medicalPrescriptionBase64;
  bool _savingMedical = false;

  List<Map<String, dynamic>> medicalHistory = [];
  bool _loadingMedical = true;


  List<Map<String, dynamic>> _doctorList = [];
  int? _selectedDoctorId;
  bool _loadingDoctors = false;


  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  Future<void> _fetchDoctors() async {
    try {
      setState(() => _loadingDoctors = true);
      _doctorList = await DoctorService().getDoctorList();
    } catch (e) {
      debugPrint("Doctor fetch error: $e");
    } finally {
      setState(() => _loadingDoctors = false);
    }
  }


  String getDoctorNameById(int? doctorId) {
    if (doctorId == null) return "N/A";

    try {
      final doc = _doctorList.firstWhere(
            (d) => d["DoctorID"] == doctorId,
      );
      return doc["DoctorName"] ?? "N/A";
    } catch (e) {
      return "N/A";
    }
  }



  // ---------------- INIT ----------------
  Future<void> _loadInitial() async {

    await _fetchDoctors();
    nameCtrl.text = widget.pet["PetName"] ?? "";
    genderCtrl.text = widget.pet["Gender"] ?? "";
    dobCtrl.text = widget.pet["DateOfBirth"] ?? "";
    colorCtrl.text = widget.pet["Color"] ?? "";

    final weightValue = widget.pet["Weight"];

    if (weightValue != null) {
      final parsed = double.tryParse(weightValue.toString());

      if (parsed != null) {
        // remove .0 if integer
        weightCtrl.text =
        parsed % 1 == 0 ? parsed.toInt().toString() : parsed.toString();
      } else {
        weightCtrl.text = "";
      }
    } else {
      weightCtrl.text = "";
    }

    microchipCtrl.text = widget.pet["Microchip"] ?? "";
    microchipDateCtrl.text = widget.pet["MicrochipDate"] ?? "";

    vaccNameCtrl.text = widget.pet["VaccinationName"] ?? "";
    vaccDateCtrl.text = widget.pet["VaccinationDate"] ?? "";
    vaccExpiryCtrl.text = widget.pet["VaccinationExpiryDate"] ?? "";

    hasExistingPdf = (widget.pet["Vaccination"] ?? "").toString().isNotEmpty;
    existingPdfName = hasExistingPdf ? "vaccination_document.pdf" : null;




    if ((widget.pet["Photo"] ?? "").toString().isNotEmpty) {
      petPhoto = _hexToBytes(widget.pet["Photo"]);
    }

    speciesList = await SpeciesService().getSpeciesList();
    //insuranceList = await InsuranceListService().getInsuranceList();

    final sp = speciesList.firstWhere(
          (e) =>
      e["SpeciesName"].toString().toLowerCase() ==
          widget.pet["SpeciesName"].toString().toLowerCase(),
      orElse: () => {},
    );

    if (sp.isNotEmpty) {
      selectedSpecies = sp["SpeciesID"].toString();
      breedList = await BreedService().getBreeds(selectedSpecies!);
    }

    final br = breedList.firstWhere(
          (e) =>
      e["BreedName"].toString().toLowerCase() ==
          widget.pet["BreedName"].toString().toLowerCase(),
      orElse: () => {},
    );

    if (br.isNotEmpty) {
      selectedBreed = br["BreedID"].toString();
    }

    final vaccinations = await PetVaccinationService().getPetVaccinations(
      widget.pet["PetID"],
    );

    vaccinationHistory = vaccinations.map((v) {
      return {
        "VaccinationName": v["VaccinationName"],
        "VaccinationDate": v["VaccinationDate"],
        "VaccinationExpiryDate": v["VaccinationExpiryDate"],
        "VaccinatedBy": v["VaccinationBy"],
        "PdfHex": v["Vaccination"], // may be null
      };
    }).toList();

    _loadingVaccinations = false;

    final cached = MedicalHistoryCache.get(widget.pet["PetID"]);

    if (cached != null) {
      medicalHistory = cached;
      _loadingMedical = false;
    } else {
      medicalHistory = await PetMedicalService().getPetMedicalHistory(
        petId: widget.pet["PetID"],
      );

      MedicalHistoryCache.set(widget.pet["PetID"], medicalHistory);
      _loadingMedical = false;
    }

    for (final m in medicalHistory) {
      final hex = m["Prescription"];
      if (hex != null && hex.toString().isNotEmpty) {
        _getCachedPrescriptionFile(hex); // fire & forget
      }
    }

    setState(() {});
  }

  Future<void> _loadInsuranceData() async {
    setState(() => _loadingInsurance = true);

    final cached = InsuranceHistoryCache.get(widget.pet["PetID"]);

    try {
      insuranceMasterList = await InsuranceService().getInsuranceList();

      if (cached != null) {
        insuranceHistory = cached;
      } else {
        final list = await PetInsuranceInfoService().getPetInsuranceInfo(
          petId: widget.pet["PetID"],
        );

        insuranceHistory = list.map((e) {
          return {
            "InsuranceName": e["InsuranceName"],
            "InsuranceExpiryDate": e["InsuranceExpiryDate"],
            "Insurance": e["Insurance"],
          };
        }).toList();

        // ✅ SAVE TO CACHE
        InsuranceHistoryCache.set(widget.pet["PetID"], insuranceHistory);
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to load insurance details");
    } finally {
      setState(() => _loadingInsurance = false);
    }
  }

  bool get isLost {
    final status = widget.pet["Status"]?.toString().toUpperCase();
    return status == "L";
  }

  Widget _medicalHistoryExpansionTile(bool isDark) {
    final accent = isDark ? const Color(0xFF60A5FA) : const Color(0xFF3AA0FF);

    return Container(
      margin: const EdgeInsets.only(bottom: 22),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF0F1724).withOpacity(0.55)
            : Colors.white.withOpacity(0.25),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.08)
              : Colors.white.withOpacity(0.4),
        ),
      ),
      child: ExpansionTile(
        leading: const Icon(Icons.medical_services, color: Colors.redAccent),
        title: const Text(
          "MEDICAL HISTORY",
          style: TextStyle(
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            fontSize: 15,
          ),
        ),
        childrenPadding: const EdgeInsets.all(16),
        children: [
          // 🔄 Loader
          if (_loadingMedical)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),

          // 🚫 Empty
          if (!_loadingMedical && medicalHistory.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                "No medical history available",
                style: TextStyle(color: Colors.grey),
              ),
            ),

          // 📜 Medical Records
          if (!_loadingMedical && medicalHistory.isNotEmpty)
            SizedBox(
              height: 280,
              child: ListView.separated(
                physics: const BouncingScrollPhysics(),
                itemCount: medicalHistory.length,
                separatorBuilder: (_, __) => const Divider(height: 26),
                itemBuilder: (context, i) {
                  final m = medicalHistory[i];

                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withOpacity(0.05)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withOpacity(0.08)
                            : Colors.grey.shade300,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _infoRow(
                          "Treatment Date",
                          m["TreatmentDate"] ?? "N/A",
                          isDark,
                        ),

                        _infoRow(
                          "Diagnosis",
                          m["Diagnosis"] ?? "N/A",
                          isDark,
                        ),

                        _infoRow(
                          "Remark",
                          m["Remark"] ?? "N/A",
                          isDark,
                        ),

                        _infoRow(
                          "Doctor",
                          getDoctorNameById(m["DoctorID"]),
                          isDark,
                        ),


                        // 📄 Prescription
                        if ((m["Prescription"] ?? "").toString().isNotEmpty)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              icon: Icon(
                                _detectFileExtensionFromHex(
                                    m["Prescription"]) ==
                                    'pdf'
                                    ? Icons.picture_as_pdf
                                    : Icons.image,
                                color: _detectFileExtensionFromHex(
                                    m["Prescription"]) ==
                                    'pdf'
                                    ? Colors.red
                                    : Colors.blue,
                              ),
                              label: Text(
                                _detectFileExtensionFromHex(
                                    m["Prescription"]) ==
                                    'pdf'
                                    ? "VIEW PDF"
                                    : "VIEW IMAGE",
                              ),
                              onPressed: () => _openPrescriptionFromHex(
                                m["Prescription"],
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),

          // ➕ Add Button
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _openAddMedicalDialog,
                icon: const Icon(Icons.add, color: Colors.white),
                label: Text(
                  "ADD MEDICAL RECORD",
                  style: GoogleFonts.poppins(color: Colors.white),
                ),
                style: OutlinedButton.styleFrom(
                  backgroundColor: accent,
                  side: BorderSide.none,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<File> _getCachedPrescriptionFile(String hex) async {
    final dir = await getTemporaryDirectory();

    final ext = _detectFileExtensionFromHex(hex);
    final fileName = "prescription_${hex.hashCode}.$ext";
    final file = File("${dir.path}/$fileName");

    if (await file.exists()) return file;

    final bytes = Uint8List.fromList(
      List.generate(
        hex.length ~/ 2,
            (i) => int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16),
      ),
    );

    await file.writeAsBytes(bytes, flush: true);
    return file;
  }


  Future<void> _openPrescriptionFromHex(String hex) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
        const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );

      final file = await _getCachedPrescriptionFile(hex);

      Navigator.pop(context);

      // ✅ OPEN WITH SYSTEM APP (IMAGE or PDF)
      await OpenFile.open(file.path);
    } catch (e) {
      Navigator.pop(context);
      Fluttertoast.showToast(msg: "Unable to open prescription");
    }
  }

  Future<void> _openAddMedicalDialog() async {
    final isDark = Provider.of<ThemeNotifier>(context, listen: false).isDark;

    // 🔹 Reset dialog state
    medDateCtrl.clear();
    medRemarkCtrl.clear();
    diagnosisCtrl.clear();
    _medicalPrescriptionBase64 = null;
    _selectedDoctorId = null;
    _savingMedical = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF0F1724) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Center(
                child: Text(
                  "Add Medical Record",
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
              ),

              // ================= CONTENT =================
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _input(
                      "TREATMENT DATE",
                      medDateCtrl,
                      true,
                      onTap: () async {
                        await _pickMedicalDate();
                        setDialogState(() {});
                      },
                    ),

                    _input("DIAGNOSIS", diagnosisCtrl, true),

                    _input("REMARK", medRemarkCtrl, true),

                    const SizedBox(height: 12),

                    // 👨‍⚕️ DOCTOR DROPDOWN
                    _loadingDoctors
                        ? const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                        : DropdownButtonFormField<int>(
                      value: _selectedDoctorId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: "DOCTOR NAME",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      hint: const Text("Select Doctor"),
                      items: _doctorList.map((doc) {
                        return DropdownMenuItem<int>(
                          value: doc["DoctorID"],
                          child: Text(doc["DoctorName"]),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          _selectedDoctorId = value;
                        });
                      },
                    ),

                    const SizedBox(height: 16),

                    // 📎 Prescription picker
                    Row(
                      children: [
                        Icon(
                          Icons.attach_file,
                          color: _medicalPrescriptionBase64 == null
                              ? Colors.grey
                              : Colors.green,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _medicalPrescriptionBase64 == null
                                ? "No prescription attached"
                                : "Prescription attached",
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: _medicalPrescriptionBase64 == null
                                  ? Colors.grey
                                  : Colors.green,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            await _pickMedicalPrescription();
                            setDialogState(() {});
                          },
                          child: Text(
                            _medicalPrescriptionBase64 == null ? "ADD" : "CHANGE",
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),


              // ================= ACTIONS =================
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    "CANCEL",
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.grey.shade400 : Colors.grey,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: _savingMedical
                      ? null
                      : () async {
                    setDialogState(() => _savingMedical = true);
                    await _saveMedicalRecord();
                    setDialogState(() => _savingMedical = false);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                    isDark ? Colors.redAccent : Colors.blue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _savingMedical
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Text(
                    "SAVE",
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }


  Future<void> _pickMedicalDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2010),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      medDateCtrl.text =
      "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
    }
  }

  // Future<void> _pickMedicalPrescription() async {
  //   final result = await FilePicker.platform.pickFiles(
  //     type: FileType.custom,
  //     allowedExtensions: [ 'pdf'],
  //   );
  //
  //   if (result == null) return;
  //
  //   final file = File(result.files.single.path!);
  //   final bytes = await file.readAsBytes();
  //
  //   _medicalPrescriptionBase64 = bytes
  //       .map((b) => b.toRadixString(16).padLeft(2, '0'))
  //       .join();
  //
  //   setState(() {});
  // }

  String _detectFileExtensionFromHex(String hex) {
    if (hex.length < 8) return 'bin';

    final h = hex.substring(0, 8).toUpperCase();

    if (h.startsWith('FFD8FF')) return 'jpg';
    if (h.startsWith('89504E47')) return 'png';
    if (h.startsWith('25504446')) return 'pdf';

    return 'bin';
  }



  Future<void> _pickMedicalPrescription() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );

    if (result == null) return;

    final file = File(result.files.single.path!);
    final ext = result.files.single.extension?.toLowerCase();

    Uint8List bytes;

    // 🟢 IMAGE → COMPRESS
    if (ext == 'jpg' || ext == 'jpeg' || ext == 'png') {
      final compressed = await FlutterImageCompress.compressWithFile(
        file.path,
        minWidth: 1024,
        minHeight: 1024,
        quality: 60, // 🔥 aggressive
        format: CompressFormat.jpeg,
        keepExif: false,
      );

      if (compressed == null) {
        Fluttertoast.showToast(msg: "Image compression failed");
        return;
      }

      // ❌ HARD LIMIT (VERY IMPORTANT)
      if (compressed.length > 300 * 1024) {
        Fluttertoast.showToast(
          msg: "Image too large. Please select smaller image",
        );
        return;
      }

      bytes = compressed;
    }
    // 🟡 PDF → NO COMPRESSION
    else {
      bytes = await file.readAsBytes();

      if (bytes.length > 2 * 1024 * 1024) {
        Fluttertoast.showToast(msg: "PDF must be ≤ 2MB");
        return;
      }
    }

    // 🔴 Convert to HEX
    _medicalPrescriptionBase64 =
        bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

    setState(() {});
  }



  Future<void> _saveMedicalRecord() async {
    // 🔴 BASIC VALIDATION
    if (medDateCtrl.text.isEmpty ||
        diagnosisCtrl.text.isEmpty ||
        medRemarkCtrl.text.isEmpty) {
      Fluttertoast.showToast(msg: "Please fill all fields");
      return;
    }

    if (_selectedDoctorId == null) {
      Fluttertoast.showToast(msg: "Please select doctor");
      return;
    }

    if (_medicalPrescriptionBase64 == null ||
        _medicalPrescriptionBase64!.isEmpty) {
      Fluttertoast.showToast(
        msg: "Please attach prescription (Image or PDF)",
      );
      return;
    }

    try {
      setState(() => _savingMedical = true);

      // 🔥 API CALL
      await PetMedicalService().savePetMedicalDetails(
        petId: widget.pet["PetID"],
        treatmentDate: medDateCtrl.text,
        remark: medRemarkCtrl.text,
        prescriptionBase64: _medicalPrescriptionBase64!,
        flag: "I",
        diagnosis: diagnosisCtrl.text,
        doctorId: _selectedDoctorId!, // ✅ SAFE NOW
      );

      Fluttertoast.showToast(msg: "Medical record added");
      Navigator.pop(context);

      // 🔹 Update local list immediately (UX)
      medicalHistory.add({
        "TreatmentDate": medDateCtrl.text,
        "Diagnosis": diagnosisCtrl.text,
        "Remark": medRemarkCtrl.text,
        "DoctorID": _selectedDoctorId,
        "Prescription": _medicalPrescriptionBase64!,
      });

      // 🔹 Update cache
      MedicalHistoryCache.set(widget.pet["PetID"], medicalHistory);

      // 🔹 Pre-cache prescription file
      await _getCachedPrescriptionFile(_medicalPrescriptionBase64!);
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to save medical record");
    } finally {
      if (mounted) {
        setState(() => _savingMedical = false);
      }
    }
  }

  Uint8List _hexToBytes(String hex) {
    hex = hex.replaceAll(" ", "");
    return Uint8List.fromList([
      for (int i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16),
    ]);
  }

  Future<Uint8List> _compressImageIfNeeded(File file) async {
    final originalBytes = await file.readAsBytes();

    // ✅ If already <= 300 KB, return original
    if (originalBytes.lengthInBytes <= 300 * 1024) {
      return originalBytes;
    }

    Uint8List? compressed;

    compressed = await FlutterImageCompress.compressWithFile(
      file.absolute.path,
      minWidth: 800,
      // resize
      minHeight: 800,
      quality: 70,
      // strong compression
      format: CompressFormat.jpeg,
      keepExif: false, // 🔥 VERY IMPORTANT (removes camera junk)
    );

    // fallback safety
    if (compressed == null) {
      return originalBytes;
    }

    return compressed;
  }

  // ---------------- IMAGE PICK ----------------
  // Future<void> _pickImage() async {
  //   if (!canEdit) return;
  //
  //   final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
  //   if (picked == null) return;
  //
  //   pickedImage = File(picked.path);
  //
  //   // show preview immediately
  //   petPhoto = await pickedImage!.readAsBytes();
  //   setState(() {});
  // }
/*
  Future<void> _pickImage(ImageSource source) async {
    if (!canEdit) return;

    try {
      final picked = await ImagePicker().pickImage(source: source);
      if (picked == null) return;

      File file = File(picked.path);

      const int maxSizeBytes = 3 * 1024 * 1024; // 3MB
      int quality = 90;
      Uint8List? compressedBytes;

      int currentSize = await file.length();

      // 🔥 Loop until image <= 3MB
      while (currentSize > maxSizeBytes && quality > 10) {
        compressedBytes = await FlutterImageCompress.compressWithFile(
          file.path,
          minWidth: 1080,
          minHeight: 1080,
          quality: quality,
          format: CompressFormat.jpeg,
          keepExif: false,
        );

        if (compressedBytes == null) break;

        currentSize = compressedBytes.lengthInBytes;
        quality -= 10; // gradually reduce quality
      }

      if (compressedBytes == null) {
        Fluttertoast.showToast(msg: "Image compression failed");
        return;
      }

      final compressedFile =
      await File("${file.path}_compressed.jpg")
          .writeAsBytes(compressedBytes);

      pickedImage = compressedFile;
      petPhoto = compressedBytes;

      setState(() {});

      logger.i("Image optimized successfully");

    } catch (e) {
      Fluttertoast.showToast(msg: "Error selecting image");
    }
  }
*/
  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 2000,
        maxHeight: 2000,
      );

      if (picked == null) return;

      File file = File(picked.path);

      const int maxSizeInBytes = 3 * 1024 * 1024; // 3MB
      int quality = 85;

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
        pickedImage = compressedFile;
        petPhoto = compressedBytes;
      });

      logger.i("Image optimized successfully: ${compressedBytes.length}");
    } catch (e) {
      logger.e("Image error", error: e);
      Fluttertoast.showToast(msg: "Image error. Try another photo.");
    }
  }


  Widget _infoCard({
    required String title,
    required Widget child,
    required bool isDark,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 22),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF0F1724).withOpacity(0.55)
            : Colors.white.withOpacity(0.25),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.08)
              : Colors.white.withOpacity(0.4),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }

  Future<void> deactivatePet() async {
    if (_isDeactivatingPet) return;

    final isDark = Provider.of<ThemeNotifier>(context, listen: false).isDark;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          "Deactivate Pet",
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          "Are you sure you want to deactivate this pet profile?",
          style: TextStyle(
            color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              "Cancel",
              style: TextStyle(
                color: isDark ? Colors.grey.shade400 : Colors.grey.shade700,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          // 🔴 RED destructive button (as before)
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark
                  ? Colors.red.shade700
                  : Colors.red.shade600,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              "Deactivate",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isDeactivatingPet = true);

    try {
      await PetRegistration().registerpet(
        petid: widget.pet["PetID"],
        ownerid: widget.pet["OwnerID"],
        petname: nameCtrl.text,
        speciesID: int.parse(selectedSpecies!),
        breedID: int.parse(selectedBreed!),
        gender: genderCtrl.text,
        dob: dobCtrl.text,
        color: colorCtrl.text,
        photo: widget.pet["Photo"],
        microchip: microchipCtrl.text,
        microchipdate: microchipDateCtrl.text,
        doctorID: 0,
        status: "N",
        flag: "U",
        weight: double.parse(weightCtrl.text),
      );

      Fluttertoast.showToast(msg: "Pet profile deactivated");
      Navigator.pop(context, true);
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to deactivate pet");
    } finally {
      if (mounted) setState(() => _isDeactivatingPet = false);
    }
  }

  // ---------------- DATE PICKER ----------------
  Future<void> _pickDob() async {
    if (!canEdit) return;

    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      dobCtrl.text =
      "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
      setState(() {});
    }
  }
  Future<void> _openCamera() async {
    final status = await Permission.camera.request();

    if (!status.isGranted) {
      Fluttertoast.showToast(msg: "Camera permission denied");
      return;
    }

    await _pickImage(ImageSource.camera);
  }
  // ---------------- SUBMIT ----------------
  Future<void> submit() async {
    if (_isUpdatingPet) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isUpdatingPet = true);

    try {
      String? updatedPhotoHex;
      // if (pickedImage != null) {
      //   final compressedBytes = await _compressImageIfNeeded(pickedImage!);
      //
      //   // 🚨 safety guard (HEX size check)
      //   if (compressedBytes.lengthInBytes > 300 * 1024) {
      //     Fluttertoast.showToast(
      //       msg: "Image too large. Please select a smaller photo.",
      //     );
      //     setState(() => _isUpdatingPet = false);
      //     return;
      //   }
      //
      //   updatedPhotoHex = compressedBytes
      //       .map((b) => b.toRadixString(16).padLeft(2, '0'))
      //       .join();
      // }
      if (pickedImage != null) {
        final bytes = await pickedImage!.readAsBytes();

        updatedPhotoHex = bytes
            .map((b) => b.toRadixString(16).padLeft(2, '0'))
            .join();
      }

      await PetdetailsUpdate().updatepetdetails(
        petid: widget.pet["PetID"],
        ownerid: widget.pet["OwnerID"],
        petname: nameCtrl.text,
        speciesID: int.parse(selectedSpecies!),
        breedID: int.parse(selectedBreed!),
        gender: genderCtrl.text,
        dob: dobCtrl.text,
        color: colorCtrl.text,
        photo: updatedPhotoHex ?? widget.pet["Photo"],
        microchip: "",
        microchipdate: "",
        doctorID: 0,
        status: "Y",
        flag: "U",
        weight: double.parse(weightCtrl.text),
      );

      Fluttertoast.showToast(msg: "Updated Successfully");
      Navigator.pop(context, true);
    } catch (_) {
      Fluttertoast.showToast(msg: "Something went wrong");
    } finally {
      if (mounted) setState(() => _isUpdatingPet = false);
    }
  }

  Widget _microchipExpansionTile(bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 22),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF0F1724).withOpacity(0.55)
            : Colors.white.withOpacity(0.25),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.08)
              : Colors.white.withOpacity(0.4),
        ),
      ),
      child: ExpansionTile(
        leading: const Icon(Icons.qr_code, color: Colors.blue),
        title: const Text(
          "MICROCHIP DETAILS",
          style: TextStyle(
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            fontSize: 15,
          ),
        ),
        childrenPadding: const EdgeInsets.all(16),
        children: [
          /// 🔹 INNER CARD (same as medical / insurance)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF1E293B).withOpacity(0.8)
                  : Colors.white.withOpacity(0.9),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark ? Colors.white24 : Colors.grey.shade300,
              ),
            ),
            child: Column(
              children: [
                _infoRow(
                  "Microchip Number",
                  microchipCtrl.text.isNotEmpty
                      ? microchipCtrl.text
                      : "N/A",
                  isDark,
                ),
                _infoRow(
                  "Microchip Date",
                  microchipDateCtrl.text.isNotEmpty
                      ? microchipDateCtrl.text
                      : "N/A",
                  isDark,
                ),
                _infoRow(
                  "Microchipped By",
                  widget.pet["DoctorName"] ?? "Not Assigned",
                  isDark,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _insuranceExpansionTile(bool isDark) {
    final accent = isDark ? const Color(0xFF60A5FA) : const Color(0xFF3AA0FF);

    return Container(
      margin: const EdgeInsets.only(bottom: 30),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF0F1724).withOpacity(0.55)
            : Colors.white.withOpacity(0.25),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.08)
              : Colors.white.withOpacity(0.4),
        ),
      ),
      child: ExpansionTile(
        leading: const Icon(Icons.policy, color: Colors.blue),
        title: const Text(
          "INSURANCE DETAILS",
          style: TextStyle(
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            fontSize: 15,
          ),
        ),
        onExpansionChanged: (expanded) {
          if (expanded) _loadInsuranceData();
        },
        childrenPadding: const EdgeInsets.all(16),
        children: [
          /// 🔄 Loader
          if (_loadingInsurance)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),

          /// 🚫 Empty
          if (!_loadingInsurance && insuranceHistory.isEmpty)
            const Text(
              "No insurance details",
              style: TextStyle(color: Colors.grey),
            ),

          /// 📜 Scrollable Insurance Records (SAME AS MEDICAL)
          if (!_loadingInsurance && insuranceHistory.isNotEmpty)
            SizedBox(
              height: 280, // ✅ SAME HEIGHT
              child: ListView.separated(
                physics: const BouncingScrollPhysics(),
                itemCount: insuranceHistory.length,
                separatorBuilder: (_, __) => const Divider(height: 26),
                itemBuilder: (context, i) {
                  final ins = insuranceHistory[i];
                  return _insuranceCard(ins, isDark);
                },
              ),
            ),

          /// ➕ Add Button
          if (!_showAddInsuranceForm)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _showAddInsuranceForm = true;
                    });
                  },
                  icon: const Icon(Icons.add, color: Colors.white),
                  label: Text(
                    "ADD INSURANCE",
                    style: GoogleFonts.poppins(color: Colors.white),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: accent,
                    side: BorderSide.none,
                  ),
                ),
              ),
            ),

          /// 📝 Add Form (outside scroll)
          if (_showAddInsuranceForm) _addInsuranceForm(isDark),
        ],
      ),
    );
  }

  Widget _addInsuranceForm(bool isDark) {
    return Column(
      children: [
        _dropdown(
          "INSURANCE NAME",
          selectedInsuranceId,
          insuranceMasterList,
          "InsuranceID",
          "InsuranceName",
          true,
              (v) => setState(() => selectedInsuranceId = v),
        ),

        _field(
          "INSURANCE EXPIRY DATE",
          insuranceExpiryCtrl,
          true,
          showDatePicker: true,
          pickerContext: context,
          fontSize: 15,
        ),

        _insurancePdfField(isDark),

        const SizedBox(height: 16),

        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  setState(() {
                    _showAddInsuranceForm = false;
                    insurancePdfBytes = null;
                    insurancePdfName = null;
                  });
                },
                child: const Text("CANCEL"),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: _savingInsurance ? null : _submitInsurance,
                child: _savingInsurance
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Text("SAVE"),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _field(
      String label,
      TextEditingController controller,
      bool editable, {
        VoidCallback? onTap,
        bool showDatePicker = false,
        BuildContext? pickerContext,
        double fontSize = 15,
      }) {
    final isDark = Provider.of<ThemeNotifier>(context).isDark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        readOnly: !editable || showDatePicker,
        onTap: editable && showDatePicker
            ? () {
          final l = label.toLowerCase();
          if (l.contains("expiry")) {
            _selectVaccinationExpiryDate(
              pickerContext ?? context,
              controller,
            );
          }
        }
            : onTap,
        inputFormatters: [UpperCaseTextFormatter()],
        style: TextStyle(
          color: isDark ? Colors.white : Colors.black,
          fontWeight: FontWeight.w600,
          fontFamily: 'Roboto',
          fontSize: 18,
          letterSpacing: 0.5,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: isDark ? Colors.white70 : Colors.black87,
            fontWeight: FontWeight.w600,
            fontFamily: 'Roboto',
            fontSize: fontSize, // ✅ here
            //            letterSpacing: 0.5,
          ),
          filled: true,
          fillColor: isDark
              ? Color(0xFF1E293B).withOpacity(0.8)
              : Colors.white.withOpacity(0.9),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: isDark ? Colors.white24 : Colors.grey.shade300,
              width: 1.5,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: isDark ? Colors.white24 : Colors.grey.shade300,
              width: 1.5,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.blue, width: 2),
          ),
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          suffixIcon: showDatePicker
              ? Icon(
            Icons.calendar_today,
            color: editable ? Colors.blue : Colors.grey,
            size: 20,
          )
              : null,
        ),
      ),
    );
  }

  Future<void> _selectVaccinationExpiryDate(
      BuildContext context,
      TextEditingController controller,
      ) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );

    if (picked != null) {
      controller.text =
      "${picked.day.toString().padLeft(2, '0')}/"
          "${picked.month.toString().padLeft(2, '0')}/"
          "${picked.year}";
      setState(() {});
    }
  }


  Future<void> _pickInsuranceFile() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
      withData: true,
    );

    if (res == null) return;

    final file = res.files.single;
    final ext = file.extension?.toLowerCase();

    Uint8List bytes;

    // 🟢 IMAGE → COMPRESS
    if (ext == 'jpg' || ext == 'jpeg' || ext == 'png') {
      final tempFile = File(file.path!);

      final compressed = await FlutterImageCompress.compressWithFile(
        tempFile.path,
        minWidth: 1024,
        minHeight: 1024,
        quality: 60,
        format: CompressFormat.jpeg,
        keepExif: false,
      );

      if (compressed == null) {
        Fluttertoast.showToast(msg: "Image compression failed");
        return;
      }

      if (compressed.length > 300 * 1024) {
        Fluttertoast.showToast(msg: "Image too large (max 300 KB)");
        return;
      }

      bytes = compressed;
    }
    // 🟡 PDF
    else if (ext == 'pdf') {
      if (file.bytes == null) {
        Fluttertoast.showToast(msg: "Unable to read PDF");
        return;
      }

      if (file.bytes!.length > 2 * 1024 * 1024) {
        Fluttertoast.showToast(msg: "PDF must be ≤ 2MB");
        return;
      }

      bytes = file.bytes!;
    } else {
      Fluttertoast.showToast(msg: "Invalid file type");
      return;
    }

    setState(() {
      insurancePdfBytes = bytes;
      insurancePdfName = file.name;
    });
  }


  Widget _insurancePdfField(bool isDark) {
    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      tileColor: isDark
          ? const Color(0xFF1E293B).withOpacity(0.8)
          : Colors.white.withOpacity(0.9),
      leading: Icon(
        insurancePdfName?.toLowerCase().endsWith('.pdf') == true
            ? Icons.picture_as_pdf
            : Icons.image,
        color: insurancePdfName?.toLowerCase().endsWith('.pdf') == true
            ? Colors.red
            : Colors.blue,
      ),
      title: Text(
        insurancePdfName ?? "Attach Insurance (Image / PDF)",
        overflow: TextOverflow.ellipsis,
      ),
      trailing: IconButton(
        icon: const Icon(Icons.upload_file),
        onPressed: _pickInsuranceFile, // 👈 changed
      ),
    );
  }

  Widget _vaccinationExpansionTile(bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 22),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF0F1724).withOpacity(0.55)
            : Colors.white.withOpacity(0.25),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.08)
              : Colors.white.withOpacity(0.4),
        ),
      ),
      child: ExpansionTile(
        leading: const Icon(Icons.vaccines, color: Colors.blue),
        title: const Text(
          "VACCINATION DETAILS",
          style: TextStyle(
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            fontSize: 15,
          ),
        ),
        childrenPadding: const EdgeInsets.all(16),
        // children: [
        //   if (_loadingVaccinations)
        //     const Padding(
        //       padding: EdgeInsets.all(12),
        //       child: CircularProgressIndicator(),
        //     ),
        //
        //   if (!_loadingVaccinations && vaccinationHistory.isEmpty)
        //     const Padding(
        //       padding: EdgeInsets.only(bottom: 12),
        //       child: Text(
        //         "No vaccination records found",
        //         style: TextStyle(color: Colors.grey),
        //       ),
        //     ),
        //
        //   for (final v in vaccinationHistory) _vaccinationCard(v, isDark),
        // ],
        children: [
          if (_loadingVaccinations)
            const Padding(
              padding: EdgeInsets.all(12),
              child: CircularProgressIndicator(),
            ),

          if (!_loadingVaccinations && vaccinationHistory.isEmpty)
            _emptyVaccinationCard(isDark), // ✅ NEW

          if (!_loadingVaccinations && vaccinationHistory.isNotEmpty)
            for (final v in vaccinationHistory)
              _vaccinationCard(v, isDark),
        ],

      ),
    );
  }
  Widget _emptyVaccinationCard(bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1E293B).withOpacity(0.8)
            : Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white24 : Colors.grey.shade300,
        ),
      ),
      child: Column(
        children: [
          _infoRow("Vaccine", "N/A", isDark),
          _infoRow("Vaccination Date", "N/A", isDark),
          _infoRow("Expiry Date", "N/A", isDark),
          _infoRow("Vaccinated By", "N/A", isDark),
        ],
      ),
    );
  }

  // Widget _vaccinationCard(Map<String, dynamic> v, bool isDark) {
  //   final String? hex = v["PdfHex"]?.toString();
  //
  //
  //   final bool hasPdf = hex != null && hex.trim().isNotEmpty;
  //
  //   return Container(
  //     margin: const EdgeInsets.only(bottom: 14),
  //     padding: const EdgeInsets.all(14),
  //     decoration: BoxDecoration(
  //       color: isDark
  //           ? const Color(0xFF1E293B).withOpacity(0.8)
  //           : Colors.white.withOpacity(0.9),
  //       borderRadius: BorderRadius.circular(14),
  //       border: Border.all(
  //         color: isDark ? Colors.white24 : Colors.grey.shade300,
  //       ),
  //     ),
  //     child: Column(
  //       children: [
  //         _infoRow("Vaccine", v["VaccinationName"] ?? "N/A", isDark),
  //         _infoRow("Vaccination Date", v["VaccinationDate"] ?? "N/A", isDark),
  //         _infoRow("Expiry Date", v["VaccinationExpiryDate"] ?? "N/A", isDark),
  //         _infoRow(
  //           "Vaccinated By",
  //           v["VaccinatedBy"] != null ? "DR. ${v["VaccinatedBy"]}" : "N/A",
  //           isDark,
  //         ),
  //
  //         if (hasPdf)
  //
  //           Align(
  //             alignment: Alignment.centerRight,
  //             child: TextButton.icon(
  //               icon: Icon(
  //
  //                 ext == 'pdf' ? Icons.picture_as_pdf : Icons.image,
  //                 color: ext == 'pdf' ? Colors.red : Colors.blue,
  //               ),
  //               label: Text(
  //                 ext == 'pdf' ? "VIEW PDF" : "VIEW IMAGE",
  //               ),                onPressed: () => _openPrescriptionFromHex(hex!),
  //               //onPressed: () => _openPdfFromHex(hex!),
  //             ),
  //           ),
  //       ],
  //     ),
  //   );
  // }
  Widget _vaccinationCard(Map<String, dynamic> v, bool isDark) {
    final String? hex = v["PdfHex"]?.toString();

    final bool hasPdf = hex != null && hex.trim().isNotEmpty;

    final ext = hasPdf ? _detectFileExtensionFromHex(hex!) : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1E293B).withOpacity(0.8)
            : Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white24 : Colors.grey.shade300,
        ),
      ),
      child: Column(
        children: [
          _infoRow("Vaccine", v["VaccinationName"] ?? "N/A", isDark),
          _infoRow("Vaccination Date", v["VaccinationDate"] ?? "N/A", isDark),
          _infoRow("Expiry Date", v["VaccinationExpiryDate"] ?? "N/A", isDark),
          _infoRow(
            "Vaccinated By",
            v["VaccinatedBy"] != null ? "DR. ${v["VaccinatedBy"]}" : "N/A",
            isDark,
          ),

          if (hasPdf)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                icon: Icon(
                  ext == 'pdf' ? Icons.picture_as_pdf : Icons.image,
                  color: ext == 'pdf' ? Colors.red : Colors.blue,
                ),
                label: Text(
                  ext == 'pdf' ? "VIEW PDF" : "VIEW IMAGE",
                ),
                onPressed: () => _openPrescriptionFromHex(hex),
              ),
            ),
        ],
      ),
    );
  }
  Widget _insuranceCard(Map<String, dynamic> ins, bool isDark) {
    final String? hex = ins["Insurance"];
    if (hex == null || hex.isEmpty) return const SizedBox();

    final ext = _detectFileExtensionFromHex(hex);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1E293B).withOpacity(0.8)
            : Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white24 : Colors.grey.shade300,
        ),
      ),
      child: Column(
        children: [
          _infoRow("Insurance", ins["InsuranceName"], isDark),
          _infoRow("Expiry Date", ins["InsuranceExpiryDate"], isDark),

          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              icon: Icon(
                ext == 'pdf' ? Icons.picture_as_pdf : Icons.image,
                color: ext == 'pdf' ? Colors.red : Colors.blue,
              ),
              label: Text(ext == 'pdf' ? "VIEW PDF" : "VIEW IMAGE"),
              onPressed: () => _openPrescriptionFromHex(hex),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitInsurance() async {
    if (selectedInsuranceId == null) {
      Fluttertoast.showToast(msg: "Please select insurance name");
      return;
    }

    if (insuranceExpiryCtrl.text.isEmpty) {
      Fluttertoast.showToast(msg: "Please select insurance expiry date");
      return;
    }

    if (insurancePdfBytes == null || insurancePdfBytes!.isEmpty) {
      Fluttertoast.showToast(msg: "Please attach insurance PDF");
      return;
    }


    setState(() => _savingInsurance = true); // ✅ START LOADER

    try {
      final hex = insurancePdfBytes!
          .map((b) => b.toRadixString(16).padLeft(2, '0'))
          .join();

      await PetInsuranceService().savePetInsurance(
        petId: widget.pet["PetID"],
        insuranceId: int.parse(selectedInsuranceId!),
        insuranceHex: hex,
        insuranceExpiryDate: insuranceExpiryCtrl.text,
        flag: "I",
      );

      Fluttertoast.showToast(msg: "Insurance added successfully");

      insuranceHistory.add({
        "InsuranceName": insuranceMasterList.firstWhere(
              (e) => e["InsuranceID"].toString() == selectedInsuranceId,
        )["InsuranceName"],
        "InsuranceExpiryDate": insuranceExpiryCtrl.text,
        "Insurance": hex,
      });

      // ✅ UPDATE CACHE
      InsuranceHistoryCache.set(widget.pet["PetID"], insuranceHistory);

      setState(() {
        _showAddInsuranceForm = false;
        selectedInsuranceId = null;
        insuranceExpiryCtrl.clear();
        insurancePdfBytes = null;
        insurancePdfName = null;
      });

      await _loadInsuranceData();
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to add insurance");
    } finally {
      setState(() => _savingInsurance = false);
    }
  } //

  Future<void> _openPdfFromHex(String hex) async {
    final bytes = Uint8List.fromList(
      List.generate(
        hex.length ~/ 2,
            (i) => int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16),
      ),
    );

    final dir = await getTemporaryDirectory();
    final file = File(
      "${dir.path}/vaccination_${DateTime.now().millisecondsSinceEpoch}.pdf",
    );

    await file.writeAsBytes(bytes, flush: true);
    OpenFile.open(file.path);
  }

  Widget _infoRow(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              "$label:",
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),
          ),
          Expanded(
            flex: 6,
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: value == "N/A"
                    ? Colors.grey
                    : (isDark ? Colors.white : Colors.black),
              ),
            ),
          ),
        ],
      ),
    );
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
                  _openCamera();
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text("Open Gallery"),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeNotifier>(context).isDark;

    final accent = isDark ? const Color(0xFF60A5FA) : const Color(0xFF3AA0FF);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "PET DETAILS",
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 19),
        ),

        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              isEditing ? Icons.lock_open : Icons.edit,
              color: isDark ? Colors.white : Colors.black,
            ),
            onPressed: () {
              setState(() => isEditing = !isEditing);
            },
          ),
        ],
      ),

      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [Color(0xFF0F1724), Color(0xFF122231)]
                : [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 20,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          // ================= PET IMAGE =================
                          GestureDetector(
                            //onTap: canEdit ? _pickImage : null,
                            onTap: canEdit ? _showImageSourceOptions : null,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 150,
                                  height: 150,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.blue,
                                      width: 4,
                                    ),
                                  ),
                                ),
                                CircleAvatar(
                                  radius: 70,
                                  backgroundColor: Colors.grey.shade300,
                                  backgroundImage: petPhoto != null
                                      ? MemoryImage(petPhoto!)
                                      : null,
                                  child: petPhoto == null
                                      ? const Icon(Icons.pets, size: 50)
                                      : null,
                                ),
                                Positioned(
                                  bottom: 8,
                                  right: 8,
                                  child: GestureDetector(
                                    //onTap: canEdit ? _pickImage : null,
                                    onTap: canEdit ? _showImageSourceOptions : null,
                                    child: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.blue,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(
                                              0.2,
                                            ),
                                            blurRadius: 6,
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.camera_alt,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 10),

                          if (isLost)
                            Text(
                              "Status: LOST",
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: Colors.red.shade600, // 🔴 always red
                                letterSpacing: 0.4,
                              ),
                            ),

                          // ================= FORM FIELDS =================
                          _input("PET NAME", nameCtrl, canEdit),

                          _dropdown(
                            "SPECIES",
                            selectedSpecies,
                            speciesList,
                            "SpeciesID",
                            "SpeciesName",
                            canEdit,
                                (v) async {
                              selectedSpecies = v;
                              breedList = await BreedService().getBreeds(v!);
                              selectedBreed = null;
                              setState(() {});
                            },
                          ),

                          _dropdown(
                            "BREED",
                            selectedBreed,
                            breedList,
                            "BreedID",
                            "BreedName",
                            canEdit,
                                (v) => setState(() => selectedBreed = v),
                          ),

                          _genderDropdown(canEdit),

                          _input(
                            "DATE OF BIRTH",
                            dobCtrl,
                            canEdit,
                            onTap: _pickDob,
                          ),

                          _input("COLOR", colorCtrl, canEdit),

                          const Divider(height: 10),

                          _input(
                            "WEIGHT (KG)",
                            weightCtrl,
                            canEdit,
                          ),


                          //
                          // _input("MICROCHIP NUMBER", microchipCtrl, false),
                          // _input("MICROCHIP DATE", microchipDateCtrl, false),
                          // _input(
                          //   "MICROCHIPPED BY",
                          //   TextEditingController(
                          //     text: widget.pet["DoctorName"] ?? "Not Assigned",
                          //   ),
                          //   false,
                          // ),

                          // _infoCard(
                          //   title: "MICROCHIP DETAILS",
                          //   isDark: isDark,
                          //   child: Column(
                          //     children: [
                          //       _input("MICROCHIP NUMBER", microchipCtrl, false),
                          //       _input("MICROCHIP DATE", microchipDateCtrl, false),
                          //       _input(
                          //         "MICROCHIPPED BY",
                          //         TextEditingController(
                          //           text: widget.pet["DoctorName"] ?? "Not Assigned",
                          //         ),
                          //         false,
                          //       ),
                          //     ],
                          //   ),
                          // ),
                          _microchipExpansionTile(isDark),

                          const Divider(height: 10),

                          _medicalHistoryExpansionTile(isDark),

                          _vaccinationExpansionTile(isDark),

                          _insuranceExpansionTile(isDark),

                          // _vaccineFileSection(isDark),
                          // _input("VACCINE DATE", vaccDateCtrl, false),

                          // ================= PUSH BUTTON DOWN =================
                          const Spacer(),

                          if (isEditing)
                            Padding(
                              padding: const EdgeInsets.only(top: 20),
                              child: SizedBox(
                                width: double.infinity,
                                height: 52,
                                child: ElevatedButton(
                                  onPressed: _isUpdatingPet ? null : submit,
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 15,
                                    ),
                                    backgroundColor: isDark
                                        ? Colors.blue.shade600
                                        : Colors.blue,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: _isUpdatingPet
                                      ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                      : const Text(
                                    "SUBMIT CHANGES",
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                          const SizedBox(height: 12),

                          if (isEditing)
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: OutlinedButton(
                                onPressed: _isDeactivatingPet
                                    ? null
                                    : deactivatePet,
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(
                                    color: Colors.red.shade400,
                                    width: 1.5,
                                  ),
                                ),
                                child: _isDeactivatingPet
                                    ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.red,
                                  ),
                                )
                                    : Text(
                                  "Deactivate Pet Profile",
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.red.shade400,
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
            },
          ),
        ),
      ),
    );
  }

  String? normalizeGender(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;

    final v = raw.trim().toLowerCase();

    if (v == "m" || v == "male") return "M";
    if (v == "f" || v == "female") return "F";

    return null; // unknown / invalid
  }

  Widget _genderDropdown(bool editable) {
    final normalizedGender = normalizeGender(genderCtrl.text);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<String>(
        value: normalizedGender,
        //
        decoration: const InputDecoration(labelText: "GENDER"),

        onChanged: editable
            ? (val) {
          genderCtrl.text = val ?? "";
          setState(() {});
        }
            : null,

        items: const [
          DropdownMenuItem(value: "M", child: Text("Male")),
          DropdownMenuItem(value: "F", child: Text("Female")),
        ],

        disabledHint: Text(
          normalizedGender == "M"
              ? "Male"
              : normalizedGender == "F"
              ? "Female"
              : "",
        ),

        validator: (v) => v == null ? "Select Gender" : null,
      ),
    );
  }

  Widget _vaccineFileSection(bool isDark) {
    final String? hex = widget.pet["Vaccination"]; // ✅ CORRECT SOURCE

    final bool hasFile =
        hex != null && hex.trim().isNotEmpty && hex.length > 20;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "VACCINE FILE",
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),

        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.black12,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade400),
          ),
          child: Row(
            children: [
              Icon(
                Icons.picture_as_pdf,
                color: hasFile ? Colors.black : Colors.grey,
              ),
              const SizedBox(width: 12),

              Expanded(
                child: Text(
                  hasFile ? "Vaccination Certificate.pdf" : "N/A",
                  style: TextStyle(
                    color: hasFile ? Colors.black : Colors.grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              if (hasFile)
                IconButton(
                  icon: const Icon(Icons.download),
                  onPressed: () async {
                    final file = await _hexToPdfFile(hex);
                    OpenFile.open(file.path); // ✅ open + download
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }

  Future<File> _hexToPdfFile(String hex) async {
    final bytes = Uint8List.fromList(
      List.generate(
        hex.length ~/ 2,
            (i) => int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16),
      ),
    );

    final dir = await getTemporaryDirectory();
    final file = File("${dir.path}/vaccination.pdf");
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  // ---------------- HELPERS ----------------
  Widget _input(
      String label,
      TextEditingController ctrl,
      bool editable, {
        VoidCallback? onTap,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: ctrl,
        readOnly: !editable,
        onTap: onTap,
        decoration: InputDecoration(labelText: label),
        validator: (v) {
          if (!editable) return null; // 🚫 skip validation
          if (v == null || v.isEmpty) return "$label required";
          return null;
        },
      ),
    );
  }

  Widget _dropdown(
      String label,
      String? value,
      List<Map<String, dynamic>> list,
      String idKey,
      String nameKey,
      bool editable,
      Function(String?) onChanged,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<String>(
        value: value,
        onChanged: editable ? onChanged : null,
        decoration: InputDecoration(labelText: label),
        items: list
            .map(
              (e) => DropdownMenuItem(
            value: e[idKey].toString(),
            child: Text(e[nameKey]),
          ),
        )
            .toList(),
        validator: (v) => v == null ? "Select $label" : null,
      ),
    );
  }
}

class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue,
      TextEditingValue newValue,
      ) {
    return TextEditingValue(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}
