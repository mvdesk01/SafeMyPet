import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:flutter/foundation.dart' show debugPrint;

/*
class PetCertificateService {
  const PetCertificateService._();

  static const String fixedQrUrl =
      "http://m-techinnovations.co.in/AnimalTag/Masters/Index";

  // ---------------------------------------------------------------------
  // PUBLIC ENTRY POINT
  // ---------------------------------------------------------------------

  static Future<void> generate({
    required Map<String, dynamic> pet,
    required String? ownerName,
    required String? ownerMobile,
    required List<Map<String, dynamic>> medicalHistory,
    required List<Map<String, dynamic>> doctorList,
  }) async {
    try {
      final petPhotoBytes = await _fetchPetPhoto(pet["Photo"]?.toString());

      final pdfBytes = await _buildPdf(
        pet: pet,
        ownerName: _valueOrNotAvailable(ownerName),
        ownerMobile: _valueOrNotAvailable(ownerMobile),
        medicalHistory: medicalHistory,
        doctorList: doctorList,
        petPhotoBytes: petPhotoBytes,
      );

      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdfBytes,
      );
    } catch (e) {
      debugPrint("Pet certificate generation error: $e");
      rethrow;
    }
  }

  /// Downloads the pet's photo, if any, with a timeout so a slow/broken
  /// image host never stalls certificate generation.
  static Future<Uint8List?> _fetchPetPhoto(String? photo) async {
    if (photo == null || photo.trim().isEmpty || !photo.startsWith("http")) {
      return null;
    }

    try {
      final response = await http
          .get(Uri.parse(photo))
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        return response.bodyBytes;
      }
    } catch (e) {
      debugPrint("Pet certificate photo error: $e");
    }
    return null;
  }

  // ---------------------------------------------------------------------
  // PDF BUILD
  // ---------------------------------------------------------------------

  static Future<Uint8List> _buildPdf({
    required Map<String, dynamic> pet,
    required String ownerName,
    required String ownerMobile,
    required List<Map<String, dynamic>> medicalHistory,
    required List<Map<String, dynamic>> doctorList,
    required Uint8List? petPhotoBytes,
  }) async {
    // The pdf package's default base font (Helvetica) has no Unicode
    // glyph support, so names/values containing accented or non-Latin
    // characters render as boxes and log warnings. Noto Sans covers a
    // very wide Unicode range, so we load it once and set it as the
    // document theme.
    final pdf = pw.Document(theme: await _loadTheme());

    final petDetails = <_Field>[
      _Field("Pet Name", _valueOrNotAvailable(pet["PetName"])),
      _Field("Species", _valueOrNotAvailable(pet["SpeciesName"])),
      _Field("Breed", _valueOrNotAvailable(pet["BreedName"])),
      _Field("Gender", _formatGender(pet["Gender"])),
      _Field("Date of Birth", _valueOrNotAvailable(pet["DateOfBirth"])),
      _Field("Color", _valueOrNotAvailable(pet["Color"])),
      _Field("Weight", _formatWeight(pet["Weight"])),
    ];

    final ownerDetails = <_Field>[
      _Field("Owner Name", ownerName),
      _Field("Mobile Number", ownerMobile),
    ];

    final microchipDetails = <_Field>[
      _Field("Microchip Number", _valueOrNotAvailable(pet["Microchip"])),
      _Field("Microchip Date", _valueOrNotAvailable(pet["MicrochipDate"])),
    ];

    final petImage =
    (petPhotoBytes != null && petPhotoBytes.isNotEmpty)
        ? pw.MemoryImage(petPhotoBytes)
        : null;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(32, 24, 32, 24),
        header: (context) => _buildHeader(),
        footer: (context) => _buildFooter(context),
        build: (context) => [
          _buildTitleBlock(petImage),
          pw.SizedBox(height: _Spacing.section),
          _sectionHeader("Pet Details"),
          _detailGrid(petDetails),
          pw.SizedBox(height: _Spacing.section),
          _sectionHeader("Owner Details"),
          _detailGrid(ownerDetails),
          pw.SizedBox(height: _Spacing.section),
          _sectionHeader("Microchip Details"),
          _detailGrid(microchipDetails),
          pw.SizedBox(height: _Spacing.section),
          _sectionHeader("Medical History"),
          pw.SizedBox(height: 10),
          ..._buildMedicalHistory(medicalHistory, doctorList),
          pw.SizedBox(height: 22),
          _buildVerificationBlock(_getQrUrl(pet)),
          pw.SizedBox(height: 18),
          _buildDisclaimer(),
        ],
      ),
    );

    return pdf.save();
  }

  static String _getQrUrl(Map<String, dynamic> pet) => fixedQrUrl;

  /// Fetches Noto Sans (regular/bold/italic) so all text — including
  /// accented characters, regional scripts, etc. — renders correctly
  /// instead of falling back to the non-Unicode default Helvetica.
  static Future<pw.ThemeData> _loadTheme() async {
    final regular = await PdfGoogleFonts.notoSansRegular();
    final bold = await PdfGoogleFonts.notoSansBold();
    final italic = await PdfGoogleFonts.notoSansItalic();

    return pw.ThemeData.withFont(
      base: regular,
      bold: bold,
      italic: italic,
    );
  }

  // ---------------------------------------------------------------------
  // TITLE / EMBLEM BLOCK
  // ---------------------------------------------------------------------

  static pw.Widget _buildTitleBlock(pw.MemoryImage? petImage) {
    return pw.Column(
      children: [
        pw.SizedBox(height: 4),
        pw.Text(
          "PET REGISTRATION CERTIFICATE",
          style: pw.TextStyle(
            fontSize: 20,
            fontWeight: pw.FontWeight.bold,
            color: _Palette.navy,
            letterSpacing: 1.2,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          "OFFICIAL DIGITAL RECORD OF PET REGISTRATION",
          style: pw.TextStyle(
            fontSize: 8,
            color: _Palette.gold,
            fontWeight: pw.FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        pw.SizedBox(height: 10),
        pw.Container(width: 90, height: 2, color: _Palette.gold),
        pw.SizedBox(height: 18),
        _buildPortrait(petImage),
      ],
    );
  }

  static pw.Widget _buildPortrait(pw.MemoryImage? petImage) {
    const size = 118.0;
    return pw.Center(
      child: pw.Container(
        width: size,
        height: size,
        padding: const pw.EdgeInsets.all(4),
        decoration: pw.BoxDecoration(
          shape: pw.BoxShape.circle,
          border: pw.Border.all(color: _Palette.gold, width: 2.2),
          color: PdfColors.white,
        ),
        child: pw.ClipOval(
          child: petImage != null
              ? pw.Image(petImage, fit: pw.BoxFit.cover)
              : pw.Container(
            color: _Palette.paleNavy,
            child: pw.Center(
              child: pw.Text(
                "NO\nPHOTO",
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: 9,
                  color: _Palette.muted,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // SECTIONS
  // ---------------------------------------------------------------------

  static pw.Widget _sectionHeader(String title) {
    return pw.Row(
      children: [
        pw.Container(width: 4, height: 16, color: _Palette.gold),
        pw.SizedBox(width: 8),
        pw.Text(
          title.toUpperCase(),
          style: pw.TextStyle(
            fontSize: 11.5,
            fontWeight: pw.FontWeight.bold,
            color: _Palette.navy,
            letterSpacing: 0.8,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: pw.Container(height: 0.8, color: _Palette.border),
        ),
      ],
    );
  }

  /// Renders a set of label/value pairs as a clean two-column grid,
  /// wrapping to a new row every two fields.
  static pw.Widget _detailGrid(List<_Field> fields) {
    final rows = <pw.TableRow>[];
    for (var i = 0; i < fields.length; i += 2) {
      final left = fields[i];
      final right = (i + 1 < fields.length) ? fields[i + 1] : null;
      rows.add(
        pw.TableRow(
          children: [
            _fieldCell(left),
            right != null ? _fieldCell(right) : pw.SizedBox(),
          ],
        ),
      );
    }

    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 10),
      child: pw.Table(
        columnWidths: const {0: pw.FlexColumnWidth(), 1: pw.FlexColumnWidth()},
        children: rows,
      ),
    );
  }

  static pw.Widget _fieldCell(_Field field) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(right: 14, bottom: 10),
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: pw.BoxDecoration(
          color: _Palette.paleNavy,
          borderRadius: pw.BorderRadius.circular(4),
          border: pw.Border.all(color: _Palette.border, width: 0.6),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              field.label.toUpperCase(),
              style: pw.TextStyle(
                fontSize: 7,
                color: _Palette.muted,
                fontWeight: pw.FontWeight.bold,
                letterSpacing: 0.6,
              ),
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              field.value,
              style: pw.TextStyle(
                fontSize: 10,
                color: _Palette.textDark,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // MEDICAL HISTORY
  // ---------------------------------------------------------------------

  static List<pw.Widget> _buildMedicalHistory(
      List<Map<String, dynamic>> medicalHistory,
      List<Map<String, dynamic>> doctorList,
      ) {
    if (medicalHistory.isEmpty) {
      return [_medicalCard(index: null, fields: const [
        _Field("Treatment", "Not Available"),
        _Field("Treatment Date", "Not Available"),
        _Field("Doctor Name", "Not Available"),
      ])];
    }

    return List.generate(medicalHistory.length, (i) {
      final medical = medicalHistory[i];

      // TreatmentName is preferred; some records only carry Diagnosis.
      final treatment = _valueOrNotAvailable(
        medical["TreatmentName"] ?? medical["Diagnosis"],
      );
      final treatmentDate = _valueOrNotAvailable(medical["TreatmentDate"]);
      final doctorId = _parseDoctorId(medical["DoctorID"]);
      final doctorName = _getDoctorName(doctorId, doctorList);

      return _medicalCard(
        index: i + 1,
        fields: [
          _Field("Treatment", treatment),
          _Field("Treatment Date", treatmentDate),
          _Field("Doctor Name", doctorName),
        ],
      );
    });
  }

  static pw.Widget _medicalCard({
    required int? index,
    required List<_Field> fields,
  }) {
    // NOTE: a stretch-aligned Row with an undimensioned side bar was used
    // here previously, but it makes the row's height depend on its own
    // children while also asking a child to stretch to that height — a
    // circular dependency that the pdf package resolves to Infinity and
    // then throws "won't fit into the page". An asymmetric left border
    // gives the same accent-bar look without that ambiguity.
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 10),
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        // NOTE: no borderRadius here — the pdf package only allows a
        // borderRadius when every side of the Border is identical, and
        // this card intentionally uses a thicker/differently-colored
        // left side for the gold accent, so corners stay square.
        color: PdfColors.white,
        border: pw.Border(
          top: pw.BorderSide(color: _Palette.border, width: 0.7),
          right: pw.BorderSide(color: _Palette.border, width: 0.7),
          bottom: pw.BorderSide(color: _Palette.border, width: 0.7),
          left: pw.BorderSide(color: _Palette.gold, width: 4),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          if (index != null) ...[
            pw.Container(
              width: 20,
              height: 20,
              alignment: pw.Alignment.center,
              decoration: pw.BoxDecoration(
                color: _Palette.paleNavy,
                shape: pw.BoxShape.circle,
              ),
              child: pw.Text(
                "$index",
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: _Palette.navy,
                ),
              ),
            ),
            pw.SizedBox(width: 10),
          ],
          pw.Expanded(
            child: pw.Wrap(
              spacing: 18,
              runSpacing: 6,
              children: fields
                  .map(
                    (f) => pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      f.label.toUpperCase(),
                      style: pw.TextStyle(
                        fontSize: 6.5,
                        color: _Palette.muted,
                        fontWeight: pw.FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      f.value,
                      style: pw.TextStyle(
                        fontSize: 9.5,
                        color: _Palette.textDark,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // VERIFICATION / QR
  // ---------------------------------------------------------------------

  static pw.Widget _buildVerificationBlock(String url) {
    return pw.Center(
      child: pw.Container(
        width: 92,
        height: 92,
        padding: const pw.EdgeInsets.all(6),
        decoration: pw.BoxDecoration(
          color: PdfColors.white,
          border: pw.Border.all(color: _Palette.border, width: 0.8),
          borderRadius: pw.BorderRadius.circular(4),
        ),
        child: pw.BarcodeWidget(
          barcode: pw.Barcode.qrCode(),
          data: url,
          drawText: false,
        ),
      ),
    );
  }

  static pw.Widget _buildDisclaimer() {
    return pw.Center(
      child: pw.Text(
        "This certificate is digitally generated from the pet information "
            "available in SafeMyPet and requires no physical signature.",
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          fontSize: 7.5,
          color: _Palette.muted,
          fontStyle: pw.FontStyle.italic,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // HEADER / FOOTER
  // ---------------------------------------------------------------------

  static pw.Widget _buildHeader() {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: _Palette.navy, width: 1.4),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Container(
            width: 26,
            height: 26,
            alignment: pw.Alignment.center,
            decoration: const pw.BoxDecoration(
              color: _Palette.navy,
              shape: pw.BoxShape.circle,
            ),
            child: pw.Text(
              "SP",
              style: pw.TextStyle(
                color: PdfColors.white,
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.SizedBox(width: 8),
          pw.Text(
            "SafeMyPet",
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: _Palette.navy,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildFooter(pw.Context context) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: _Palette.border, width: 0.8)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            "Generated by SafeMyPet",
            style: pw.TextStyle(fontSize: 7.5, color: _Palette.muted),
          ),
          pw.Text(
            "Page ${context.pageNumber} of ${context.pagesCount}",
            style: pw.TextStyle(fontSize: 7.5, color: _Palette.muted),
          ),
        ],
      ),
    );
  }

  static String _valueOrNotAvailable(dynamic value) {
    if (value == null) return "Not Available";
    final text = value.toString().trim();
    if (text.isEmpty ||
        text.toLowerCase() == "null" ||
        text.toLowerCase() == "n/a") {
      return "Not Available";
    }
    return text;
  }

  static String _formatGender(dynamic value) {
    if (value == null) return "Not Available";
    switch (value.toString().trim().toUpperCase()) {
      case "M":
      case "MALE":
        return "Male";
      case "F":
      case "FEMALE":
        return "Female";
      default:
        return "Not Available";
    }
  }

  static String _formatWeight(dynamic value) {
    if (value == null) return "Not Available";
    final weight = double.tryParse(value.toString());
    if (weight == null) return "Not Available";
    return weight % 1 == 0 ? "${weight.toInt()} KG" : "$weight KG";
  }

  static int? _parseDoctorId(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    return int.tryParse(value.toString());
  }

  static String _getDoctorName(
      int? doctorId,
      List<Map<String, dynamic>> doctorList,
      ) {
    if (doctorId == null) return "Not Available";
    for (final doctor in doctorList) {
      if (doctor["DoctorID"].toString() == doctorId.toString()) {
        return _valueOrNotAvailable(doctor["DoctorName"]);
      }
    }
    return "Not Available";
  }
}

class _Field {
  final String label;
  final String value;
  const _Field(this.label, this.value);
}

class _Spacing {
  static const double section = 20;
}

class _Palette {
  static const navy = PdfColor.fromInt(0xFF0B2E52);
  static const paleNavy = PdfColor.fromInt(0xFFF0F4F9);
  static const gold = PdfColor.fromInt(0xFFC9A227);
  static const border = PdfColor.fromInt(0xFFD9DEE6);
  static const textDark = PdfColor.fromInt(0xFF1F2937);
  static const muted = PdfColor.fromInt(0xFF6B7280);
}*/
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';
class PetCertificateService {
  const PetCertificateService._();


  static const String fixedQrUrl =
      "http://m-techinnovations.co.in/AnimalTag/Masters/Index";

//   static Future<void> generate({
//     required Map<String, dynamic> pet,
//     required String? ownerName,
//     required String? ownerMobile,
//     required List<Map<String, dynamic>> medicalHistory,
//     required List<Map<String, dynamic>> doctorList,
//
//     // Image already available on Pet Details screen.
//     Uint8List? petPhotoBytes,
//   }) async {
//     try {
//       debugPrint("========================================");
//       debugPrint("PET CERTIFICATE: START");
//       debugPrint("========================================");
//
//       // ---------------------------------------------------------------------
//       // PHOTO
//       // ---------------------------------------------------------------------
//
//       Uint8List? finalPhotoBytes = petPhotoBytes;
//
//       if (finalPhotoBytes != null &&
//           finalPhotoBytes.isNotEmpty) {
//         debugPrint(
//           "CERTIFICATE: Using local pet photo "
//               "(${finalPhotoBytes.length} bytes)",
//         );
//       } else {
//         debugPrint(
//           "CERTIFICATE: Local photo unavailable",
//         );
//
//         // Existing pet photo URL is only a fallback.
//         finalPhotoBytes = await _fetchPetPhoto(
//           pet["Photo"]?.toString(),
//         );
//       }
//
//       // ---------------------------------------------------------------------
//       // BUILD PDF
//       // ---------------------------------------------------------------------
//
//       debugPrint(
//         "CERTIFICATE: Building PDF...",
//       );
//
//       final pdfBytes = await _buildPdf(
//         pet: pet,
//         ownerName: _valueOrNotAvailable(
//           ownerName,
//         ),
//         ownerMobile: _valueOrNotAvailable(
//           ownerMobile,
//         ),
//         medicalHistory: medicalHistory,
//         doctorList: doctorList,
//         petPhotoBytes: finalPhotoBytes,
//       );
//
//       debugPrint(
//         "CERTIFICATE: PDF generated "
//             "(${pdfBytes.length} bytes)",
//       );
//
//       // ---------------------------------------------------------------------
//       // OPEN PDF
//       // ---------------------------------------------------------------------
//
//       debugPrint(
//         "CERTIFICATE: Opening PDF...",
//       );
// // ---------------------------------------------------------------------
// // SAVE / OPEN PDF
// // ---------------------------------------------------------------------
//
//       if (Platform.isIOS) {
//         debugPrint(
//           "CERTIFICATE: iOS detected",
//         );
//
//         await _saveAndSharePdfOnIOS(
//           pdfBytes,
//           pet,
//         );
//       } else {
//         // ---------------------------------------------------------------
//         // ANDROID
//         // ---------------------------------------------------------------
//         //
//         // Keep existing Android behaviour exactly as before.
//         //
//
//         debugPrint(
//           "CERTIFICATE: Android - Opening PDF...",
//         );
//
//         await Printing.layoutPdf(
//           onLayout: (PdfPageFormat format) async {
//             return pdfBytes;
//           },
//         );
//
//         debugPrint(
//           "CERTIFICATE: Android PDF opened successfully",
//         );
//       }
//
//       debugPrint(
//         "CERTIFICATE: PDF opened successfully",
//       );
//
//       debugPrint("========================================");
//       debugPrint("PET CERTIFICATE: COMPLETE");
//       debugPrint("========================================");
//     } catch (e, stackTrace) {
//       debugPrint(
//         "PET CERTIFICATE ERROR: $e",
//       );
//
//       debugPrint(
//         "PET CERTIFICATE STACKTRACE:\n$stackTrace",
//       );
//
//       // Do NOT convert this to "Poor internet connection".
//       //
//       // PDF generation itself does not require internet.
//       rethrow;
//     }
//   }

  // ---------------------------------------------------------------------------
  // PET PHOTO
  // ---------------------------------------------------------------------------

  static Future<void> _saveAndSharePdfOnIOS(
      Uint8List pdfBytes,
      Map<String, dynamic> pet,
      ) async {
    try {
      debugPrint(
        "========================================",
      );

      debugPrint(
        "CERTIFICATE IOS: Saving PDF...",
      );

      // ---------------------------------------------------------------
      // GET IOS DOCUMENTS DIRECTORY
      // ---------------------------------------------------------------

      final directory =
      await getApplicationDocumentsDirectory();

      debugPrint(
        "CERTIFICATE IOS: Documents directory = "
            "${directory.path}",
      );

      // ---------------------------------------------------------------
      // CREATE SAFE FILE NAME
      // ---------------------------------------------------------------

      final petName = _safeFileName(
        pet["PetName"],
      );

      final microchip = _safeFileName(
        pet["Microchip"],
      );

      final String fileName;

      if (microchip != "Not_Available") {
        fileName =
        "Pet_Certificate_${petName}_$microchip.pdf";
      } else {
        fileName =
        "Pet_Certificate_$petName.pdf";
      }

      final file = File(
        "${directory.path}/$fileName",
      );

      // ---------------------------------------------------------------
      // WRITE PDF
      // ---------------------------------------------------------------

      await file.writeAsBytes(
        pdfBytes,
        flush: true,
      );

      debugPrint(
        "CERTIFICATE IOS: PDF saved successfully",
      );

      debugPrint(
        "CERTIFICATE IOS: File = ${file.path}",
      );

      debugPrint(
        "CERTIFICATE IOS: Size = ${pdfBytes.length} bytes",
      );

      // ---------------------------------------------------------------
      // VERIFY FILE
      // ---------------------------------------------------------------

      final exists = await file.exists();

      if (!exists) {
        throw Exception(
          "PDF file was not created",
        );
      }

      final fileSize = await file.length();

      debugPrint(
        "CERTIFICATE IOS: Verified file size = "
            "$fileSize bytes",
      );

      // ---------------------------------------------------------------
      // OPEN IOS SHARE / SAVE SHEET
      // ---------------------------------------------------------------

      debugPrint(
        "CERTIFICATE IOS: Opening iOS share sheet...",
      );

      final result =
      await SharePlus.instance.share(
        ShareParams(
          title: "Pet Certificate",
          text: "Pet Registration Certificate",
          files: [
            XFile(
              file.path,
              mimeType: "application/pdf",
            ),
          ],
          fileNameOverrides: [
            fileName,
          ],
        ),
      );

      debugPrint(
        "CERTIFICATE IOS: Share result = "
            "${result.status}",
      );

      debugPrint(
        "CERTIFICATE IOS: COMPLETE",
      );

      debugPrint(
        "========================================",
      );
    } catch (e, stackTrace) {
      debugPrint(
        "CERTIFICATE IOS SAVE ERROR: $e",
      );

      debugPrint(
        "CERTIFICATE IOS STACKTRACE:\n$stackTrace",
      );

      rethrow;
    }
  }

  static String _safeFileName(dynamic value) {
    if (value == null) {
      return "Not_Available";
    }

    final text = value.toString().trim();

    if (text.isEmpty ||
        text.toLowerCase() == "null" ||
        text.toLowerCase() == "n/a") {
      return "Not_Available";
    }

    // Remove characters that are problematic in filenames.
    return text.replaceAll(
      RegExp(r'[\\/:*?"<>|]'),
      "_",
    );
  }

  static Future<void> generate({
    required Map<String, dynamic> pet,
    required String? ownerName,
    required String? ownerMobile,
    required List<Map<String, dynamic>> medicalHistory,
    required List<Map<String, dynamic>> doctorList,
    Uint8List? petPhotoBytes,
  }) async {
    try {
      debugPrint("========================================");
      debugPrint("PET CERTIFICATE: START");
      debugPrint("========================================");

      // ---------------------------------------------------------------------
      // PHOTO
      // ---------------------------------------------------------------------

      Uint8List? finalPhotoBytes = petPhotoBytes;

      if (finalPhotoBytes != null &&
          finalPhotoBytes.isNotEmpty) {
        debugPrint(
          "CERTIFICATE: Using local pet photo "
              "(${finalPhotoBytes.length} bytes)",
        );
      } else {
        debugPrint(
          "CERTIFICATE: Local photo unavailable",
        );

        finalPhotoBytes = await _fetchPetPhoto(
          pet["Photo"]?.toString(),
        );
      }

      // ---------------------------------------------------------------------
      // BUILD PDF
      // ---------------------------------------------------------------------

      debugPrint(
        "CERTIFICATE: Building PDF...",
      );

      final pdfBytes = await _buildPdf(
        pet: pet,
        ownerName: _valueOrNotAvailable(
          ownerName,
        ),
        ownerMobile: _valueOrNotAvailable(
          ownerMobile,
        ),
        medicalHistory: medicalHistory,
        doctorList: doctorList,
        petPhotoBytes: finalPhotoBytes,
      );

      debugPrint(
        "CERTIFICATE: PDF generated "
            "(${pdfBytes.length} bytes)",
      );

      // ---------------------------------------------------------------------
      // IOS / ANDROID
      // ---------------------------------------------------------------------

      if (Platform.isIOS) {
        // ===============================================================
        // IOS
        // ===============================================================

        debugPrint(
          "CERTIFICATE: iOS detected",
        );

        await _saveAndSharePdfOnIOS(
          pdfBytes,
          pet,
        );
      } else {
        // ===============================================================
        // ANDROID
        // ===============================================================

        debugPrint(
          "CERTIFICATE: Android - Opening PDF...",
        );

        await Printing.layoutPdf(
          onLayout: (PdfPageFormat format) async {
            return pdfBytes;
          },
        );

        debugPrint(
          "CERTIFICATE: Android PDF opened successfully",
        );
      }

      debugPrint(
        "========================================",
      );

      debugPrint(
        "PET CERTIFICATE: COMPLETE",
      );

      debugPrint(
        "========================================",
      );
    } catch (e, stackTrace) {
      debugPrint(
        "PET CERTIFICATE ERROR: $e",
      );

      debugPrint(
        "PET CERTIFICATE STACKTRACE:\n$stackTrace",
      );

      rethrow;
    }
  }

  static Future<Uint8List?> _fetchPetPhoto(
      String? photo,
      ) async {
    if (photo == null ||
        photo.trim().isEmpty ||
        !photo.startsWith("http")) {
      debugPrint(
        "CERTIFICATE PHOTO: No valid remote photo URL",
      );

      return null;
    }

    try {
      debugPrint(
        "CERTIFICATE PHOTO: Loading existing photo...",
      );

      final response = await http
          .get(
        Uri.parse(photo),
      )
          .timeout(
        const Duration(seconds: 3),
      );

      if (response.statusCode == 200 &&
          response.bodyBytes.isNotEmpty) {
        debugPrint(
          "CERTIFICATE PHOTO: Loaded successfully "
              "(${response.bodyBytes.length} bytes)",
        );

        return response.bodyBytes;
      }

      debugPrint(
        "CERTIFICATE PHOTO: Server returned "
            "${response.statusCode}",
      );
    } catch (e) {
      debugPrint(
        "CERTIFICATE PHOTO: Could not load photo: $e",
      );
    }

    // IMPORTANT:
    //
    // Photo failure must never stop certificate generation.
    return null;
  }

  // ---------------------------------------------------------------------------
  // BUILD PDF
  // ---------------------------------------------------------------------------

  static Future<Uint8List> _buildPdf({
    required Map<String, dynamic> pet,
    required String ownerName,
    required String ownerMobile,
    required List<Map<String, dynamic>> medicalHistory,
    required List<Map<String, dynamic>> doctorList,
    required Uint8List? petPhotoBytes,
  }) async {
    // IMPORTANT:
    //
    // No PdfGoogleFonts here.
    //
    // This makes certificate generation independent of internet access.
    final pdf = pw.Document();

    // -------------------------------------------------------------------------
    // PET DETAILS
    // -------------------------------------------------------------------------

    final petDetails = <_Field>[
      _Field(
        "Pet Name",
        _valueOrNotAvailable(
          pet["PetName"],
        ),
      ),
      _Field(
        "Species",
        _valueOrNotAvailable(
          pet["SpeciesName"],
        ),
      ),
      _Field(
        "Breed",
        _valueOrNotAvailable(
          pet["BreedName"],
        ),
      ),
      _Field(
        "Gender",
        _formatGender(
          pet["Gender"],
        ),
      ),
      _Field(
        "Date of Birth",
        _valueOrNotAvailable(
          pet["DateOfBirth"],
        ),
      ),
      _Field(
        "Color",
        _valueOrNotAvailable(
          pet["Color"],
        ),
      ),
      _Field(
        "Weight",
        _formatWeight(
          pet["Weight"],
        ),
      ),
    ];

    // -------------------------------------------------------------------------
    // OWNER DETAILS
    // -------------------------------------------------------------------------

    final ownerDetails = <_Field>[
      _Field(
        "Owner Name",
        ownerName,
      ),
      _Field(
        "Mobile Number",
        ownerMobile,
      ),
    ];

    // -------------------------------------------------------------------------
    // MICROCHIP DETAILS
    // -------------------------------------------------------------------------

    final microchipNumber =
    _valueOrNotAvailable(
      pet["Microchip"],
    );

    final microchipDate =
    _valueOrNotAvailable(
      pet["MicrochipDate"],
    );

    final microchipDetails = <_Field>[
      _Field(
        "Microchip Number",
        microchipNumber,
      ),
      _Field(
        "Microchip Date",
        microchipDate,
      ),
    ];

    // -------------------------------------------------------------------------
    // PET IMAGE
    // -------------------------------------------------------------------------

    final pw.MemoryImage? petImage =
    petPhotoBytes != null &&
        petPhotoBytes.isNotEmpty
        ? pw.MemoryImage(
      petPhotoBytes,
    )
        : null;

    if (petImage != null) {
      debugPrint(
        "CERTIFICATE PDF: Pet image attached",
      );
    } else {
      debugPrint(
        "CERTIFICATE PDF: No pet image available",
      );
    }

    // -------------------------------------------------------------------------
    // DOCTOR MAP
    // -------------------------------------------------------------------------

    final doctorMap =
    _buildDoctorMap(
      doctorList,
    );

    // -------------------------------------------------------------------------
    // PDF PAGE
    // -------------------------------------------------------------------------

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,

        margin: const pw.EdgeInsets.fromLTRB(
          32,
          24,
          32,
          24,
        ),

        header: (context) {
          return _buildHeader();
        },

        footer: (context) {
          return _buildFooter(
            context,
          );
        },

        build: (context) {
          return [
            // ---------------------------------------------------------------
            // TITLE
            // ---------------------------------------------------------------

            _buildTitleBlock(
              petImage,
            ),

            pw.SizedBox(
              height: _Spacing.section,
            ),

            // ---------------------------------------------------------------
            // PET DETAILS
            // ---------------------------------------------------------------

            _sectionHeader(
              "Pet Details",
            ),

            _detailGrid(
              petDetails,
            ),

            pw.SizedBox(
              height: _Spacing.section,
            ),

            // ---------------------------------------------------------------
            // OWNER DETAILS
            // ---------------------------------------------------------------

            _sectionHeader(
              "Owner Details",
            ),

            _detailGrid(
              ownerDetails,
            ),

            pw.SizedBox(
              height: _Spacing.section,
            ),


            _sectionHeader(
              "Microchip Details",
            ),

            _detailGrid(
              microchipDetails,
            ),

            pw.SizedBox(
              height: _Spacing.section,
            ),

            // ---------------------------------------------------------------
            // MEDICAL HISTORY
            // ---------------------------------------------------------------

            _sectionHeader(
              "Medical History",
            ),

            pw.SizedBox(
              height: 10,
            ),

            ..._buildMedicalHistory(
              medicalHistory,
              doctorMap,
            ),

            pw.SizedBox(
              height: 22,
            ),


            _buildVerificationBlock(
              qrUrl: _getQrUrl(pet),
              microchipNumber:
              microchipNumber,
            ),

            pw.SizedBox(
              height: 18,
            ),

            // ---------------------------------------------------------------
            // DISCLAIMER
            // ---------------------------------------------------------------

            _buildDisclaimer(),
          ];
        },
      ),
    );

    return pdf.save();
  }

  // ---------------------------------------------------------------------------
  // QR URL
  // ---------------------------------------------------------------------------

  static String _getQrUrl(
      Map<String, dynamic> pet,
      ) {
    return fixedQrUrl;
  }

  // ---------------------------------------------------------------------------
  // TITLE
  // ---------------------------------------------------------------------------

  static pw.Widget _buildTitleBlock(
      pw.MemoryImage? petImage,
      ) {
    return pw.Column(
      children: [
        pw.SizedBox(
          height: 4,
        ),

        pw.Text(
          "PET REGISTRATION CERTIFICATE",
          style: pw.TextStyle(
            fontSize: 20,
            fontWeight:
            pw.FontWeight.bold,
            color: _Palette.navy,
            letterSpacing: 1.2,
          ),
        ),

        pw.SizedBox(
          height: 4,
        ),

        pw.Text(
          "OFFICIAL DIGITAL RECORD OF PET REGISTRATION",
          style: pw.TextStyle(
            fontSize: 8,
            color: _Palette.gold,
            fontWeight:
            pw.FontWeight.bold,
            letterSpacing: 2,
          ),
        ),

        pw.SizedBox(
          height: 10,
        ),

        pw.Container(
          width: 90,
          height: 2,
          color: _Palette.gold,
        ),

        pw.SizedBox(
          height: 18,
        ),

        _buildPortrait(
          petImage,
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // PET PHOTO
  // ---------------------------------------------------------------------------

  static pw.Widget _buildPortrait(
      pw.MemoryImage? petImage,
      ) {
    const double size = 118;

    return pw.Center(
      child: pw.Container(
        width: size,
        height: size,
        padding:
        const pw.EdgeInsets.all(4),
        decoration: pw.BoxDecoration(
          shape: pw.BoxShape.circle,
          border: pw.Border.all(
            color: _Palette.gold,
            width: 2.2,
          ),
          color: PdfColors.white,
        ),
        child: pw.ClipOval(
          child: petImage != null
              ? pw.Image(
            petImage,
            fit: pw.BoxFit.cover,
          )
              : pw.Container(
            color:
            _Palette.paleNavy,
            child: pw.Center(
              child: pw.Text(
                "NO\nPHOTO",
                textAlign:
                pw.TextAlign.center,
                style:
                pw.TextStyle(
                  fontSize: 9,
                  color:
                  _Palette.muted,
                  fontWeight:
                  pw.FontWeight
                      .bold,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SECTION HEADER
  // ---------------------------------------------------------------------------

  static pw.Widget _sectionHeader(
      String title,
      ) {
    return pw.Row(
      children: [
        pw.Container(
          width: 4,
          height: 16,
          color: _Palette.gold,
        ),

        pw.SizedBox(
          width: 8,
        ),

        pw.Text(
          title.toUpperCase(),
          style: pw.TextStyle(
            fontSize: 11.5,
            fontWeight:
            pw.FontWeight.bold,
            color: _Palette.navy,
            letterSpacing: 0.8,
          ),
        ),

        pw.SizedBox(
          width: 8,
        ),

        pw.Expanded(
          child: pw.Container(
            height: 0.8,
            color: _Palette.border,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // DETAILS GRID
  // ---------------------------------------------------------------------------

  static pw.Widget _detailGrid(
      List<_Field> fields,
      ) {
    final rows =
    <pw.TableRow>[];

    for (
    int i = 0;
    i < fields.length;
    i += 2
    ) {
      final left = fields[i];

      final right =
      i + 1 < fields.length
          ? fields[i + 1]
          : null;

      rows.add(
        pw.TableRow(
          children: [
            _fieldCell(left),
            right != null
                ? _fieldCell(right)
                : pw.SizedBox(),
          ],
        ),
      );
    }

    return pw.Padding(
      padding:
      const pw.EdgeInsets.only(
        top: 10,
      ),
      child: pw.Table(
        columnWidths: const {
          0: pw.FlexColumnWidth(),
          1: pw.FlexColumnWidth(),
        },
        children: rows,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // FIELD
  // ---------------------------------------------------------------------------

  static pw.Widget _fieldCell(
      _Field field,
      ) {
    return pw.Padding(
      padding:
      const pw.EdgeInsets.only(
        right: 14,
        bottom: 10,
      ),
      child: pw.Container(
        padding:
        const pw.EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 8,
        ),
        decoration:
        pw.BoxDecoration(
          color:
          _Palette.paleNavy,
          borderRadius:
          pw.BorderRadius.circular(
            4,
          ),
          border: pw.Border.all(
            color:
            _Palette.border,
            width: 0.6,
          ),
        ),
        child: pw.Column(
          crossAxisAlignment:
          pw.CrossAxisAlignment
              .start,
          children: [
            pw.Text(
              field.label
                  .toUpperCase(),
              style: pw.TextStyle(
                fontSize: 7,
                color:
                _Palette.muted,
                fontWeight:
                pw.FontWeight
                    .bold,
                letterSpacing: 0.6,
              ),
            ),

            pw.SizedBox(
              height: 3,
            ),

            pw.Text(
              field.value,
              style: pw.TextStyle(
                fontSize: 10,
                color:
                _Palette.textDark,
                fontWeight:
                pw.FontWeight
                    .bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // MEDICAL HISTORY
  // ---------------------------------------------------------------------------

  static List<pw.Widget>
  _buildMedicalHistory(
      List<Map<String, dynamic>>
      medicalHistory,
      Map<String, String>
      doctorMap,
      ) {
    if (medicalHistory.isEmpty) {
      return [
        _medicalCard(
          index: null,
          fields: const [
            _Field(
              "Treatment",
              "Not Available",
            ),
            _Field(
              "Treatment Date",
              "Not Available",
            ),
            _Field(
              "Doctor Name",
              "Not Available",
            ),
          ],
        ),
      ];
    }

    return List.generate(
      medicalHistory.length,
          (index) {
        final medical =
        medicalHistory[index];

        final treatment =
        _valueOrNotAvailable(
          medical["TreatmentName"] ??
              medical["Diagnosis"],
        );

        final treatmentDate =
        _valueOrNotAvailable(
          medical["TreatmentDate"],
        );

        final doctorId =
        _parseDoctorId(
          medical["DoctorID"],
        );

        final doctorName =
        doctorId == null
            ? "Not Available"
            : doctorMap[
        doctorId.toString()
        ] ??
            "Not Available";

        return _medicalCard(
          index: index + 1,
          fields: [
            _Field(
              "Treatment",
              treatment,
            ),
            _Field(
              "Treatment Date",
              treatmentDate,
            ),
            _Field(
              "Doctor Name",
              doctorName,
            ),
          ],
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // DOCTOR MAP
  // ---------------------------------------------------------------------------

  static Map<String, String>
  _buildDoctorMap(
      List<Map<String, dynamic>>
      doctorList,
      ) {
    final map =
    <String, String>{};

    for (final doctor
    in doctorList) {
      final id =
      doctor["DoctorID"];

      if (id == null) {
        continue;
      }

      map[id.toString()] =
          _valueOrNotAvailable(
            doctor["DoctorName"],
          );
    }

    return map;
  }

  // ---------------------------------------------------------------------------
  // MEDICAL CARD
  // ---------------------------------------------------------------------------

  static pw.Widget _medicalCard({
    required int? index,
    required List<_Field> fields,
  }) {
    return pw.Container(
      margin:
      const pw.EdgeInsets.only(
        bottom: 10,
      ),
      padding:
      const pw.EdgeInsets.all(
        10,
      ),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border(
          top: pw.BorderSide(
            color: _Palette.border,
            width: 0.7,
          ),
          right: pw.BorderSide(
            color: _Palette.border,
            width: 0.7,
          ),
          bottom: pw.BorderSide(
            color: _Palette.border,
            width: 0.7,
          ),
          left: pw.BorderSide(
            color: _Palette.gold,
            width: 4,
          ),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment:
        pw.CrossAxisAlignment
            .start,
        children: [
          if (index != null) ...[
            pw.Container(
              width: 20,
              height: 20,
              alignment:
              pw.Alignment.center,
              decoration:
              pw.BoxDecoration(
                color:
                _Palette.paleNavy,
                shape:
                pw.BoxShape.circle,
              ),
              child: pw.Text(
                "$index",
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight:
                  pw.FontWeight
                      .bold,
                  color:
                  _Palette.navy,
                ),
              ),
            ),

            pw.SizedBox(
              width: 10,
            ),
          ],

          pw.Expanded(
            child: pw.Wrap(
              spacing: 18,
              runSpacing: 6,
              children:
              fields.map(
                    (field) {
                  return pw.Column(
                    crossAxisAlignment:
                    pw.CrossAxisAlignment
                        .start,
                    children: [
                      pw.Text(
                        field.label
                            .toUpperCase(),
                        style:
                        pw.TextStyle(
                          fontSize: 6.5,
                          color:
                          _Palette.muted,
                          fontWeight:
                          pw.FontWeight
                              .bold,
                          letterSpacing:
                          0.5,
                        ),
                      ),

                      pw.SizedBox(
                        height: 2,
                      ),

                      pw.Text(
                        field.value,
                        style:
                        pw.TextStyle(
                          fontSize: 9.5,
                          color:
                          _Palette.textDark,
                          fontWeight:
                          pw.FontWeight
                              .bold,
                        ),
                      ),
                    ],
                  );
                },
              ).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // QR + MICROCHIP
  // ---------------------------------------------------------------------------

  static pw.Widget
  _buildVerificationBlock({
    required String qrUrl,
    required String microchipNumber,
  }) {
    return pw.Container(
      padding:
      const pw.EdgeInsets.all(
        14,
      ),
      decoration: pw.BoxDecoration(
        color:
        _Palette.paleNavy,
        border: pw.Border.all(
          color:
          _Palette.border,
          width: 0.8,
        ),
        borderRadius:
        pw.BorderRadius.circular(
          8,
        ),
      ),
      child: pw.Row(
        crossAxisAlignment:
        pw.CrossAxisAlignment
            .center,
        children: [
          // QR
          pw.Container(
            width: 82,
            height: 82,
            padding:
            const pw.EdgeInsets.all(
              5,
            ),
            decoration:
            pw.BoxDecoration(
              color:
              PdfColors.white,
              border:
              pw.Border.all(
                color:
                _Palette.border,
                width: 0.8,
              ),
              borderRadius:
              pw.BorderRadius
                  .circular(5),
            ),
            child:
            pw.BarcodeWidget(
              barcode:
              pw.Barcode.qrCode(),
              data: qrUrl,
              drawText: false,
            ),
          ),

          pw.SizedBox(
            width: 16,
          ),

          // TEXT BESIDE QR
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment:
              pw.CrossAxisAlignment
                  .start,
              children: [
                pw.Text(
                  "MICROCHIP VERIFICATION",
                  style:
                  pw.TextStyle(
                    fontSize: 10,
                    fontWeight:
                    pw.FontWeight
                        .bold,
                    color:
                    _Palette.navy,
                    letterSpacing:
                    0.7,
                  ),
                ),

                pw.SizedBox(
                  height: 6,
                ),

                pw.Text(
                  "Scan the QR code to verify "
                      "the pet's microchip "
                      "registration.",
                  style:
                  pw.TextStyle(
                    fontSize: 8.5,
                    color:
                    _Palette.textDark,
                    lineSpacing:
                    1.2,
                  ),
                ),

                pw.SizedBox(
                  height: 9,
                ),

                pw.Text(
                  "MICROCHIP NUMBER",
                  style:
                  pw.TextStyle(
                    fontSize: 6.8,
                    color:
                    _Palette.muted,
                    fontWeight:
                    pw.FontWeight
                        .bold,
                    letterSpacing:
                    0.5,
                  ),
                ),

                pw.SizedBox(
                  height: 2,
                ),

                pw.Text(
                  microchipNumber,
                  style:
                  pw.TextStyle(
                    fontSize: 10,
                    color:
                    _Palette.navy,
                    fontWeight:
                    pw.FontWeight
                        .bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // DISCLAIMER
  // ---------------------------------------------------------------------------

  static pw.Widget
  _buildDisclaimer() {
    return pw.Center(
      child: pw.Text(
        "This certificate is digitally generated from the "
            "pet information available in SafeMyPet and "
            "requires no physical signature.",
        textAlign:
        pw.TextAlign.center,
        style: pw.TextStyle(
          fontSize: 7.5,
          color:
          _Palette.muted,
          fontStyle:
          pw.FontStyle.italic,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HEADER
  // ---------------------------------------------------------------------------

  static pw.Widget _buildHeader() {
    return pw.Container(
      padding:
      const pw.EdgeInsets.only(
        bottom: 8,
      ),
      decoration:
      const pw.BoxDecoration(
        border: pw.Border(
          bottom:
          pw.BorderSide(
            color:
            _Palette.navy,
            width: 1.4,
          ),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment:
        pw.CrossAxisAlignment
            .center,
        children: [
          pw.Container(
            width: 26,
            height: 26,
            alignment:
            pw.Alignment.center,
            decoration:
            const pw.BoxDecoration(
              color:
              _Palette.navy,
              shape:
              pw.BoxShape.circle,
            ),
            child: pw.Text(
              "SP",
              style:
              pw.TextStyle(
                color:
                PdfColors.white,
                fontSize: 9,
                fontWeight:
                pw.FontWeight
                    .bold,
              ),
            ),
          ),

          pw.SizedBox(
            width: 8,
          ),

          pw.Text(
            "SafeMyPet",
            style:
            pw.TextStyle(
              fontSize: 14,
              fontWeight:
              pw.FontWeight
                  .bold,
              color:
              _Palette.navy,
            ),
          ),

          pw.Spacer(),

          pw.Text(
            "PET REGISTRATION",
            style:
            pw.TextStyle(
              fontSize: 7,
              color:
              _Palette.muted,
              fontWeight:
              pw.FontWeight
                  .bold,
              letterSpacing:
              0.6,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // FOOTER
  // ---------------------------------------------------------------------------

  static pw.Widget _buildFooter(
      pw.Context context,
      ) {
    return pw.Container(
      padding:
      const pw.EdgeInsets.only(
        top: 8,
      ),
      decoration:
      const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(
            color:
            _Palette.border,
            width: 0.8,
          ),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment:
        pw.MainAxisAlignment
            .spaceBetween,
        children: [
          pw.Text(
            "Generated by SafeMyPet",
            style:
            pw.TextStyle(
              fontSize: 7.5,
              color:
              _Palette.muted,
            ),
          ),

          pw.Text(
            "Page ${context.pageNumber} "
                "of ${context.pagesCount}",
            style:
            pw.TextStyle(
              fontSize: 7.5,
              color:
              _Palette.muted,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HELPERS
  // ---------------------------------------------------------------------------

  static String _valueOrNotAvailable(
      dynamic value,
      ) {
    if (value == null) {
      return "Not Available";
    }

    final text =
    value.toString().trim();

    if (text.isEmpty ||
        text.toLowerCase() ==
            "null" ||
        text.toLowerCase() ==
            "n/a") {
      return "Not Available";
    }

    return text;
  }

  static String _formatGender(
      dynamic value,
      ) {
    if (value == null) {
      return "Not Available";
    }

    switch (
    value.toString()
        .trim()
        .toUpperCase()) {
      case "M":
      case "MALE":
        return "Male";

      case "F":
      case "FEMALE":
        return "Female";

      default:
        return "Not Available";
    }
  }

  static String _formatWeight(
      dynamic value,
      ) {
    if (value == null) {
      return "Not Available";
    }

    final weight =
    double.tryParse(
      value.toString(),
    );

    if (weight == null) {
      return "Not Available";
    }

    return weight % 1 == 0
        ? "${weight.toInt()} KG"
        : "$weight KG";
  }

  static int? _parseDoctorId(
      dynamic value,
      ) {
    if (value == null) {
      return null;
    }

    if (value is int) {
      return value;
    }

    return int.tryParse(
      value.toString(),
    );
  }
}

class _Field {
  final String label;
  final String value;

  const _Field(
      this.label,
      this.value,
      );
}

class _Spacing {
  static const double section = 20;
}

class _Palette {
  static const navy =
  PdfColor.fromInt(
    0xFF0B2E52,
  );

  static const paleNavy =
  PdfColor.fromInt(
    0xFFF0F4F9,
  );

  static const gold =
  PdfColor.fromInt(
    0xFFC9A227,
  );

  static const border =
  PdfColor.fromInt(
    0xFFD9DEE6,
  );

  static const textDark =
  PdfColor.fromInt(
    0xFF1F2937,
  );

  static const muted =
  PdfColor.fromInt(
    0xFF6B7280,
  );
}

