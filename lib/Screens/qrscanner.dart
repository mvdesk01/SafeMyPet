import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../theme_notifier.dart';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class QRScannerPage extends StatefulWidget {///
  const QRScannerPage({super.key});

  @override
  State<QRScannerPage> createState() => _QRScannerPageState();
}

class _QRScannerPageState extends State<QRScannerPage> {
  final MobileScannerController _controller = MobileScannerController();
  bool _hasScanned = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) async {
    if (_hasScanned) return;

    final barcode = capture.barcodes.first;
    final String value = barcode.rawValue ?? "";

    if (value.isEmpty) return;

    _hasScanned = true; // block double scan

    await _controller.stop();

    // WAIT A MOMENT – prevents UI flicker
    await Future.delayed(const Duration(milliseconds: 300));

    if (mounted) Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),

          Container(color: Colors.black.withOpacity(0.4)),

          Center(
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white, width: 3),
              ),
            ),
          ),

          Positioned(
            top: 40,
            left: 20,
            child: CircleAvatar(
              backgroundColor: Colors.white.withOpacity(0.2),
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () async {
                  await _controller.stop();
                  Navigator.pop(context);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}




class ScanResultPage extends StatelessWidget {
  final String data;

  const ScanResultPage({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);
    final isDark = themeNotifier.isDark;

    final primaryText = isDark ? Colors.white : Colors.blue.shade900;
    final fieldBg = isDark ? Colors.white.withOpacity(.15) : Colors.white;
    final borderColor = isDark ? Colors.white54 : Colors.blueGrey.shade200;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text("Pet Details"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: primaryText,
      ),

      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: isDark
              ? const LinearGradient(
            colors: [Color(0xFF0F1724), Color(0xFF122231)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          )
              : const LinearGradient(
            colors: [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),

        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // ---------------- PET IMAGE ----------------
                CircleAvatar(
                  radius: 70,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.pets, size: 60, color: primaryText),
                ),

                const SizedBox(height: 20),

                Text(
                  "PET DETAILS FETCHED FROM QR",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: primaryText,
                  ),
                ),

                const SizedBox(height: 20),

                // ---------------- TEXT FIELDS ----------------
                _buildField("Pet Name", "Buddy", fieldBg, borderColor, primaryText),
                _buildField("Age", "3 years", fieldBg, borderColor, primaryText),
                _buildField("Color", "Brown", fieldBg, borderColor, primaryText),
                _buildField("Owner Name", "John Doe", fieldBg, borderColor, primaryText),
                _buildField("Owner Number", "+91 9876543210", fieldBg, borderColor, primaryText),
                _buildField("Owner Email", "john@gmail.com", fieldBg, borderColor, primaryText),

                const SizedBox(height: 10),

                // Remarks (multi-line)
                _buildRemarksField(fieldBg, borderColor, primaryText),

                const SizedBox(height: 20),

                // ---------------- RAW QR DATA ----------------
                Text(
                  "Raw QR Data:",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: primaryText.withOpacity(.8),
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  data,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: primaryText),
                ),

                const SizedBox(height: 50),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------- REUSABLE TEXT FIELD ----------------
  Widget _buildField(
      String label,
      String value,
      Color bg,
      Color border,
      Color textColor,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        readOnly: true,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: textColor),
          filled: true,
          fillColor: bg,
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: border),
            borderRadius: BorderRadius.circular(12),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: textColor),
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        controller: TextEditingController(text: value),
        style: TextStyle(color: textColor),
      ),
    );
  }

  // ---------------- REMARKS FIELD ----------------
  Widget _buildRemarksField(Color bg, Color border, Color textColor) {
    return TextField(
      maxLines: 4,
      decoration: InputDecoration(
        labelText: "Remarks",
        labelStyle: TextStyle(color: textColor),
        filled: true,
        fillColor: bg,
        alignLabelWithHint: true,
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: border),
          borderRadius: BorderRadius.circular(12),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: textColor),
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      style: TextStyle(color: textColor),
    );
  }
}
