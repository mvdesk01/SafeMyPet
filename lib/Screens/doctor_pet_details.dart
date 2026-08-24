import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pet_alert/api/vaccine_list_service.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api/PetMedicalService.dart';
import '../api/app_logger.dart';
import '../api/doctor_list_service.dart';
import '../api/doctor_profile_service.dart';
import '../api/insurance_display_service.dart';
import '../api/insurancelist_display_service.dart';
import '../api/pet_breed_service.dart';
import '../api/pet_species_service.dart';
import '../api/petdetails_update_service.dart';
import '../api/petvaccination_service.dart';
import '../api/vaccination_info_service.dart';
import '../service/log_file_manager.dart';
import '../service/pdf_viwer.dart';
import '../session_manager.dart';
import '../theme_notifier.dart';
import 'main_navigator.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

///
class DoctorPetDetailsPage extends StatefulWidget {
  final Map<String, dynamic> pet;

  const DoctorPetDetailsPage({super.key, required this.pet});

  @override
  _DoctorPetDetailsPageState createState() => _DoctorPetDetailsPageState();
}

class _DoctorPetDetailsPageState extends State<DoctorPetDetailsPage> {
  // bool isEditing = false;
  String? existingVaccineHex;

  /// 🔒 HARDCODED FOR NOW
  final String userType = "DOCTOR"; // OWNER / DOCTOR

  bool _isSubmitting = false;
  bool _loading = true;

  String? _backupMicrochip;
  String? _backupMicrochipDate;
  String? _backupDoctorId;

  bool _microchipChanged = false;

  int? _doctorId;
  String? _doctorName;
  String? _doctoremail;

  bool _editedMicrochip = false;
  bool _editedVaccine = false;

  final _formKey = GlobalKey<FormState>();

  bool _manualMicrochipEntry = false; // user explicitly chose manual
  bool _isMicrochipScanned = false;
  final FocusNode _vaccNameFocus = FocusNode();
  final FocusNode _microchipFocus = FocusNode();

  // value came from scanner

  bool _loadingMedical = false;
  List<Map<String, dynamic>> medicalHistory = [];

  // ---------------- CONTROLLERS ----------------
  final nameCtrl = TextEditingController();
  final genderCtrl = TextEditingController();
  final dobCtrl = TextEditingController();
  final colorCtrl = TextEditingController();
  final weightCtrl = TextEditingController();

  final microchipCtrl = TextEditingController();
  final microchipDateCtrl = TextEditingController();

  final vaccNameCtrl = TextEditingController();
  final vaccDateCtrl = TextEditingController();
  final vaccexpdateCtrl = TextEditingController();

  // ---------------- DROPDOWNS ----------------
  List<Map<String, dynamic>> speciesList = [];
  List<Map<String, dynamic>> breedList = [];
  List<Map<String, dynamic>> doctorList = [];
  List<Map<String, dynamic>> vaccineList = [];

  String? selectedSpecies;
  String? selectedBreed;
  String? selectedDoctor;
  String? selectedvaccine;

  // ---------------- MEDIA ----------------
  String? petPhotoUrl;
  File? pickedImage;

  String? pickedPdfName;
  String? pdfHex;
  bool hasExistingPdf = false;
  String? existingPdfName;

  // ---------------- FLAGS ----------------
  bool get isDoctor => userType == "DOCTOR";

  bool get canEditDoctor => isDoctor;

  bool _editMicrochip = false;

  final FocusNode _microchipFocusNode = FocusNode();

  List<Map<String, dynamic>> vaccinationHistory = [];

  bool _addVaccination = false;

  String? _newSelectedVaccine;
  String? _newSelectedDoctor;

  final TextEditingController _newVaccDateCtrl = TextEditingController();
  final TextEditingController _newVaccExpiryCtrl = TextEditingController();

  bool _loadingInsurance = false;

  List<Map<String, dynamic>> petInsuranceList = [];
  List<Map<String, dynamic>> insuranceMasterList = [];

  String? selectedInsuranceId;
  final insuranceExpiryCtrl = TextEditingController();

  // ---------------- INSURANCE ----------------

  List<Map<String, dynamic>> insuranceHistory = [];

  Uint8List? insurancePdfBytes;
  String? insurancePdfName;

  @override
  void initState() {
    super.initState();

    _vaccNameFocus.addListener(() {
      if (_vaccNameFocus.hasFocus) {
        _editedVaccine = true;
      }
    });

    _microchipFocus.addListener(() {
      if (_microchipFocus.hasFocus) {
        _editedMicrochip = true;
      }
    });

    _initializeScreen();
  }

  Future<void> _initializeScreen() async {
    await _loadDoctorAndOwners(); // 👈 must be first
    await _loadInitial();
    // 👈 now safe
  }

  // ---------------- INIT ----------------
  Future<void> _loadInitial() async {
    nameCtrl.text = widget.pet["PetName"]?.toString().toUpperCase() ?? "";
    genderCtrl.text = widget.pet["Gender"]?.toString().toUpperCase() ?? "";
    dobCtrl.text = widget.pet["DateOfBirth"] ?? "";
    colorCtrl.text = widget.pet["Color"]?.toString().toUpperCase() ?? "";

    final weightValue = widget.pet["Weight"];

    if (weightValue != null) {
      final parsed = double.tryParse(weightValue.toString());

      if (parsed != null) {
        // remove .0 if integer
        weightCtrl.text = parsed % 1 == 0
            ? parsed.toInt().toString()
            : parsed.toString();
      } else {
        weightCtrl.text = "";
      }
    } else {
      weightCtrl.text = "";
    }

    microchipCtrl.text = widget.pet["Microchip"] ?? "";
    microchipDateCtrl.text = widget.pet["MicrochipDate"] ?? "";

    //vaccNameCtrl.text = widget.pet["VaccinationName"] ?? "";

    // vaccNameCtrl.text =
    // hasExistingPdf ? "VACCINE DOCUMENT" : "";

    vaccDateCtrl.text = widget.pet["VaccinationDate"] ?? "";
    vaccexpdateCtrl.text = widget.pet["VaccinationExpiryDate"] ?? "";

    // Check if PDF exists
    existingVaccineHex = widget.pet["Vaccination"]?.toString();

    hasExistingPdf =
        existingVaccineHex != null && existingVaccineHex!.trim().isNotEmpty;

    if ((widget.pet["Photo"] ?? "").toString().isNotEmpty) {
      petPhotoUrl = widget.pet["Photo"];
    }

    speciesList = await SpeciesService().getSpeciesList();
    doctorList = await DoctorService().getDoctorList();

    final sp = speciesList.firstWhere(
      (e) =>
          e["SpeciesName"].toString().toLowerCase() ==
          widget.pet["SpeciesName"].toString().toLowerCase(),
      orElse: () => {},
    );

    if (sp.isNotEmpty) {
      selectedSpecies = sp["SpeciesID"].toString();
      breedList = await BreedService().getBreeds(selectedSpecies!);
      vaccineList = await VaccineListService().getVaccineList(
        int.parse(selectedSpecies.toString()),
      );
    }
    final vl = vaccineList.firstWhere(
      (e) =>
          e["VaccinationName"].toString().toLowerCase() ==
          widget.pet["VaccinationName"].toString().toLowerCase(),
      orElse: () => {},
    );
    if (vl.isNotEmpty) {
      selectedvaccine = vl["VaccinationCode"].toString();
    }
    final br = breedList.firstWhere(
      (e) =>
          e["BreedName"].toString().toLowerCase() ==
          widget.pet["BreedName"].toString().toLowerCase(),
      orElse: () => {},
    );
    if (br.isNotEmpty) selectedBreed = br["BreedID"].toString();

    if ((widget.pet["Microchip"] ?? "").toString().isNotEmpty &&
        (widget.pet["DoctorName"] ?? "").toString().isNotEmpty) {
      final doc = doctorList.firstWhere(
        (e) =>
            e["DoctorName"].toString().toLowerCase() ==
            widget.pet["DoctorName"].toString().toLowerCase(),
        orElse: () => {},
      );

      if (doc.isNotEmpty) {
        selectedDoctor = doc["DoctorID"].toString();
      }
    }
    // ✅ No microchip yet → default to logged-in doctor
    else if (_doctorId != null) {
      selectedDoctor = _doctorId.toString();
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

    setState(() {});
  }

  Future<void> _loadDoctorAndOwners() async {
    try {
      final email = await SessionManager.getLoggedUser();
      if (email == null) return;

      final doctor = await DoctorProfileService().getDoctorByEmail(
        email: email,
      );
      if (doctor == null) return;

      _doctorId = doctor["DoctorID"];
      _doctorName = doctor["DoctorName"];
      _doctoremail = doctor["EmailID"];
    } catch (e) {
      LogFileManager.writeLog('Doctor Home ERROR: $e');

      debugPrint("Doctor Home ERROR: $e");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Uint8List _hexToBytes(String hex) {
    hex = hex.replaceAll(" ", "");
    return Uint8List.fromList([
      for (int i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16),
    ]);
  }

  // Replace the existing _pickPdf() method with this:
  Future<void> _pickMedicalFile() async {
    if (!canEditDoctor) return;

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) return;

    final file = result.files.single;
    final ext = file.extension?.toLowerCase();

    Uint8List bytes;

    // 🟢 IMAGE → COMPRESS
    if (ext == 'jpg' || ext == 'jpeg' || ext == 'png') {
      if (file.path == null) return;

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
    // 🟡 PDF → NO COMPRESSION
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

    // Convert to HEX
    pdfHex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    pickedPdfName = file.name;
    hasExistingPdf = true;

    setState(() {});

    Fluttertoast.showToast(msg: "File uploaded successfully");
  }

  String _detectFileExtensionFromHex(String hex) {
    if (hex.length < 8) return 'bin';

    final h = hex.substring(0, 8).toUpperCase();

    if (h.startsWith('FFD8FF')) return 'jpg';
    if (h.startsWith('89504E47')) return 'png';
    if (h.startsWith('25504446')) return 'pdf';

    return 'bin';
  }

  Future<void> _viewFile() async {
    try {
      // 1️⃣ Prefer newly uploaded file
      final String? hex = pdfHex ?? widget.pet["Vaccination"]?.toString();

      if (hex == null || hex.isEmpty) {
        Fluttertoast.showToast(msg: "No file available");
        return;
      }

      // Detect file type
      final ext = _detectFileExtensionFromHex(hex);

      final bytes = Uint8List.fromList(
        List.generate(
          hex.length ~/ 2,
          (i) => int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16),
        ),
      );

      final dir = await getTemporaryDirectory();
      final file = File(
        "${dir.path}/vaccination_${DateTime.now().millisecondsSinceEpoch}.$ext",
      );

      await file.writeAsBytes(bytes, flush: true);
      await OpenFile.open(file.path);
    } catch (e) {
      Fluttertoast.showToast(msg: "Unable to open file");
      debugPrint("FILE ERROR: $e");
    }
  }

  // ---------------- DATE PICKERS ----------------

  Future<void> _selectMicrochipDate(BuildContext context) async {
    if (!canEditDoctor) return;

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      microchipDateCtrl.text =
          "${picked.day.toString().padLeft(2, '0')}/"
          "${picked.month.toString().padLeft(2, '0')}/"
          "${picked.year}";

      _checkMicrochipChanged(); // 🔥 HERE
    }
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
        width: 170,
        height: 170,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _shimmerExpansionTile() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            _shimmerBox(height: 20, width: 200),
            const SizedBox(height: 12),
            _shimmerBox(),
            const SizedBox(height: 10),
            _shimmerBox(),
            const SizedBox(height: 10),
            _shimmerBox(),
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
          const SizedBox(height: 24),

          _shimmerExpansionTile(), // personal details
          _shimmerExpansionTile(), // microchip
          _shimmerExpansionTile(), // vaccination
        ],
      ),
    );
  }

  Future<void> _selectVaccinationDate(
    BuildContext context,
    TextEditingController controller,
  ) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      controller.text =
          "${picked.day.toString().padLeft(2, '0')}/"
          "${picked.month.toString().padLeft(2, '0')}/"
          "${picked.year}";
      setState(() {});
    }
  }

  // Future<void> _selectVaccinationExpiryDate(
  //     BuildContext context,
  //     TextEditingController controller,
  //     ) async {
  //   final DateTime? picked = await showDatePicker(
  //     context: context,
  //     initialDate: DateTime.now().add(const Duration(days: 1)),
  //     firstDate: DateTime.now(),
  //     lastDate: DateTime.now().add(const Duration(days: 3650)),
  //   );
  //
  //   if (picked != null) {
  //     controller.text =
  //     "${picked.day.toString().padLeft(2, '0')}/"
  //         "${picked.month.toString().padLeft(2, '0')}/"
  //         "${picked.year}";
  //     setState(() {});
  //   }
  // }
  Future<void> _selectVaccinationExpiryDate(
    BuildContext context,
    TextEditingController expiryController,
  ) async {
    // 🚫 Vaccination date not selected
    if (_newVaccDateCtrl.text.isEmpty) {
      Fluttertoast.showToast(msg: "Please select vaccination date first");
      return;
    }

    // 📅 Parse vaccination date (dd/MM/yyyy)
    final DateTime vaccDate = DateFormat(
      "dd/MM/yyyy",
    ).parse(_newVaccDateCtrl.text);

    // ✅ Expiry must be AFTER vaccination date
    final DateTime firstAllowedDate = vaccDate.add(const Duration(days: 1));

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: firstAllowedDate,
      firstDate: firstAllowedDate,
      lastDate: vaccDate.add(const Duration(days: 3650)), // 10 years
    );

    if (picked != null) {
      expiryController.text =
          "${picked.day.toString().padLeft(2, '0')}/"
          "${picked.month.toString().padLeft(2, '0')}/"
          "${picked.year}";
      setState(() {});
    }
  }

  String _todayFormatted() {
    final now = DateTime.now();
    return "${now.day.toString().padLeft(2, '0')}/"
        "${now.month.toString().padLeft(2, '0')}/"
        "${now.year}";
  }

  // ---------------- UI FIELD ----------------
  Widget _field(
    String label,
    TextEditingController controller,
    bool editable, {
    VoidCallback? onTap,
    bool showDatePicker = false,
    BuildContext? pickerContext,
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

                if (label.toLowerCase().contains("microchip date")) {
                  _selectMicrochipDate(pickerContext ?? context);
                } else if (l.contains("vaccination date")) {
                  _selectVaccinationDate(pickerContext ?? context, controller);
                } else if (l.contains("expiry")) {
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
            fontSize: 18,
            letterSpacing: 0.5,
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

  Widget _dropdown(
    String label,
    String? value,
    List<Map<String, dynamic>> list,
    String idKey,
    String nameKey,
    bool editable,
    Function(String?) onChanged, {
    bool makeGreyWhenDisabled = false,
  }) {
    final isDark = Provider.of<ThemeNotifier>(context).isDark;
    final bool isDisabled = !editable && makeGreyWhenDisabled;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
        value: value,
        onChanged: editable ? onChanged : null,
        style: TextStyle(
          color: isDisabled
              ? Colors.grey
              : (isDark ? Colors.white : Colors.black),
          fontWeight: FontWeight.w600,
          fontFamily: 'Roboto',
          fontSize: 15,
          letterSpacing: 0.5,
        ),
        dropdownColor: isDark ? Color(0xFF1E293B) : Colors.white,
        icon: Icon(
          Icons.arrow_drop_down,
          color: isDisabled
              ? Colors.grey
              : (isDark ? Colors.white70 : Colors.black54),
        ),
        items: list.map((e) {
          return DropdownMenuItem<String>(
            value: e[idKey].toString(),
            child: Text(
              e[nameKey].toString().toUpperCase(),
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black,
                fontWeight: FontWeight.w600,
                fontFamily: 'Roboto',
              ),
            ),
          );
        }).toList(),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: isDisabled
                ? Colors.grey
                : (isDark ? Colors.white70 : Colors.black87),
            fontWeight: FontWeight.w600,
            fontFamily: 'Roboto',
            fontSize: 14,
            letterSpacing: 0.5,
          ),
          filled: true,
          fillColor: isDisabled
              ? (isDark
                    ? Colors.grey.shade800.withOpacity(0.6)
                    : Colors.grey.shade200.withOpacity(0.8))
              : (isDark
                    ? Color(0xFF1E293B).withOpacity(0.8)
                    : Colors.white.withOpacity(0.9)),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: isDisabled
                  ? Colors.grey
                  : (isDark ? Colors.white24 : Colors.grey.shade300),
              width: 1.5,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: isDisabled
                  ? Colors.grey
                  : (isDark ? Colors.white24 : Colors.grey.shade300),
              width: 1.5,
            ),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey, width: 1.5),
          ),
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  Widget _microchipExpansionTile(bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1E293B).withOpacity(0.85)
            : Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white24 : Colors.grey.shade300,
        ),
      ),
      child: ExpansionTile(
        leading: const Icon(Icons.qr_code, color: Colors.blue),
        title: const Text(
          "MICROCHIP DETAILS",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        childrenPadding: const EdgeInsets.all(16),
        children: [
          if (!_editMicrochip) ...[
            // -------- VIEW MODE --------
            _infoRow(
              "Microchip Number",
              microchipCtrl.text.isEmpty ? "N/A" : microchipCtrl.text,
              isDark,
            ),
            _infoRow(
              "Microchip Date",
              microchipDateCtrl.text.isEmpty ? "N/A" : microchipDateCtrl.text,
              isDark,
            ),
            _infoRow(
              "Microchipped By",
              widget.pet["DoctorName"] != null
                  ? "DR. ${widget.pet["DoctorName"]}"
                  : "N/A",
              isDark,
            ),

            const SizedBox(height: 12),

            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () {
                  setState(() {
                    // 🔒 Backup original values
                    _backupMicrochip = microchipCtrl.text;
                    _backupMicrochipDate = microchipDateCtrl.text;
                    _backupDoctorId = selectedDoctor;

                    _microchipChanged = false;

                    _editMicrochip = true;
                    _manualMicrochipEntry = false;
                    _isMicrochipScanned = false;

                    // Default date → today (only if empty)
                    if (microchipDateCtrl.text.isEmpty) {
                      microchipDateCtrl.text = _todayFormatted();
                    }
                    // ✅ Doctor selection logic
                    // If microchip already exists → keep original doctor
                    // If no previous doctor → default to logged-in doctor
                    if ((microchipCtrl.text.isEmpty ||
                            _backupDoctorId == null) &&
                        _doctorId != null) {
                      selectedDoctor = _doctorId.toString();
                    } else {
                      selectedDoctor = _backupDoctorId;
                    }

                    // Default doctor → logged-in doctor
                    //     if (_doctorId != null) {
                    //     selectedDoctor = _doctorId.toString();
                    // }
                  });
                },

                icon: const Icon(Icons.edit, color: Colors.blue),
                label: const Text("EDIT"),
              ),
            ),
          ] else ...[
            // -------- EDIT MODE --------
            _microchipEditSection(isDark),
          ],
        ],
      ),
    );
  }

  void _checkMicrochipChanged() {
    final changed =
        microchipCtrl.text != (_backupMicrochip ?? "") ||
        microchipDateCtrl.text != (_backupMicrochipDate ?? "") ||
        selectedDoctor != _backupDoctorId;

    setState(() {
      _microchipChanged = changed;
    });
  }

  Widget _microchipEditSection(bool isDark) {
    return Column(
      children: [
        TextFormField(
          controller: microchipCtrl,
          focusNode: _microchipFocusNode,
          readOnly: !(_manualMicrochipEntry || _isMicrochipScanned),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
            LengthLimitingTextInputFormatter(20),
          ],
          onChanged: (_) {
            _checkMicrochipChanged(); // 🔥 HERE
          },
          onTap: () async {
            if (!_manualMicrochipEntry && !_isMicrochipScanned) {
              await _scanMicrochipBarcode();
              _isMicrochipScanned = true;
            }
          },
          decoration: InputDecoration(
            labelText: "MICROCHIP NUMBER",
            filled: true,
            suffixIcon: IconButton(
              icon: const Icon(Icons.qr_code_scanner),
              onPressed: _scanMicrochipBarcode,
            ),
          ),
        ),

        const SizedBox(height: 12),

        // ============ MANUAL ENTRY ============
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () {
              setState(() {
                _manualMicrochipEntry = true;
                _isMicrochipScanned = false;
              });

              // 🔥 MOVE CURSOR INTO TEXTFIELD
              Future.delayed(const Duration(milliseconds: 100), () {
                FocusScope.of(context).requestFocus(_microchipFocusNode);
              });
            },
            child: const Text("Enter manually", style: TextStyle(fontSize: 18)),
          ),
        ),

        const SizedBox(height: 12),

        // ============ DATE ============
        TextFormField(
          controller: microchipDateCtrl,
          readOnly: true,
          onTap: () => _selectMicrochipDate(context),
          decoration: const InputDecoration(
            labelText: "MICROCHIP DATE",
            suffixIcon: Icon(Icons.calendar_today),
          ),
        ),

        const SizedBox(height: 12),

        // ============ DOCTOR ============
        _dropdown(
          "DOCTOR",
          selectedDoctor,
          doctorList,
          "DoctorID",
          "DoctorName",
          true,
          // (v) => setState(() => selectedDoctor = v),
          (v) {
            setState(() {
              selectedDoctor = v;
              _checkMicrochipChanged();
            });
          },
        ),

        const SizedBox(height: 20),

        // ============ ACTION BUTTONS ============
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  setState(() {
                    microchipCtrl.text = _backupMicrochip ?? "";
                    microchipDateCtrl.text = _backupMicrochipDate ?? "";
                    selectedDoctor = _backupDoctorId;

                    _editMicrochip = false;
                    _manualMicrochipEntry = false;
                    _isMicrochipScanned = false;
                    _microchipChanged = false;
                  });
                },
                child: const Text("CANCEL"),
              ),

              // OutlinedButton(
              //   onPressed: () {
              //     setState(() {
              //       _editMicrochip = false;
              //     });
              //   },
              //   child: const Text("CANCEL"),
              // ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),

                onPressed: (_microchipChanged && !_isSubmitting)
                    ? _saveMicrochipChanges
                    : null,

                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        "SAVE",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
              ),

              // ElevatedButton(
              //   onPressed: _saveMicrochipChanges,
              //   child: const Text("SAVE"),
              // ),
            ),
          ],
        ),
      ],
    );
  }

  Future<String?> imageUrlToHex(String imageUrl) async {
    try {
      // Download image bytes
      final response = await http.get(Uri.parse(imageUrl));

      if (response.statusCode == 200) {
        Uint8List bytes = response.bodyBytes;

        // Convert bytes → HEX
        final hex = bytes
            .map((b) => b.toRadixString(16).padLeft(2, '0'))
            .join();

        return hex;
      }

      return null;
    } catch (e) {
      print("Image URL to HEX Error: $e");
      return null;
    }
  }

  Future<void> _saveMicrochipChanges() async {
    if (microchipCtrl.text.length != 15) {
      Fluttertoast.showToast(msg: "Microchip must be 15 digits");
      return;
    }

    if (microchipDateCtrl.text.isEmpty) {
      Fluttertoast.showToast(msg: "Select microchip date");
      return;
    }

    if (selectedDoctor == null) {
      Fluttertoast.showToast(msg: "Select doctor");
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    String? finalPhotoHex;

    if (pickedImage != null) {
      // NEW IMAGE
      final bytes = await pickedImage!.readAsBytes();

      finalPhotoHex = bytes
          .map((b) => b.toRadixString(16).padLeft(2, '0'))
          .join();
    } else {
      // OLD IMAGE URL -> HEX
      finalPhotoHex = await imageUrlToHex(widget.pet["Photo"]) ?? "";
    }

    try {
      await PetdetailsUpdate().updatepetdetails(
        petid: widget.pet["PetID"],
        ownerid: widget.pet["OwnerID"],
        petname: widget.pet["PetName"],
        speciesID: int.parse(selectedSpecies!),
        breedID: int.parse(selectedBreed!),
        gender: widget.pet["Gender"],
        dob: widget.pet["DateOfBirth"],
        color: widget.pet["Color"],
        photo: finalPhotoHex,
        microchip: microchipCtrl.text,
        microchipdate: microchipDateCtrl.text,
        doctorID: int.parse(selectedDoctor!),
        status: "Y",
        flag: "M",
        weight: double.tryParse(widget.pet["Weight"]?.toString() ?? "0") ?? 0,
      );

      Fluttertoast.showToast(msg: "Microchip updated");
      setState(() {
        _editMicrochip = false;

        _backupMicrochip = null;
        _backupMicrochipDate = null;
        _backupDoctorId = null;

        _microchipChanged = false;

        widget.pet["Microchip"] = microchipCtrl.text;
        widget.pet["MicrochipDate"] = microchipDateCtrl.text;

        final doc = doctorList.firstWhere(
          (e) => e["DoctorID"].toString() == selectedDoctor,
          orElse: () => {},
        );

        widget.pet["DoctorName"] = doc["DoctorName"];
      });
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to update microchip");
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  // ---------------- PDF FIELD ----------------
  Widget _pdfField() {
    final isDark = Provider.of<ThemeNotifier>(context).isDark;
    final fileName = pickedPdfName ?? existingPdfName;
    final hasPdf = hasExistingPdf;

    // Detect file type if we have HEX
    String? fileType;
    if (pdfHex != null && pdfHex!.isNotEmpty) {
      fileType = _detectFileExtensionFromHex(pdfHex!);
    } else if (existingVaccineHex != null && existingVaccineHex!.isNotEmpty) {
      fileType = _detectFileExtensionFromHex(existingVaccineHex!);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: isDark
                  ? Color(0xFF1E293B).withOpacity(0.8)
                  : Colors.white.withOpacity(0.9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? Colors.white24 : Colors.grey.shade300,
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  fileType == 'pdf'
                      ? Icons.picture_as_pdf
                      : (fileType == 'jpg' ||
                            fileType == 'png' ||
                            fileType == 'jpeg')
                      ? Icons.image
                      : Icons.insert_drive_file,
                  color: hasPdf
                      ? (fileType == 'pdf' ? Colors.red : Colors.blue)
                      : Colors.grey,
                  size: 28,
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "VACCINATION DOCUMENT",
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white70 : Colors.grey.shade700,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Roboto',
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        fileName ?? "No file selected",
                        style: TextStyle(
                          fontSize: 15,
                          color: hasPdf
                              ? (isDark ? Colors.white : Colors.black)
                              : Colors.grey,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Roboto',
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (fileType != null && hasPdf)
                        Text(
                          fileType.toUpperCase(),
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark
                                ? Colors.white60
                                : Colors.grey.shade600,
                          ),
                        ),
                    ],
                  ),
                ),
                if (hasPdf)
                  IconButton(
                    onPressed: _viewFile,
                    icon: Icon(Icons.visibility, color: Colors.blue, size: 24),
                    tooltip: "View File",
                  ),
                if (canEditDoctor)
                  IconButton(
                    onPressed: _pickMedicalFile,
                    icon: Icon(Icons.upload_file, color: Colors.blue, size: 24),
                    tooltip: "Upload/Replace File",
                  ),
              ],
            ),
          ),

          if (!hasPdf)
            Padding(
              padding: const EdgeInsets.only(top: 8.0, left: 8.0),
              child: Text(
                "No documents to download",
                style: TextStyle(
                  color: Colors.grey,
                  fontStyle: FontStyle.italic,
                  fontFamily: 'Roboto',
                  fontSize: 13,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ---------------- PROFILE IMAGE WIDGET ----------------
  Widget _buildProfileImage() {
    final isDark = Provider.of<ThemeNotifier>(context).isDark;

    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 170,
          height: 170,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isDark ? Colors.blue.shade300 : Colors.blue,
              width: 3,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: ClipOval(
            child: (petPhotoUrl ?? "").isNotEmpty
                ? Image.network(
                    petPhotoUrl!,
                    fit: BoxFit.cover,
                    width: 170,
                    height: 170,
                    errorBuilder: (_, __, ___) {
                      return Container(
                        color: isDark
                            ? Colors.grey.shade800
                            : Colors.grey.shade200,
                        child: Icon(
                          Icons.pets,
                          size: 70,
                          color: isDark
                              ? Colors.grey.shade400
                              : Colors.grey.shade500,
                        ),
                      );
                    },
                  )
                : Container(
                    color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                    child: Icon(
                      Icons.pets,
                      size: 70,
                      color: isDark
                          ? Colors.grey.shade400
                          : Colors.grey.shade500,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Future<void> _scanMicrochipBarcode() async {
    if (!canEditDoctor) return;

    Fluttertoast.showToast(msg: "Opening barcode scanner");

    final String? scannedValue = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const MicrochipScannerScreen()),
    );

    // 🚫 user cancelled
    if (scannedValue == null) {
      Fluttertoast.showToast(msg: "Scan cancelled");
      return;
    }

    // ✅ ALLOW ONLY 15 DIGITS
    final cleaned = scannedValue.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');

    if (cleaned.length != 15) {
      Fluttertoast.showToast(
        msg: "Invalid microchip ID. Must be 15 digits.",
        gravity: ToastGravity.BOTTOM,
      );
      return;
    }

    // ✅ SET REAL SCANNED VALUE
    setState(() {
      microchipCtrl.text = cleaned;
      _isMicrochipScanned = true;
      _manualMicrochipEntry = false;
    });

    Fluttertoast.showToast(
      msg: "Microchip scanned successfully",
      gravity: ToastGravity.BOTTOM,
    );
  }

  // ---------------- BUILD ----------------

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

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: gradient),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: const Text(
              "PET DETAILS",
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontFamily: 'Roboto',
                fontSize: 20,
                letterSpacing: 0.8,
              ),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
          ),

          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // ================= PROFILE IMAGE =================
                _buildProfileImage(),
                const SizedBox(height: 24),

                // ================= PERSONAL DETAILS =================
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.black.withOpacity(0.2)
                        : Colors.white.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark ? Colors.white12 : Colors.grey.shade200,
                    ),
                  ),
                  child: Column(
                    children: [
                      _field("PET NAME", nameCtrl, false),
                      _field(
                        "SPECIES",
                        TextEditingController(text: widget.pet["SpeciesName"]),
                        false,
                      ),
                      _field(
                        "BREED",
                        TextEditingController(text: widget.pet["BreedName"]),
                        false,
                      ),
                      _field("GENDER", genderCtrl, false),
                      _field("DATE OF BIRTH", dobCtrl, false),
                      _field("WEIGHT(in kg)", weightCtrl, false),
                      _field("COLOR", colorCtrl, false),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ================= MICROCHIP DETAILS =================
                // Container(
                //   margin: const EdgeInsets.only(bottom: 16),
                //   decoration: BoxDecoration(
                //     color: isDark
                //         ? const Color(0xFF1E293B).withOpacity(0.85)
                //         : Colors.white.withOpacity(0.95),
                //     borderRadius: BorderRadius.circular(16),
                //     border: Border.all(
                //       color: isDark ? Colors.white24 : Colors.grey.shade300,
                //     ),
                //   ),
                //   child: ExpansionTile(
                //     leading: const Icon(Icons.qr_code, color: Colors.blue),
                //     title: const Text(
                //       "MICROCHIP DETAILS",
                //       style: TextStyle(
                //         fontWeight: FontWeight.w700,
                //         letterSpacing: 0.6,
                //       ),
                //     ),
                //     childrenPadding: const EdgeInsets.all(16),
                //     children: [
                //       _infoRow(
                //         "Microchip Number",
                //         microchipCtrl.text.isEmpty
                //             ? "N/A"
                //             : microchipCtrl.text,
                //         isDark,
                //       ),
                //       _infoRow(
                //         "Microchip Date",
                //         microchipDateCtrl.text.isEmpty
                //             ? "N/A"
                //             : microchipDateCtrl.text,
                //         isDark,
                //       ),
                //       _infoRow(
                //         "Microchipped By",
                //         widget.pet["DoctorName"] != null
                //             ? "DR. ${widget.pet["DoctorName"]}"
                //             : "N/A",
                //         isDark,
                //       ),
                //     ],
                //   ),
                // ),
                _microchipExpansionTile(isDark),

                // ================= VACCINATION DETAILS =================
                // Container(
                //   margin: const EdgeInsets.only(bottom: 30),
                //   decoration: BoxDecoration(
                //     color: isDark
                //         ? const Color(0xFF1E293B).withOpacity(0.85)
                //         : Colors.white.withOpacity(0.95),
                //     borderRadius: BorderRadius.circular(16),
                //     border: Border.all(
                //       color: isDark ? Colors.white24 : Colors.grey.shade300,
                //     ),
                //   ),
                //   child: ExpansionTile(
                //     leading: const Icon(Icons.vaccines, color: Colors.blue),
                //     title: const Text(
                //       "VACCINATION DETAILS",
                //       style: TextStyle(
                //         fontWeight: FontWeight.w700,
                //         letterSpacing: 0.6,
                //       ),
                //     ),
                //     childrenPadding: const EdgeInsets.all(8),
                //     children: [
                //       _vaccineFileSection(isDark), // existing read-only widget
                //     ],
                //   ),
                // ),
                _vaccinationExpansionTile(isDark),
                _insuranceExpansionTile(isDark),
                _medicalHistoryExpansionTile(isDark),
              ],
            ),
          ),
        ),
      ),
    );
  }

  ///vaccination tile
  ///
  Widget _vaccinationExpansionTile(bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 30),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1E293B).withOpacity(0.85)
            : Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white24 : Colors.grey.shade300,
        ),
      ),
      child: ExpansionTile(
        leading: const Icon(Icons.vaccines, color: Colors.blue),
        title: const Text(
          "VACCINATION DETAILS",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        childrenPadding: const EdgeInsets.all(16),
        children: [
          if (vaccinationHistory.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                "No vaccination details",
                style: TextStyle(color: Colors.grey),
              ),
            ),

          // 🔹 Existing vaccinations
          for (final v in vaccinationHistory) _vaccinationCard(v, isDark),

          const SizedBox(height: 12),

          if (!_addVaccination)
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text("ADD NEW VACCINE"),
                onPressed: () {
                  setState(() {
                    _addVaccination = true;

                    _newVaccDateCtrl.text = _todayFormatted();
                    _newVaccExpiryCtrl.text = _todayFormatted();

                    _newSelectedDoctor = _doctorId?.toString();
                  });
                },
              ),
            ),

          if (_addVaccination) _addVaccinationForm(isDark),
        ],
      ),
    );
  }

  Widget _vaccinationCard(Map<String, dynamic> v, bool isDark) {
    final String? hex = v["PdfHex"];
    final bool hasFile = hex != null && hex.trim().isNotEmpty;
    final ext = hasFile ? _detectFileExtensionFromHex(hex!) : null;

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
          _infoRow("Vaccine", v["VaccinationName"], isDark),
          _infoRow("Date", v["VaccinationDate"], isDark),
          _infoRow("Expiry", v["VaccinationExpiryDate"], isDark),
          _infoRow("Doctor", "DR. ${v["VaccinatedBy"]}", isDark),

          const SizedBox(height: 8),

          if (hasFile)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                icon: Icon(
                  ext == 'pdf' ? Icons.picture_as_pdf : Icons.image,
                  color: ext == 'pdf' ? Colors.red : Colors.blue,
                ),
                label: Text(ext == 'pdf' ? "VIEW PDF" : "VIEW IMAGE"),
                onPressed: () async {
                  try {
                    final bytes = Uint8List.fromList(
                      List.generate(
                        hex.length ~/ 2,
                        (i) => int.parse(
                          hex.substring(i * 2, i * 2 + 2),
                          radix: 16,
                        ),
                      ),
                    );

                    final dir = await getTemporaryDirectory();
                    final file = File(
                      "${dir.path}/vaccination_${DateTime.now().millisecondsSinceEpoch}.$ext",
                    );

                    await file.writeAsBytes(bytes, flush: true);
                    await OpenFile.open(file.path);
                  } catch (e) {
                    Fluttertoast.showToast(msg: "Unable to open file");
                  }
                },
              ),
            ),
        ],
      ),
    );
  }

  void _resetNewVaccinationForm() {
    _newSelectedVaccine = null;
    _newVaccDateCtrl.clear();
    _newVaccExpiryCtrl.clear();
    _newSelectedDoctor = null;

    pdfHex = null;
    pickedPdfName = null;
    hasExistingPdf = false;
  }

  Widget _addVaccinationForm(bool isDark) {
    //
    return Column(
      children: [
        _dropdown(
          "VACCINE NAME",
          _newSelectedVaccine,
          vaccineList,
          "VaccinationCode",
          "VaccinationName",
          true,
          (v) => setState(() => _newSelectedVaccine = v),
        ),

        _field(
          "VACCINATION DATE",
          _newVaccDateCtrl,
          true,
          showDatePicker: true,
          pickerContext: context,
        ),

        _field(
          "EXPIRY DATE",
          _newVaccExpiryCtrl,
          true,
          showDatePicker: true,
          pickerContext: context,
        ),

        _dropdown(
          "DOCTOR",
          _newSelectedDoctor,
          doctorList,
          "DoctorID",
          "DoctorName",
          true,
          (v) => setState(() => _newSelectedDoctor = v),
        ),

        _pdfField(), // reuse existing picker

        const SizedBox(height: 16),

        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  setState(() {
                    _resetNewVaccinationForm();
                    _addVaccination = false;
                  });
                },
                child: const Text("CANCEL"),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),

                onPressed: _isSubmitting ? null : _saveNewVaccination,

                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        "SAVE",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _saveNewVaccination() async {
    setState(() {
      _isSubmitting = true;
    });

    if (_newSelectedVaccine == null ||
        _newVaccDateCtrl.text.isEmpty ||
        _newVaccExpiryCtrl.text.isEmpty ||
        _newSelectedDoctor == null ||
        pdfHex == null) {
      Fluttertoast.showToast(msg: "Please complete all fields");

      setState(() {
        _isSubmitting = false;
      });

      return;
    }

    try {
      final response = await Vaccinationregistration().vaccinedocument(
        petid: widget.pet["PetID"],
        ownerid: widget.pet["OwnerID"],
        petname: widget.pet["PetName"],
        vaccinationPhotoHex: pdfHex!,
        vaccinationdate: _newVaccDateCtrl.text,
        VaccinationExpiryDate: _newVaccExpiryCtrl.text,
        vaccinationId: int.parse(_newSelectedVaccine!),
        VaccinationBy: int.parse(_newSelectedDoctor!),
        flag: "V",
      );

      final message = response["OutPutResult"]?.toString().trim() ?? "";

      logger.i("Vaccination API message: $message");

      final msg = message.toLowerCase();

      if (msg.contains("vaccination date") && msg.contains("previous")) {
        Fluttertoast.showToast(msg: message);
        return;
      }

      if (message.toLowerCase().contains("already exists")) {
        Fluttertoast.showToast(msg: message);
        return;
      }

      setState(() {
        vaccinationHistory.add({
          "VaccinationName": vaccineList.firstWhere(
            (e) => e["VaccinationCode"].toString() == _newSelectedVaccine,
          )["VaccinationName"],

          "VaccinationDate": _newVaccDateCtrl.text,

          "VaccinationExpiryDate": _newVaccExpiryCtrl.text,

          "VaccinatedBy": doctorList.firstWhere(
            (e) => e["DoctorID"].toString() == _newSelectedDoctor,
          )["DoctorName"],

          "PdfHex": pdfHex,
        });

        _resetNewVaccinationForm();

        _addVaccination = false;
      });

      Fluttertoast.showToast(
        msg: message.isEmpty ? "Vaccination added" : message,
      );
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to save vaccination");
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Widget _vaccineFileSection(bool isDark) {
    // final bool hasFile =
    //     existingVaccineHex != null && existingVaccineHex!.trim().isNotEmpty;

    final String? hex = existingVaccineHex;
    final bool hasFile = hex != null && hex.trim().isNotEmpty;

    // final String vaccDate =
    // (vaccDateCtrl.text.isNotEmpty) ? vaccDateCtrl.text : "N/A";

    final String vaccineName = vaccNameCtrl.text.isNotEmpty
        ? vaccNameCtrl.text
        : "N/A";

    final String vaccineDate = vaccDateCtrl.text.isNotEmpty
        ? vaccDateCtrl.text
        : "N/A";

    final String vaccineExpiry = vaccexpdateCtrl.text.isNotEmpty
        ? vaccexpdateCtrl.text
        : "N/A";

    final String vaccinatedBy = widget.pet["DoctorName"] != null
        ? "DR. ${widget.pet["DoctorName"]}"
        : "N/A";

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "VACCINATION DETAILS",
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),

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
              _infoRow("Vaccine Name", vaccineName, isDark),
              _infoRow("Vaccination Date", vaccineDate, isDark),
              _infoRow("Vaccinated By", vaccinatedBy, isDark),
              _infoRow("Expiry Date", vaccineExpiry, isDark),

              const SizedBox(height: 12),
              Divider(color: isDark ? Colors.white24 : Colors.grey.shade300),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.picture_as_pdf,
                    color: hasFile ? Colors.red : Colors.grey,
                  ),
                  const SizedBox(width: 12),

                  Expanded(
                    child: Text(
                      hasFile ? "Vaccination Certificate.pdf" : "N/A",
                      style: TextStyle(
                        color: hasFile
                            ? (isDark ? Colors.white : Colors.black)
                            : Colors.grey,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  if (hasFile)
                    IconButton(
                      icon: const Icon(Icons.download, color: Colors.blue),
                      onPressed: () async {
                        final file = await _hexToPdfFile(hex!);
                        OpenFile.open(file.path);
                      },
                    ),
                ],
              ),

              const SizedBox(height: 12),
              Divider(color: isDark ? Colors.white24 : Colors.grey.shade300),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _openPdfFromHex(String hex) async {
    try {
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

      await OpenFile.open(file.path);
    } catch (e) {
      Fluttertoast.showToast(msg: "Unable to open PDF");
      debugPrint("PDF OPEN ERROR: $e");
    }
  }

  Future<void> _loadInsuranceData() async {
    setState(() {
      _loadingInsurance = true;
    });

    try {
      insuranceMasterList = await InsuranceService().getInsuranceList();

      final list = await PetInsuranceInfoService().getPetInsuranceInfo(
        petId: widget.pet["PetID"],
      );

      insuranceHistory = list.map((e) {
        return {
          "InsuranceName": e["InsuranceName"],
          "InsuranceExpiryDate": e["InsuranceExpiryDate"],
          "Insurance": e["Insurance"], // HEX
        };
      }).toList();
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to load insurance details");
    } finally {
      setState(() => _loadingInsurance = false);
    }
  }

  ///insurance
  Widget _insuranceExpansionTile(bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 22),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1E293B).withOpacity(0.85)
            : Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white24 : Colors.grey.shade300,
        ),
      ),
      child: ExpansionTile(
        leading: const Icon(Icons.policy, color: Colors.blue),
        title: const Text(
          "INSURANCE DETAILS",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        onExpansionChanged: (expanded) {
          if (expanded) _loadInsuranceData(); // load when opened
        },
        childrenPadding: const EdgeInsets.all(16),
        children: [
          if (_loadingInsurance)
            const Padding(
              padding: EdgeInsets.all(12),
              child: CircularProgressIndicator(),
            ),

          if (!_loadingInsurance && insuranceHistory.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                "No insurance records found",
                style: TextStyle(color: Colors.grey),
              ),
            ),

          for (final ins in insuranceHistory) _insuranceCard(ins, isDark),
        ],
      ),
    );
  }

  /*
  Widget _insuranceCard(Map<String, dynamic> ins, bool isDark) {
    final String? hex = ins["Insurance"]?.toString();

    final bool hasPdf =
        hex != null && hex.trim().isNotEmpty;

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
          _infoRow("Insurance", ins["InsuranceName"] ?? "N/A", isDark),
          _infoRow("Expiry Date", ins["InsuranceExpiryDate"] ?? "N/A", isDark),

          if (hasPdf)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                icon: const Icon(Icons.picture_as_pdf, color: Colors.red),
                label: const Text("VIEW PDF"),
                onPressed: () => _openPdfFromHex(hex),
              ),
            ),
        ],
      ),
    );
  }
*/

  Widget _insuranceCard(Map<String, dynamic> ins, bool isDark) {
    final String? hex = ins["Insurance"]?.toString();
    final bool hasFile = hex != null && hex.trim().isNotEmpty;
    final ext = hasFile ? _detectFileExtensionFromHex(hex!) : null;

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
          _infoRow("Insurance", ins["InsuranceName"] ?? "N/A", isDark),
          _infoRow("Expiry Date", ins["InsuranceExpiryDate"] ?? "N/A", isDark),

          if (hasFile)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                icon: Icon(
                  ext == 'pdf' ? Icons.picture_as_pdf : Icons.image,
                  color: ext == 'pdf' ? Colors.red : Colors.blue,
                ),
                label: Text(ext == 'pdf' ? "VIEW PDF" : "VIEW IMAGE"),
                onPressed: () async {
                  try {
                    final bytes = Uint8List.fromList(
                      List.generate(
                        hex.length ~/ 2,
                        (i) => int.parse(
                          hex.substring(i * 2, i * 2 + 2),
                          radix: 16,
                        ),
                      ),
                    );

                    final dir = await getTemporaryDirectory();
                    final file = File(
                      "${dir.path}/insurance_${DateTime.now().millisecondsSinceEpoch}.$ext",
                    );

                    await file.writeAsBytes(bytes, flush: true);
                    await OpenFile.open(file.path);
                  } catch (e) {
                    Fluttertoast.showToast(msg: "Unable to open file");
                  }
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _medicalHistoryExpansionTile(bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 22),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1E293B).withOpacity(0.85)
            : Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white24 : Colors.grey.shade300,
        ),
      ),
      child: ExpansionTile(
        leading: const Icon(Icons.medical_services, color: Colors.blue),
        title: const Text(
          "MEDICAL HISTORY",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        onExpansionChanged: (expanded) {
          if (expanded) _loadMedicalHistory();
        },
        childrenPadding: const EdgeInsets.all(16),
        children: [
          if (_loadingMedical)
            const Padding(
              padding: EdgeInsets.all(12),
              child: CircularProgressIndicator(),
            ),

          if (!_loadingMedical && medicalHistory.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                "No medical history found",
                style: TextStyle(color: Colors.grey),
              ),
            ),

          for (final m in medicalHistory) _medicalHistoryCard(m, isDark),
        ],
      ),
    );
  }

  Widget _medicalHistoryCard(Map<String, dynamic> m, bool isDark) {
    final String? hex = m["Prescription"]?.toString();
    final bool hasFile = hex != null && hex.trim().isNotEmpty;
    final ext = hasFile ? _detectFileExtensionFromHex(hex!) : null;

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
          _infoRow("Treatment Date", m["TreatmentDate"] ?? "N/A", isDark),
          _infoRow("Remark", m["Remark"] ?? "N/A", isDark),

          if (hasFile)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                icon: Icon(
                  ext == 'pdf' ? Icons.picture_as_pdf : Icons.image,
                  color: ext == 'pdf' ? Colors.red : Colors.blue,
                ),
                label: Text(ext == 'pdf' ? "VIEW PDF" : "VIEW IMAGE"),
                onPressed: () async {
                  try {
                    final bytes = Uint8List.fromList(
                      List.generate(
                        hex.length ~/ 2,
                        (i) => int.parse(
                          hex.substring(i * 2, i * 2 + 2),
                          radix: 16,
                        ),
                      ),
                    );

                    final dir = await getTemporaryDirectory();
                    final file = File(
                      "${dir.path}/medical_${DateTime.now().millisecondsSinceEpoch}.$ext",
                    );

                    await file.writeAsBytes(bytes, flush: true);
                    await OpenFile.open(file.path);
                  } catch (e) {
                    Fluttertoast.showToast(msg: "Unable to open file");
                  }
                },
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _loadMedicalHistory() async {
    setState(() {
      _loadingMedical = true;
    });

    try {
      final list = await PetMedicalService().getPetMedicalHistory(
        petId: widget.pet["PetID"],
      );

      medicalHistory = list.map((e) {
        return {
          "TreatmentDate": e["TreatmentDate"],
          "Remark": e["Remark"],
          "Prescription": e["Prescription"], // HEX (pdf / image)
        };
      }).toList();
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to load medical history");
    } finally {
      setState(() => _loadingMedical = false);
    }
  }

  Widget _infoRow(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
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

  Widget _readonlyVaccineFileField() {
    final isDark = Provider.of<ThemeNotifier>(context).isDark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        tileColor: isDark
            ? const Color(0xFF1E293B).withOpacity(0.8)
            : Colors.white.withOpacity(0.9),
        leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
        title: const Text(
          "VACCINE DOCUMENT",
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(existingPdfName ?? "vaccination_document.pdf"),
        trailing: IconButton(
          icon: const Icon(Icons.download, color: Colors.blue),
          onPressed: _viewFile,
        ),
      ),
    );
  }

  Widget _vaccineEditWithExistingPdf() {
    final isDark = Provider.of<ThemeNotifier>(context).isDark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _field("VACCINE NAME", vaccNameCtrl, canEditDoctor),

        const SizedBox(height: 8),

        ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          tileColor: isDark
              ? const Color(0xFF1E293B).withOpacity(0.8)
              : Colors.white.withOpacity(0.9),
          leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
          title: const Text(
            "Existing Vaccine Document",
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          trailing: IconButton(
            icon: const Icon(Icons.download, color: Colors.blue),
            onPressed: _viewFile,
          ),
        ),

        const SizedBox(height: 12),

        _pdfField(), // upload new pdf (replace)
      ],
    );
  }

  @override
  void dispose() {
    _microchipFocusNode.dispose();
    super.dispose();
  }
}

class MicrochipScannerScreen extends StatefulWidget {
  const MicrochipScannerScreen({super.key});

  @override
  State<MicrochipScannerScreen> createState() => _MicrochipScannerScreenState();
}

class _MicrochipScannerScreenState extends State<MicrochipScannerScreen> {
  bool _hasDetected = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("Scan Microchip"),
        backgroundColor: Colors.black,
      ),
      body: Stack(
        children: [
          // 📷 CAMERA
          MobileScanner(
            fit: BoxFit.cover,
            onDetect: (capture) {
              if (_hasDetected) return;
              _hasDetected = true;

              final barcode = capture.barcodes.first;
              final value = barcode.rawValue;

              if (value == null || value.isEmpty) {
                _hasDetected = false;
                return;
              }

              Future.microtask(() {
                Navigator.pop(context, value);
              });
            },
          ),

          // 🪟 OVERLAY + LENS
          _ScannerOverlay(),
        ],
      ),
    );
  }
}

class _ScannerOverlay extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    // 🎯 Lens size (horizontal)
    const double lensHeight = 90;
    const double lensWidthFactor = 0.85;

    final double lensWidth = size.width * lensWidthFactor;
    final double lensTop = (size.height - lensHeight) / 2;

    return Stack(
      children: [
        // 🔲 DARK OVERLAY
        ColorFiltered(
          colorFilter: ColorFilter.mode(
            Colors.black.withOpacity(0.6),
            BlendMode.srcOut,
          ),
          child: Stack(
            children: [
              Container(
                width: size.width,
                height: size.height,
                color: Colors.black,
              ),
              Positioned(
                top: lensTop,
                left: (size.width - lensWidth) / 2,
                child: Container(
                  width: lensWidth,
                  height: lensHeight,
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),

        // 🟦 LENS BORDER
        Positioned(
          top: lensTop,
          left: (size.width - lensWidth) / 2,
          child: Container(
            width: lensWidth,
            height: lensHeight,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blueAccent, width: 2),
            ),
          ),
        ),

        // 📝 HELP TEXT
        Positioned(
          top: lensTop - 40,
          left: 0,
          right: 0,
          child: const Text(
            "Align the barcode inside the box",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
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
