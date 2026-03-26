import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../service/doctor_leave_info_service.dart';
import '../service/doctor_leave_service.dart';
import '../session_manager.dart';

class DoctorLeaveStatusScreen extends StatefulWidget {
  const DoctorLeaveStatusScreen({super.key});

  @override
  State<DoctorLeaveStatusScreen> createState() =>
      _DoctorLeaveStatusScreenState();
}

class _DoctorLeaveStatusScreenState extends State<DoctorLeaveStatusScreen> {
  bool _loading = false;

  final DoctorLeaveInfoService _leaveInfoService = DoctorLeaveInfoService();
  final DoctorLeaveService _leaveService = DoctorLeaveService();

  List<Map<String, dynamic>> _editableLeaves = [];

  @override
  void initState() {
    super.initState();
    _loadLeaves();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final gradient = isDark
        ? const LinearGradient(
            colors: [Color(0xFF0F1724), Color(0xFF1C2B3A)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          )
        : const LinearGradient(
            colors: [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          );

    return Container(
      decoration: BoxDecoration(gradient: gradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          title: const Text(
            "LEAVE LIST",
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _editableLeaves.isEmpty
                ? const Center(
                    child: Text(
                      "No leave records found",
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  )
                : ListView.builder(
                    itemCount: _editableLeaves.length,
                    itemBuilder: (context, index) {
                      return _leaveCard(index, _editableLeaves[index], isDark);
                    },
                  ),
          ),
        ),
      ),
    );
  }

  bool _isOverlapping(int currentIndex, DateTime newFrom, DateTime newTo) {
    for (int i = 0; i < _editableLeaves.length; i++) {
      if (i == currentIndex) continue; // skip same record

      final existingFrom = _editableLeaves[i]["fromDateObj"] as DateTime;
      final existingTo = _editableLeaves[i]["toDateObj"] as DateTime;

      // Overlap condition
      if (newFrom.isBefore(existingTo.add(const Duration(days: 1))) &&
          newTo.isAfter(existingFrom.subtract(const Duration(days: 1)))) {
        return true;
      }
    }
    return false;
  }

  /// ================= LOAD LEAVES =================
  Future<void> _loadLeaves() async {
    final doctorId = await SessionManager.getDoctorId();
    if (doctorId == null || doctorId.isEmpty) return;

    setState(() => _loading = true);

    try {
      final response = await _leaveInfoService.getDoctorLeaveInfo(
        doctorId: doctorId,
        fromDate: "01/01/2020",
        toDate: "31/12/2100",
      );

      _editableLeaves = response.map((leave) {
        final from = _parseDate(leave["FromDate"]);
        final to = _parseDate(leave["ToDate"]);

        return {
          ...leave,
          "fromDateObj": from,
          "toDateObj": to,
          "originalFrom": from,
          "originalTo": to,
        };
      }).toList();
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to load leave data");
    } finally {
      setState(() => _loading = false);
    }
  }

  /// ================= LEAVE CARD =================
  Widget _leaveCard(int index, Map<String, dynamic> leave, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          width: 1,
          color: isDark ? Colors.blueGrey.shade700 : const Color(0xFFE3F2FD),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          /// DATE ROW (Compact)
          Row(
            children: [
              Expanded(
                child: _compactDateTile(
                  label: "From",
                  date: leave["fromDateObj"],
                  onTap: () => _pickDate(index, true),
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 10),
              const Icon(Icons.arrow_forward, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: _compactDateTile(
                  label: "To",
                  date: leave["toDateObj"],
                  onTap: () => _pickDate(index, false),
                  isDark: isDark,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          /// UPDATE BUTTON (Compact Style)
          Row(
            children: [
              /// UPDATE BUTTON
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () => _updateLeave(index),
                    child: const Text(
                      "Update",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _compactDateTile({
    required String label,
    required DateTime date,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF111827) : const Color(0xFFF8FBFF),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDark
                ? Colors.white.withOpacity(0.05)
                : const Color(0xFFE0F2FF),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: isDark ? Colors.white60 : Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _formatDate(date),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const Icon(Icons.edit, size: 14),
              ],
            ),
          ],
        ),
      ),
    );
  }

  //
  /// ================= DATE PICKER =================
  Future<void> _pickDate(int index, bool isFrom) async {
    final currentFrom = _editableLeaves[index]["fromDateObj"] as DateTime;
    final currentTo = _editableLeaves[index]["toDateObj"] as DateTime;

    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? currentFrom : currentTo,

      // 🔥 Restrict date selection properly
      firstDate: isFrom
          ? DateTime(2020)
          : currentFrom, // To date cannot be before From date

      lastDate: DateTime(2100),
    );

    if (picked == null) return;

    DateTime newFrom = currentFrom;
    DateTime newTo = currentTo;

    if (isFrom) {
      newFrom = picked;

      // 🔥 If From becomes after current To, auto-adjust To
      if (newFrom.isAfter(newTo)) {
        newTo = newFrom;
      }
    } else {
      newTo = picked;
    }

    // 🔥 Overlap validation
    if (_isOverlapping(index, newFrom, newTo)) {
      Fluttertoast.showToast(
          msg: "Selected dates overlap with another leave period");
      return;
    }

    setState(() {
      _editableLeaves[index]["fromDateObj"] = newFrom;
      _editableLeaves[index]["toDateObj"] = newTo;
    });
  }  /// ================= UPDATE LEAVE =================
  Future<void> _updateLeave(int index) async {
    final leave = _editableLeaves[index];

    final from = leave["fromDateObj"] as DateTime;
    final to = leave["toDateObj"] as DateTime;

    final originalFrom = leave["originalFrom"] as DateTime;
    final originalTo = leave["originalTo"] as DateTime;

    // 1️⃣ Check if nothing changed
    if (from == originalFrom && to == originalTo) {
      Fluttertoast.showToast(msg: "No changes detected");
      return;
    }//

    // 2️⃣ Basic validation
    if (from.isAfter(to)) {
      Fluttertoast.showToast(msg: "From Date cannot be after To Date");
      return;
    }

    // 3️⃣ Overlap validation
    if (_isOverlapping(index, from, to)) {
      Fluttertoast.showToast(
        msg: "Selected dates overlap with another leave period",
      );
      return;
    }

    try {
      await _leaveService.markDoctorNotAvailable(
        doctorId: leave["DoctorID"].toString(),
        fromDate: _formatDate(from),
        toDate: _formatDate(to),
        flag: "U",
        transactionId: leave["TransactionID"].toString(),
      );

      Fluttertoast.showToast(msg: "Leave Updated Successfully");

      Navigator.pop(context, true);

      _loadLeaves(); // reload fresh data
    } catch (e) {
      Fluttertoast.showToast(msg: "Update Failed");
    }
  }

  String _formatDate(DateTime date) {
    return "${date.day.toString().padLeft(2, '0')}/"
        "${date.month.toString().padLeft(2, '0')}/"
        "${date.year}";
  }

  DateTime _parseDate(String date) {
    final parts = date.split("/");
    return DateTime(
      int.parse(parts[2]),
      int.parse(parts[1]),
      int.parse(parts[0]),
    );
  }
}
