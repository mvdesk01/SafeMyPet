import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

import '../api/doctor_pet_service.dart';
import '../api/pet_info_service.dart';
import '../service/log_file_manager.dart';
import '../theme_notifier.dart';
import 'doctor_pet_details.dart';
import 'package:flutter/foundation.dart';

///
class DoctorPetListScreen extends StatefulWidget {
  final int ownerId;
  final String ownername;

  const DoctorPetListScreen({
    super.key,
    required this.ownerId,
    required this.ownername,
  });

  @override
  State<DoctorPetListScreen> createState() => _DoctorPetListScreenState();
}
Uint8List? decodeHexImage(String hex) {
  try {
    return Uint8List.fromList(
      List.generate(
        hex.length ~/ 2,
            (i) => int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16),
      ),
    );
  } catch (_) {
    return null;
  }
}

class _DoctorPetListScreenState extends State<DoctorPetListScreen> {
  bool _loading = true;
  final TextEditingController _searchCtrl = TextEditingController();

  List<Map<String, dynamic>> _allPets = [];
  List<Map<String, dynamic>> _filteredPets = [];

  // 🔥 Image cache for lazy loading
  final Map<int, Uint8List?> _petImageCache = {};

  bool _loadAttempted = false;
  static const Duration _petLoadTimeout = Duration(seconds: 20);

  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _loadPets();
    _searchCtrl.addListener(_onSearchChanged);
  }

  Future<void> _loadPets({bool showToastOnFail = false}) async {
    setState(() {
      _loading = true;
      _loadAttempted = false;
    });

    try {
      final data = await PetListService()
          .getPetsByOwnerID(widget.ownerId)
          .timeout(_petLoadTimeout);

      setState(() {
        _allPets = data;
        _filteredPets = data;
        _loadAttempted = true;
        _loading = false;
      });
    } on TimeoutException {
      setState(() {
        _loadAttempted = true;
        _loading = false;
      });

      Fluttertoast.showToast(
        msg:
        "Taking longer than usual to load pets.\nPull down to refresh and try again.",
        toastLength: Toast.LENGTH_LONG,
        gravity: ToastGravity.BOTTOM,
      );
    } catch (e) {
      LogFileManager.writeLog(
          'Doctor_profile error loading pet list $e');

      setState(() {
        _loadAttempted = true;
        _loading = false;
      });

      if (showToastOnFail && mounted) {
        Fluttertoast.showToast(
          msg:
          "Unable to load pets.\nPull down to refresh and try again.",
          toastLength: Toast.LENGTH_LONG,
          gravity: ToastGravity.BOTTOM,
        );
      }
    }
  }


  // ---------------- SEARCH (DEBOUNCED) ----------------
  void _onSearchChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    _debounce = Timer(const Duration(milliseconds: 250), () {
      final query = _searchCtrl.text.trim().toLowerCase();

      setState(() {
        if (query.isEmpty) {
          _filteredPets = List.from(_allPets);
        } else {
          _filteredPets = _allPets.where((pet) {
            final name =
            (pet["PetName"] ?? "").toString().toLowerCase();
            return name.contains(query);
          }).toList();
        }
      });
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.removeListener(_onSearchChanged);
    _searchCtrl.dispose();
    super.dispose();
  }

  // ---------------- HEX → IMAGE (LAZY + CACHED) ----------------
  // Uint8List? _getPetImage(Map<String, dynamic> pet) {
  //   final int petId = pet["PetID"] ?? pet.hashCode;
  //
  //   if (_petImageCache.containsKey(petId)) {
  //     return _petImageCache[petId];
  //   }
  //
  //   final String hex = pet["Photo"] ?? "";
  //   if (hex.isEmpty) {
  //     _petImageCache[petId] = null;
  //     return null;
  //   }
  //
  //   try {
  //     final bytes = Uint8List.fromList(
  //       List.generate(
  //         hex.length ~/ 2,
  //             (i) =>
  //             int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16),
  //       ),
  //     );
  //
  //     _petImageCache[petId] = bytes;
  //     return bytes;
  //   } catch (_) {
  //     _petImageCache[petId] = null;
  //
  //     return null;
  //   }
  // }
  Uint8List? _getPetImage(Map<String, dynamic> pet) {
    final int petId = pet["PetID"] ?? pet.hashCode;

    // already decoded
    if (_petImageCache.containsKey(petId)) {
      return _petImageCache[petId];
    }

    final String hex = pet["Photo"] ?? "";
    if (hex.isEmpty) {
      _petImageCache[petId] = null;
      return null;
    }

    // mark as loading (avoid duplicate decode)
    _petImageCache[petId] = null;

    // 🚀 decode in background isolate
    compute(decodeHexImage, hex).then((bytes) {
      if (!mounted) return;

      setState(() {
        _petImageCache[petId] = bytes;
      });
    });

    // return placeholder now
    return null;
  }

  // ---------------- BUILD ----------------
  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeNotifier>(context).isDark;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const SizedBox.shrink(),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              ""
                  "Showing ${widget.ownername}'s Pets".toUpperCase(),
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 20,
              ),
            ),
          ),
        ),
      ),

      // appBar: AppBar(
      //   title: Text(
      //     "Showing ${widget.ownername}'s Pets".toUpperCase(),
      //     style: const TextStyle(
      //       fontWeight: FontWeight.bold,
      //       fontSize: 25,
      //     ),
      //   ),
      //   centerTitle: true,
      //   backgroundColor: Colors.transparent,
      //   elevation: 0,
      // ),
      body: Container(
        decoration: BoxDecoration(
          gradient: isDark
              ? const LinearGradient(
            colors: [Color(0xFF0F1724), Color(0xFF1C2B3A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
              : const LinearGradient(
            colors: [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: _loading
              ? _shimmerGrid(isDark)
              : Column(
            children: [
              _searchField(isDark),
              if (_searchCtrl.text.isNotEmpty)
                _searchInfo(isDark),
              // Expanded(
              //   child: _filteredPets.isEmpty
              //       ? _emptyState(
              //       isDark, _searchCtrl.text.isNotEmpty)
              //       : GridView.builder(
              //     cacheExtent: 600, // 🔥 smoother scroll
              //     padding: const EdgeInsets.fromLTRB(
              //         16, 8, 16, 16),
              //     gridDelegate:
              //     const SliverGridDelegateWithFixedCrossAxisCount(
              //       crossAxisCount: 2,
              //       mainAxisSpacing: 16,
              //       crossAxisSpacing: 16,
              //       childAspectRatio: 0.82,
              //     ),
              //     itemCount: _filteredPets.length,
              //     itemBuilder: (_, i) => _animatedPetCard(
              //         _filteredPets[i], isDark, i),
              //   ),
              // ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    await _loadPets(showToastOnFail: true);
                  },
                  child: _filteredPets.isEmpty
                      ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.5,
                        child: _emptyState(
                          isDark,
                          _searchCtrl.text.isNotEmpty,
                        ),
                      ),
                    ],
                  )
                      : GridView.builder(
                    cacheExtent: 600,
                    padding:
                    const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 0.82,
                    ),
                    itemCount: _filteredPets.length,
                    itemBuilder: (_, i) =>
                        _animatedPetCard(
                            _filteredPets[i], isDark, i),
                  ),
                ),
              ),

            ],
          ),
        ),
      ),
    );
  }

  // ---------------- SEARCH UI ----------------
  Widget _searchField(bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: TextField(
        controller: _searchCtrl,
        style: TextStyle(
          color: isDark ? Colors.white : Colors.black,
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          hintText: "Search pet",
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchCtrl.text.isNotEmpty
              ? IconButton(
            icon: const Icon(Icons.clear),
            onPressed: () {
              _searchCtrl.clear();
              _onSearchChanged();
            },
          )
              : null,
          filled: true,
          fillColor: isDark
              ? Colors.white.withOpacity(0.08)
              : Colors.white.withOpacity(0.95),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _searchInfo(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Text(
            "Found ${_filteredPets.length} pet(s)",
            style: TextStyle(
              color: isDark ? Colors.white70 : Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- PET CARD ----------------
  Widget _animatedPetCard(
      Map<String, dynamic> pet, bool isDark, int index) {
    final petImage = _getPetImage(pet);
    final petName = pet["PetName"] ?? "";

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.95, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      builder: (_, value, child) => Transform.scale(
        scale: value,
        child: child,
      ),
      child: GestureDetector(
        onTap: () async {
          final bool? updated = await Navigator.push(
            context,
            PageRouteBuilder(
              transitionDuration: const Duration(milliseconds: 300),
              pageBuilder: (_, animation, __) => FadeTransition(
                opacity: animation,
                child: DoctorPetDetailsPage(pet: pet),
              ),
            ),
          );

          if (updated == true) {
            await _loadPets(); // 🔥 THIS IS MANDATORY
          }
        },
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: isDark
                ? Colors.white.withOpacity(0.06)
                : Colors.white.withOpacity(0.45),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.12),
                blurRadius: 12,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 60,
                backgroundColor: Colors.blue,
                backgroundImage:
                petImage != null ? MemoryImage(petImage) : null,
                child: petImage == null
                    ? const Icon(Icons.pets,
                    size: 40, color: Colors.white)
                    : null,
              ),
              const SizedBox(height: 12),
              Text(
                petName.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- SHIMMER ----------------
  Widget _shimmerGrid(bool isDark) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 6,
      gridDelegate:
      const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
      ),
      itemBuilder: (_, __) => Shimmer.fromColors(
        baseColor:
        isDark ? Colors.grey.shade800 : Colors.grey.shade300,
        highlightColor:
        isDark ? Colors.grey.shade700 : Colors.grey.shade100,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
    );
  }

  // ---------------- EMPTY STATE ----------------
  // Widget _emptyState(bool isDark, bool searching) {
  //   return Center(
  //     child: Text(
  //       searching
  //           ? "No pets found matching your search"
  //           : "No pets registered under this owner",
  //       style: TextStyle(
  //         color: isDark ? Colors.white70 : Colors.black54,
  //         fontSize: 16,
  //       ),
  //     ),
  //   );
  // }
  Widget _emptyState(bool isDark, bool searching) {
    String message;

    if (searching) {
      message = "No pets found matching your search";
    } else if (!_loadAttempted) {
      message = "Loading pets… please wait";
    } else {
      message =
      "No pets loaded.\nPull down to refresh and try again.";
    }

    return Center(
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: isDark ? Colors.white70 : Colors.black54,
          fontSize: 16,
          height: 1.4,
        ),
      ),
    );
  }

}
