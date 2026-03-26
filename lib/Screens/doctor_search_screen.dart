import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';

import '../api/doctor_search_service.dart';
import '../theme_notifier.dart';
import 'Doctordetailsscreen.dart';

//again
class DoctorSearchScreen extends StatefulWidget {
  const DoctorSearchScreen({super.key});

  @override
  State<DoctorSearchScreen> createState() => _DoctorSearchScreenState();
}

class _DoctorSearchScreenState extends State<DoctorSearchScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;

  bool _isLoading = false;
  List<Map<String, String>> _doctors = [];

  CancelToken? _cancelToken;
  int _requestCounter = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  // -----------------------------
  // LIVE SEARCH
  // -----------------------------
  void _onSearchChanged(String value) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    final query = value.trim();

    if (query.length < 2) {
      setState(() {
        _doctors.clear();
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _isLoading = true; // start immediately
    });

    _debounce = Timer(const Duration(milliseconds: 600), () {
      _searchDoctors(query);
    });
  }

//
  Future<void> _searchDoctors(String query) async {
    if (!mounted) return;

    // 🔥 Cancel previous request
    _cancelToken?.cancel("New search started");

    _cancelToken = CancelToken();

    final int currentRequest = ++_requestCounter;

    try {
      final result = await DoctorSearchService().searchDoctors(
        searchBy: query,
        cancelToken: _cancelToken,
      );

      if (!mounted) return;

      // 🚫 Ignore if not latest request
      if (currentRequest != _requestCounter) return;

      setState(() {
        _doctors = result;
        _isLoading = false;
      });

    } catch (e) {
      if (!mounted) return;

      // 🚫 Ignore cancelled requests
      if (e is DioException && e.type == DioExceptionType.cancel) {
        return;
      }

      // 🚫 Ignore outdated responses
      if (currentRequest != _requestCounter) return;

      setState(() => _isLoading = false);
      Fluttertoast.showToast(msg: "Failed to load doctors");
    }
  }
  @override
  Widget build(BuildContext context) {
    final bool isDark = context.watch<ThemeNotifier>().isDark;

    final gradient = LinearGradient(
      colors: isDark
          ? const [Color(0xFF0F1724), Color(0xFF122231)]
          : const [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );

    final primaryText = isDark ? Colors.white : Colors.black87;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "Find the right doctor",
          style: TextStyle(color: primaryText, fontWeight: FontWeight.w700),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(gradient: gradient),
        child: SafeArea(
          child: Column(
            children: [
              // 🔍 SEARCH BAR (TALLER)
              _searchBar(isDark),

              // 🔄 LOADER
              if (_isLoading) _loadingView(),

              // 📋 RESULT / EMPTY
              Expanded(
                child: _doctors.isEmpty
                    ? _emptyState(isDark)
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _doctors.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          return _doctorCard(_doctors[index], isDark);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // -----------------------------
  // SEARCH BAR (INCREASED HEIGHT)
  // -----------------------------
  Widget _searchBar(bool isDark) {
    return Container(
      height: 64,
      // 🔥 INCREASED HEIGHT
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: isDark
            ? Colors.white.withOpacity(0.08)
            : Colors.white.withOpacity(0.95),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.4 : 0.15),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Center(
        child: TextField(
          controller: _searchCtrl,
          onChanged: _onSearchChanged,
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black,
            fontSize: 16,
          ),
          decoration: InputDecoration(
            hintText: "Doctor name, city or pincode",
            hintStyle: TextStyle(
              color: isDark ? Colors.white60 : Colors.black45,
            ),
            prefixIcon: Icon(
              Icons.search_rounded,
              size: 26,
              color: isDark ? Colors.white70 : Colors.black54,
            ),
            border: InputBorder.none,
          ),
        ),
      ),
    );
  }

  // -----------------------------
  // EMPTY STATE
  // -----------------------------
  Widget _emptyState(bool isDark) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.12),
            ),
            child: Icon(
              Icons.medical_services_outlined,
              size: 40,
              color: isDark ? Colors.white70 : Colors.black45,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            "Start searching for doctors",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              "Find doctors by name, city or pincode and book an appointment",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -----------------------------
  // LOADING VIEW
  // -----------------------------
  Widget _loadingView() {
    return const Padding(
      padding: EdgeInsets.only(top: 12),
      child: Column(
        children: [
          CircularProgressIndicator(strokeWidth: 2),
          SizedBox(height: 8),
          Text("Searching doctors...", style: TextStyle(fontSize: 13)),
        ],
      ),
    );
  }

  // -----------------------------
  // DOCTOR CARD
  // -----------------------------
  Widget _doctorCard(Map<String, String> d, bool isDark) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => DoctorDetailScreen(doctor: d)),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    Colors.white.withOpacity(0.10),
                    Colors.white.withOpacity(0.03),
                  ]
                : [Colors.white, Colors.white.withOpacity(0.85)],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.35 : 0.12),
              blurRadius: 16,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            // 👤 AVATAR
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.blue.withOpacity(0.15),
              ),
              child: const Icon(Icons.person, color: Colors.blue, size: 30),
            ),

            const SizedBox(width: 14),

            // 📄 INFO
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    d['doctorName'] ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "${d['experience']} yrs experience",
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? Colors.white70 : Colors.black54,
                    ),
                  ),
                ],
              ),
            ),

            // 👉 CTA
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.blue.withOpacity(0.12),
              ),
              child: const Text(
                "Book",
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.blue,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
