import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/doctoralerts_service.dart';
import '../theme_notifier.dart';

class DoctorNotificationScreen extends StatefulWidget {
  final int doctorID;

  const DoctorNotificationScreen({
    Key? key,
    required this.doctorID,
  }) : super(key: key);

  @override
  State<DoctorNotificationScreen> createState() =>
      _DoctorNotificationScreenState();
}

class _DoctorNotificationScreenState
    extends State<DoctorNotificationScreen>
    with SingleTickerProviderStateMixin {

  bool _loading = true;
  List<AlertModel> _alerts = [];
  late AnimationController _controller;
  late Map<String, List<AlertModel>> _groupedAlerts = {};

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    try {
      final list = await DoctorAlertService()
          .getdoctorAlerts(
          doctorID: widget.doctorID.toString());

      final grouped = _groupAlertsByPet(list);

      if (!mounted) return;

      setState(() {
        _alerts = list;
        _groupedAlerts = grouped;
        _loading = false;
      });

      if (grouped.isNotEmpty) {
        _controller.forward(from: 0);
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Map<String, List<AlertModel>> _groupAlertsByPet(
      List<AlertModel> alerts) {

    final Map<String, List<AlertModel>> grouped = {};

    for (final alert in alerts) {
      final key = alert.petName.trim().toLowerCase();

      if (key.isEmpty) continue;

      grouped.putIfAbsent(key, () => []).add(alert);
    }

    return grouped;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark =
        Provider.of<ThemeNotifier>(context).isDark;

    final bgGradient = isDark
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
        ? Colors.white.withOpacity(0.06)
        : Colors.white;

    final primaryText =
    isDark ? Colors.white : Colors.blue.shade900;

    final secondaryText =
    isDark ? Colors.grey.shade300 : Colors.blueGrey.shade700;

    final entries = _groupedAlerts.entries.toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "NOTIFICATIONS",
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(gradient: bgGradient),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _groupedAlerts.isEmpty
            ? _emptyState(primaryText, secondaryText)
            : Column(
          children: [
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: entries.length,
                itemBuilder: (_, index) {

                  final petName =
                      entries[index].key;
                  final alerts =
                      entries[index].value;

                  final start = index * 0.1;
                  final end = start + 0.4;

                  final animation =
                  CurvedAnimation(
                    parent: _controller,
                    curve: Interval(
                      start.clamp(0.0, 1.0),
                      end.clamp(0.0, 1.0),
                      curve:
                      Curves.easeOutCubic,
                    ),
                  );

                  return AnimatedBuilder(
                    animation: animation,
                    builder: (_, child) =>
                        Opacity(
                          opacity:
                          animation.value,
                          child:
                          Transform.translate(
                            offset: Offset(
                                0,
                                40 *
                                    (1 -
                                        animation
                                            .value)),
                            child: child,
                          ),
                        ),
                    child:
                    _groupedNotificationCard(
                      petName,
                      alerts,
                      cardColor,
                      primaryText,
                      secondaryText,
                    ),
                  );
                },
              ),
            ),

            // 🔵 Footer
            Container(
              padding:
              const EdgeInsets.all(14),
              width: double.infinity,
              color:
              Colors.blue.withOpacity(0.08),
              child: const Text(
                "For more information, go to Appointment screen.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _groupedNotificationCard(
      String petName,
      List<AlertModel> alerts,
      Color cardColor,
      Color primaryText,
      Color secondaryText,
      ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color:
            Colors.black.withOpacity(0.15),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [

          // 🔴 Header
          Row(
            children: [
              Container(
                padding:
                const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red
                      .withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons
                      .notifications_active,
                  color:
                  Colors.redAccent,
                ),
              ),
              const SizedBox(width: 12),

              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text:
                      petName.toUpperCase(),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight:
                        FontWeight.w800,
                        letterSpacing:
                        0.8,
                        color:
                        primaryText,
                      ),
                    ),
                    TextSpan(
                      text:
                      "  (${alerts.length})",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                        FontWeight.w700,
                        color: primaryText
                            .withOpacity(
                            0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // 🔹 Alert List
          ...alerts.map(
                (alert) => Padding(
              padding:
              const EdgeInsets.only(
                  bottom: 8),
              child: Row(
                crossAxisAlignment:
                CrossAxisAlignment
                    .start,
                children: [
                  const Text("• ",
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight:
                          FontWeight
                              .bold)),
                  Expanded(
                    child: Text(
                      alert.remark,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color:
                        secondaryText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(
      Color primaryText,
      Color secondaryText) {
    return Center(
      child: Column(
        mainAxisAlignment:
        MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_none,
              size: 64,
              color:
              secondaryText.withOpacity(
                  0.6)),
          const SizedBox(height: 12),
          Text(
            "No notifications",
            style: TextStyle(
              color: primaryText,
              fontSize: 18,
              fontWeight:
              FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "You're all caught up 🎉",
            style: TextStyle(
                color: secondaryText),
          ),
        ],
      ),
    );
  }
}

