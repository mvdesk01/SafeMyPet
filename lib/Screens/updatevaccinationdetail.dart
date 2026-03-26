// import 'dart:convert';
// import 'dart:io';
// // import 'package:file_picker/file_picker.dart';
// import 'package:file_picker/file_picker.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:fluttertoast/fluttertoast.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:provider/provider.dart';
//
// import '../api/petvaccination_service.dart';
// import '../service/pdf_viwer.dart';
// import '../theme_notifier.dart';
//
// class VaccinationUpdatePage extends StatefulWidget {
//   final Map<String, dynamic> petData;
//
//   VaccinationUpdatePage({required this.petData});
//
//   @override
//   _VaccinationUpdatePageState createState() => _VaccinationUpdatePageState();
// }
//
// class _VaccinationUpdatePageState extends State<VaccinationUpdatePage> {
//   final _formKey = GlobalKey<FormState>();
//
//   late String finalPhotoHex;
//   Uint8List? currentImageBytes;
//
//
//   final TextEditingController vaccNameCtrl = TextEditingController();
//   final TextEditingController vaccDateCtrl = TextEditingController();
//
//   File? pickedPDF;
//   String? pickedPDFName;
//   String? pdfBase64;
//
//   @override
//   void initState() {
//     super.initState();
//     _loadInitial();
//   }
//
//   void _loadInitial() {
//
//     vaccNameCtrl.text = widget.petData["Vaccination"] ?? "";
//     vaccDateCtrl.text = widget.petData["VaccinationDate"] ?? "";
//
//     finalPhotoHex = widget.petData["Photo"] ?? "";
//     _convertHexToBytes();
//
//   }
//
//   void _convertHexToBytes() {
//     try {
//       final hex = widget.petData["Photo"] ?? "";
//       if (hex.isEmpty) return;
//
//       List<int> bytes = [];
//       for (int i = 0; i < hex.length; i += 2) {
//         bytes.add(int.parse(hex.substring(i, i + 2), radix: 16));
//       }
//       currentImageBytes = Uint8List.fromList(bytes);
//     } catch (_) {}
//   }
//
//   // ------------------- PICK PDF ---------------------
//   Future<void> pickPDF() async {
//     final result = await FilePicker.platform.pickFiles(
//       type: FileType.custom,
//       allowedExtensions: ["pdf"],
//     );
//
//     if (result != null && result.files.single.path != null) {
//       pickedPDF = File(result.files.single.path!);
//       pickedPDFName = result.files.single.name;
//
//       final bytes = await pickedPDF!.readAsBytes();
//
//       // 🔥 Convert PDF to HEX instead of Base64
//       pdfBase64 = bytes
//           .map((b) => b.toRadixString(16).padLeft(2, '0'))
//           .join();
//
//       setState(() {});
//     }
//   }
//
//
//   // ------------------- SUBMIT ---------------------
//   Future<void> submitVaccination() async {
//     if (!_formKey.currentState!.validate()) return;
//
//     if (pdfBase64 == null) {
//       Fluttertoast.showToast(msg: "Please upload vaccination PDF");
//       return;
//     }
//
//     final response = await Vaccinationregistration().vaccinedocument(
//       petid: widget.petData["PetID"],
//       ownerid: widget.petData["OwnerID"],
//       petname: widget.petData["PetName"].toString().toLowerCase(),
//       vaccination: pdfBase64!,          // PDF content
//       vaccinationdate: vaccDateCtrl.text.trim(),
//       flag: "V",
//     );
//
//     if (response["OutPutResult"].toString().toLowerCase().contains("success")) {
//       Fluttertoast.showToast(msg: "Vaccination Updated Successfully!");
//       Navigator.pop(context, true);
//     } else {
//       Fluttertoast.showToast(msg: response["OutPutResult"]);
//     }
//   }
//
//   Widget buildTextField({
//     required String label,
//     required TextEditingController controller,
//     required Color textColor,
//     bool enabled = true,
//   }) {
//     final isDark = Provider.of<ThemeNotifier>(context, listen: false).isDark;
//
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 14),
//       child: TextFormField(
//         controller: controller,
//         readOnly: !enabled,
//         inputFormatters: [UpperCaseTextFormatter()],
//         validator: (v) => v!.isEmpty ? "ENTER $label" : null,
//         style: GoogleFonts.poppins(
//           letterSpacing: 1,
//           color: isDark ? Colors.white : Colors.black87,
//         ),
//         decoration: InputDecoration(
//           labelText: label.toUpperCase(),
//           labelStyle: GoogleFonts.poppins(
//             letterSpacing: 1,
//             color: isDark ? Colors.white70 : Colors.blueGrey.shade700,
//             fontWeight: FontWeight.w600,
//           ),
//           filled: true,
//           fillColor:
//           isDark ? const Color(0xFF1F2937) : Colors.white.withOpacity(.95),
//           enabledBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(14),
//           ),
//           focusedBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(14),
//             borderSide: const BorderSide(color: Colors.blueAccent, width: 1.5),
//           ),
//         ),
//       ),
//     );
//   }
//
//
//   Widget datePickerField({
//     required String label,
//     required TextEditingController controller,
//     required Color textcolor,
//   }) {
//     final isDark = Provider.of<ThemeNotifier>(context, listen: false).isDark;
//
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 14),
//       child: TextFormField(
//         controller: controller,
//         readOnly: true,
//         onTap: () async {
//           DateTime? picked = await showDatePicker(
//             context: context,
//             initialDate: DateTime.now(),
//             firstDate: DateTime(1900),
//             lastDate: DateTime.now(),
//             builder: (context, child) {
//               return Theme(
//                 data: isDark ? ThemeData.dark() : ThemeData.light(),
//                 child: child!,
//               );
//             },
//           );
//           if (picked != null) {
//             controller.text =
//             "${picked.day.toString().padLeft(2, '0')}/"
//                 "${picked.month.toString().padLeft(2, '0')}/"
//                 "${picked.year}";
//           }
//         },
//         style: GoogleFonts.poppins(
//           letterSpacing: 1,
//           color: isDark ? Colors.white : Colors.black87,
//         ),
//         decoration: InputDecoration(
//           labelText: label.toUpperCase(),
//           labelStyle: GoogleFonts.poppins(
//             color: isDark ? Colors.white70 : Colors.blueGrey.shade700,
//             fontWeight: FontWeight.w600,
//           ),
//           filled: true,
//           fillColor:
//           isDark ? const Color(0xFF1F2937) : Colors.white.withOpacity(.95),
//           enabledBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(14),
//           ),
//           focusedBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(14),
//             borderSide: const BorderSide(color: Colors.blueAccent),
//           ),
//         ),
//       ),
//     );
//   }
//
//
//
//   @override
//   @override
//   Widget build(BuildContext context) {
//     final theme = Provider.of<ThemeNotifier>(context);
//     final isDark = theme.isDark;
//
//     final backgroundGradient = isDark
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
//     final Color primaryText =
//     isDark ? Colors.white : Colors.blue.shade900;
//     final Color iconColor = isDark ? Colors.blue.shade200 : Colors.blueAccent;
//
//     final panel = isDark ? Colors.white.withOpacity(.10) : Colors.white.withOpacity(.30);
//
//     return Scaffold(
//       extendBodyBehindAppBar: true,
//       appBar: AppBar(
//         title: Text("VACCINATION UPDATE",
//             style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
//         backgroundColor: Colors.transparent,
//         elevation: 0,
//
//       ),
//
//       body: Container(
//         width: double.infinity,
//         height: double.infinity,
//         decoration: BoxDecoration(gradient: backgroundGradient),
//
//         child: SingleChildScrollView(
//           padding: EdgeInsets.fromLTRB(20, 120, 20, 40),
//
//           child: Container(
//             padding: EdgeInsets.all(26),
//             decoration: BoxDecoration(
//               color: panel,
//               borderRadius: BorderRadius.circular(20),
//               boxShadow: [
//                 BoxShadow(
//                   color: Colors.black.withOpacity(0.10),
//                   blurRadius: 12,
//                   offset: Offset(0, 4),
//                 ),
//               ],
//             ),
//
//             child: Form(
//               key: _formKey,
//               child: Column(
//                 children: [
//
//                   // ------------------ PET IMAGE ------------------
//                   Center(
//                     child: CircleAvatar(
//                       radius: 70,
//                       backgroundImage: currentImageBytes != null
//                           ? MemoryImage(currentImageBytes!)
//                           : AssetImage("assets/dogimage1.jpg")
//                       as ImageProvider,
//                     ),
//                   ),
//
//                   SizedBox(height: 25),
//
//                   // ------------------ PET NAME READONLY ------------------
//                   buildTextField(
//                     label: "Pet Name",
//                     textColor: primaryText,
//                     controller: TextEditingController(
//                       text: widget.petData["PetName"].toString().toUpperCase(),
//                     ),
//                     enabled: false,
//                   ),
//
//                   // ------------------ VACCINATION NAME ------------------
//                   buildTextField(
//                     label: "Vaccination Name",
//                     textColor: primaryText,
//                     controller: vaccNameCtrl,
//                   ),
//
//                   // ------------------ VACCINATION DATE ------------------
//                   datePickerField(
//                     label: "Vaccination Date",
//                     textcolor: primaryText,
//                     controller: vaccDateCtrl,
//                   ),
//
//                   // ------------------ PDF PICKER ------------------
//                   /*GestureDetector(
//                     onTap: pickPDF,
//                     child: Container(
//                       padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
//                       decoration: BoxDecoration(
//                         color: isDark
//                             ? const Color(0xFF1F2937)
//                             : Colors.white.withOpacity(.95),
//                         borderRadius: BorderRadius.circular(14),
//                       ),
//                       child: Row(
//                         children: [
//                           Icon(Icons.picture_as_pdf, color: Colors.redAccent),
//                           const SizedBox(width: 10),
//                           Expanded(
//                             child: Text(
//                               pickedPDFName?.toUpperCase() ?? "UPLOAD VACCINATION PDF",
//                               style: GoogleFonts.poppins(
//                                 fontWeight: FontWeight.w500,
//                                 letterSpacing: 1,
//                                 color: isDark
//                                     ? Colors.white
//                                     : (pickedPDFName != null
//                                     ? Colors.black
//                                     : Colors.black54),
//                               ),
//                             ),
//                           ),
//                           Icon(Icons.upload_file, color: iconColor),
//                         ],
//                       ),
//                     ),
//                   ),*/
//                   Column(
//                     children: [
//                       GestureDetector(
//                         onTap: pickPDF,
//                         child: Container(
//                           padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
//                           decoration: BoxDecoration(
//                             color: isDark
//                                 ? const Color(0xFF1F2937)
//                                 : Colors.white.withOpacity(.95),
//                             borderRadius: BorderRadius.circular(14),
//
//                           ),
//                           child: Row(
//                             children: [
//                               const Icon(Icons.picture_as_pdf, color: Colors.redAccent),
//                               const SizedBox(width: 10),
//                               Expanded(
//                                 child: Text(
//                                   pickedPDFName?.toUpperCase() ??
//                                       "UPLOAD VACCINATION PDF",
//                                   style: GoogleFonts.poppins(
//                                     fontWeight: FontWeight.w500,
//                                     letterSpacing: 1,
//                                     color: isDark ? Colors.white : Colors.black87,
//                                   ),
//                                 ),
//                               ),
//                               Icon(Icons.upload_file, color: iconColor),
//                             ],
//                           ),
//                         ),
//                       ),
//
//                       // 👁 PREVIEW BUTTON (only after upload)
//                       if (pickedPDF != null)
//                         Padding(
//                           padding: const EdgeInsets.only(top: 10),
//                           child: Align(
//                             alignment: Alignment.centerRight,
//                             child: TextButton.icon(
//                               icon: const Icon(Icons.visibility),
//                               label: const Text("PREVIEW"),
//                               style: TextButton.styleFrom(
//                                 foregroundColor: iconColor,
//                               ),
//                               onPressed: () {
//                                 Navigator.push(
//                                   context,
//                                   MaterialPageRoute(
//                                     builder: (_) => PdfPreviewPage(pdfFile: pickedPDF!),
//                                   ),
//                                 );
//                               },
//                             ),
//                           ),
//                         ),
//                     ],
//                   ),
//
//
//                   SizedBox(height: 30),
//
//                   // ------------------ SUBMIT BUTTON ------------------
//                   Container(
//                     width: double.infinity,
//                     decoration: BoxDecoration(
//                       borderRadius: BorderRadius.circular(16),
//                       gradient: LinearGradient(
//                         colors: [Colors.blueAccent, Colors.lightBlue],
//                       ),
//                     ),
//                     child: ElevatedButton(
//                       onPressed: submitVaccination,
//                       style: ElevatedButton.styleFrom(
//                         padding: EdgeInsets.symmetric(vertical: 15),
//                         backgroundColor: Colors.transparent,
//                         shadowColor: Colors.transparent,
//                       ),
//                       child: Text(
//                         "SUBMIT VACCINATION",
//                         style: GoogleFonts.poppins(
//                           color: Colors.white,
//                           fontWeight: FontWeight.bold,
//                           fontSize: 17,
//                           letterSpacing: 1,
//                         ),
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
//
//
// class UpperCaseTextFormatter extends TextInputFormatter {
//   @override
//   TextEditingValue formatEditUpdate(
//       TextEditingValue oldValue, TextEditingValue newValue) {
//     return TextEditingValue(
//       text: newValue.text.toUpperCase(),
//       selection: newValue.selection,
//     );
//   }
// }

