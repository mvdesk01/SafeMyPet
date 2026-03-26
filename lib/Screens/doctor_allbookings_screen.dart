import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
//again
class DoctorSlotBooking {
  final String ownerName;
  final String petName;
  final String mobile;

  DoctorSlotBooking({
    required this.ownerName,
    required this.petName,
    required this.mobile,
  });
}

class DoctorBookingScreen extends StatefulWidget {
  const DoctorBookingScreen({super.key});

  @override
  State<DoctorBookingScreen> createState() => _DoctorBookingScreenState();
}

class _DoctorBookingScreenState extends State<DoctorBookingScreen> {
  DateTime selectedDate = DateTime.now();
  String? selectedSlot;

  // ⏰ Slots 10 AM – 5 PM (60 min)
  final List<String> slots = [
    "10:00 AM - 11:00 AM",
    "11:00 AM - 12:00 PM",
    "12:00 PM - 01:00 PM",
    "01:00 PM - 02:00 PM",
    "02:00 PM - 03:00 PM",
    "03:00 PM - 04:00 PM",
    "04:00 PM - 05:00 PM",
  ];

  // 🐾 Hardcoded appointments per slot
  final Map<String, List<DoctorSlotBooking>> slotAppointments = {
    "10:00 AM - 11:00 AM": [
      DoctorSlotBooking(
        ownerName: "Ramesh Kumar",
        petName: "BRUNO",
        mobile: "9876543210",
      ),
    ],
    "11:00 AM - 12:00 PM": [
      DoctorSlotBooking(
        ownerName: "Anita Sharma",
        petName: "MAX",
        mobile: "9123456789",
      ),
      DoctorSlotBooking(
        ownerName: "Vikas Patel",
        petName: "ROCKY",
        mobile: "9988776655",
      ),
    ],
  };

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );

    if (picked != null) {
      setState(() {
        selectedDate = picked;
        selectedSlot = null; // reset slot
      });
    }
  }

  String _formatDate(DateTime date) {
    return "${date.day.toString().padLeft(2, '0')}/"
        "${date.month.toString().padLeft(2, '0')}/"
        "${date.year}";
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "APPOINTMENTS",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 📅 Date selector
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              tileColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              leading: const Icon(Icons.calendar_today, color: Colors.blue),
              title: const Text(
                "Selected Date",
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                _formatDate(selectedDate),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.edit, color: Colors.blue),
                onPressed: _pickDate,
              ),
            ),

            const SizedBox(height: 16),

            // ⏰ Slot selection
            const Text(
              "AVAILABLE SLOTS",
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),

            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: slots.map((slot) {
                final bool isSelected = slot == selectedSlot;

                return ChoiceChip(
                  label: Text(slot),
                  selected: isSelected,
                  selectedColor: Colors.blue,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : Colors.black,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) {
                    setState(() {
                      selectedSlot = slot;
                    });
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 20),

            // 🐾 Appointment list
            if (selectedSlot != null)
              Expanded(
                child: _appointmentList(isDark),
              ),
          ],
        ),
      ),
    );
  }

  Widget _appointmentList(bool isDark) {
    final list = slotAppointments[selectedSlot] ?? [];

    if (list.isEmpty) {
      return const Center(
        child: Text(
          "No appointments for this slot",
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return ListView.builder(
      itemCount: list.length,
      itemBuilder: (context, index) {
        final booking = list[index];

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? Colors.white24 : Colors.grey.shade300,
            ),
          ),
          child: Column(
            children: [
              _infoRow("Owner", booking.ownerName),
              _infoRow("Pet", booking.petName),
              _infoRow("Mobile", booking.mobile),
            ],
          ),
        );
      },
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              "$label:",
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            flex: 6,
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
