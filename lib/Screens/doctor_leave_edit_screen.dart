import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../service/doctor_leave_service.dart';

class DoctorLeaveEditScreen extends StatefulWidget {
  final List<Map<String, dynamic>> leaveRecords;

  const DoctorLeaveEditScreen({super.key, required this.leaveRecords});

  @override
  State<DoctorLeaveEditScreen> createState() => _DoctorLeaveEditScreenState();
}

class _DoctorLeaveEditScreenState extends State<DoctorLeaveEditScreen> {
  late List<Map<String, dynamic>> _editableLeaves;
  final DoctorLeaveService _leaveService = DoctorLeaveService();

  @override
  void initState() {
    super.initState();

    /// Make local copy so we can edit safely
    _editableLeaves = widget.leaveRecords.map((leave) {
      return {
        ...leave,
        "fromDateObj": _parseDate(leave["FromDate"]),
        "toDateObj": _parseDate(leave["ToDate"]),
      };
    }).toList();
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
            "EDIT LEAVE",
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ListView.builder(
              itemCount: _editableLeaves.length,
              itemBuilder: (context, index) {
                final leave = _editableLeaves[index];
                return _leaveCard(leave, index, isDark);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _leaveCard(Map<String, dynamic> leave, int index, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(22),

        border: Border.all(
          width: 1.4,
          color: isDark ? Colors.blueGrey.shade700 : const Color(0xFFBFDFF5),
        ),

        boxShadow: [
          BoxShadow(
            color: Colors.blueGrey.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// FROM DATE
          _dateTile(
            title: "From Date",
            date: leave["fromDateObj"],
            onTap: () => _pickDate(index, true),
            isDark: isDark,
          ),

          const SizedBox(height: 5),

          /// TO DATE
          _dateTile(
            title: "To Date",
            date: leave["toDateObj"],
            onTap: () => _pickDate(index, false),
            isDark: isDark,
          ),

          const SizedBox(height: 22),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () => _updateLeave(index),
              child: const Text(
                "Update Leave",
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateTile({
    required String title,
    required DateTime date,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: isDark ? const Color(0xFF111827) : const Color(0xFFF8FBFF),
          border: Border.all(
            color: isDark
                ? Colors.white.withOpacity(0.05)
                : const Color(0xFFD6EAF8),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),
            Row(
              children: [
                Text(
                  _formatDate(date),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.edit, size: 18),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// DATE PICKER
  Future<void> _pickDate(int index, bool isFrom) async {
    final currentDate = isFrom
        ? _editableLeaves[index]["fromDateObj"]
        : _editableLeaves[index]["toDateObj"];

    final picked = await showDatePicker(
      context: context,
      initialDate: currentDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        if (isFrom) {
          _editableLeaves[index]["fromDateObj"] = picked;
        } else {
          _editableLeaves[index]["toDateObj"] = picked;
        }
      });
    }
  }

  /// UPDATE API CALL
  Future<void> _updateLeave(int index) async {
    final leave = _editableLeaves[index];

    final from = leave["fromDateObj"] as DateTime;
    final to = leave["toDateObj"] as DateTime;

    if (from.isAfter(to)) {
      Fluttertoast.showToast(msg: "From Date cannot be after To Date");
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
