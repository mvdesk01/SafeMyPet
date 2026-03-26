import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api/alert_service.dart';
import '../theme_notifier.dart';

class NotificationScreen extends StatefulWidget {
  final String ownerID;
  const NotificationScreen({required this.ownerID,
    super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> with SingleTickerProviderStateMixin{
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

    _loadAlerts();
  }
  Map<String, List<AlertModel>> groupAlertsByPet(
      List<AlertModel> alerts,
      ) {
    final Map<String, List<AlertModel>> grouped = {};

    for (final alert in alerts) {
      final rawName = alert.petName.trim();

      if (rawName.isEmpty) continue;

      // 🔑 NORMALIZATION
      final key = rawName.toLowerCase();

      grouped.putIfAbsent(key, () => []).add(alert);
    }

    return grouped;
  }

  TextStyle _titleStyle(Color color) => TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.8,
    color: color,
  );

  TextStyle _subtitleStyle(Color color) => TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.4,
    color: color,
  );

  TextStyle _bodyStyle(Color color) => TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.5,
    color: color,
  );

  TextStyle _countStyle(Color color) => TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.6,
    color: color.withOpacity(0.85),
  );

  // Future<void> _loadAlerts() async {
  //   try {
  //
  //     final list =
  //     await AlertService().getAlerts(ownerID: widget.ownerID);
  //
  //     if (!mounted) return;
  //     setState(() {
  //       _alerts = list;
  //       _loading = false;
  //     });
  //   } catch (_) {
  //     if (mounted) setState(() => _loading = false);
  //   }
  // }

/*  Future<void> _loadAlerts() async {
    try {

      final list =
      await AlertService().getAlerts(ownerID: widget.ownerID);

      if (!mounted) return;

      final grouped = _groupAlertsByPet(list);

      setState(() {
        _groupedAlerts = grouped;
        _loading = false;
      });
      // 🔥 start stagger animation
      _controller.forward(from: 0);

    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }*/

  Future<void> _loadAlerts() async {
    try {
      final list =
      await AlertService().getAlerts(ownerID: widget.ownerID);

      debugPrint("RAW alerts: ${list.length}");

      final grouped = groupAlertsByPet(list);

      debugPrint("GROUPED pets: ${grouped.length}");

      if (!mounted) return;

      setState(() {
        _groupedAlerts = grouped;
        _loading = false;
      });

      if (grouped.isNotEmpty) {
        _controller.forward(from: 0);
      }
    } catch (e) {
      debugPrint("Alert load error: $e");
      if (mounted) setState(() => _loading = false);
    }
  }


  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeNotifier>(context).isDark;
    final entries = _groupedAlerts.entries.toList();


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
        ? const Color(0xFF0F1724).withOpacity(0.85)
        : Colors.white;

    final primaryText = isDark ? Colors.white : Colors.blue.shade900;
    final secondaryText =
    isDark ? Colors.grey.shade300 : Colors.blueGrey.shade700;

    return Scaffold(
        appBar: AppBar(
          title: const Text(
            "NOTIFICATIONS",
            style: TextStyle(
              fontWeight: FontWeight.w700,
            ),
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
       : ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: entries.length,
          itemBuilder: (_, index) {
            final petName = entries[index].key;
            final alerts = entries[index].value;

            final start = index * 0.1;
            final end = start + 0.4;

            final animation = CurvedAnimation(
              parent: _controller,
              curve: Interval(
                start.clamp(0.0, 1.0),
                end.clamp(0.0, 1.0),
                curve: Curves.easeOutCubic,
              ),
            );

            return AnimatedBuilder(
              animation: animation,
              builder: (_, child) => Opacity(
                opacity: animation.value,
                child: Transform.translate(
                  offset: Offset(0, 40 * (1 - animation.value)),
                  child: child,
                ),
              ),
              child: _groupedNotificationCard(
                petName,
                alerts,
                cardColor,
                primaryText,
                secondaryText,
              ),
            );
          },
        )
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
            color: Colors.black.withOpacity(0.15),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 🔴 HEADER
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notifications_active,
                  color: Colors.redAccent,
                ),
              ),
              const SizedBox(width: 12),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: petName.toUpperCase(),
                      style: _titleStyle(primaryText),
                    ),
                    TextSpan(
                      text: "  (${alerts.length})",
                      style: _countStyle(primaryText),
                    ),
                  ],
                ),
              ),

            ],
          ),

          const SizedBox(height: 12),

          // 🔹 ALERT LIST
          ...alerts.map(
                (alert) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("• ",
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  Text(
                    alert.remark,
                    style: _bodyStyle(secondaryText),
                  ),

                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
    Widget _emptyState(Color primaryText, Color secondaryText) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_none,
              size: 64, color: secondaryText.withOpacity(0.6)),
          const SizedBox(height: 12),
          Text(
            "No notifications",
            style: TextStyle(
              color: primaryText,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "You're all caught up 🎉",
            style: TextStyle(color: secondaryText),
          ),
        ],
      ),
    );
  }
}
