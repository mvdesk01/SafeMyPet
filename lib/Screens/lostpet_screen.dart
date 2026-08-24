// lib/screens/lostpet_screen.dart
import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:pet_alert/api/lost_pet_service.dart';
import 'package:pet_alert/api/pet_info_service.dart';
import 'package:pet_alert/theme_notifier.dart';
import '../api/app_logger.dart';
import '../session_manager.dart';

class LostpetScreen extends StatefulWidget {
  final List<Map<String, dynamic>>? initialPets;

  const LostpetScreen({super.key, this.initialPets});

  @override
  State<LostpetScreen> createState() => _LostpetScreenState();
}

class _LostpetScreenState extends State<LostpetScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _pets = [];
  String? _error;

  int _ownerId = 0;

  bool _isOwnerLoading = true;

  // search query
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  // selection + report form state (inline)
  Map<String, dynamic>? _selectedPet;
  DateTime _selectedDateTime = DateTime.now();
  final TextEditingController _inlineDescCtrl = TextEditingController();
  bool _submitting = false;

  // "empty" field visible when no pet selected
  final TextEditingController _emptyFieldController = TextEditingController();

  bool _initialLoadDone = false; // 👈 ADD THIS

  @override
  void initState() {
    super.initState();
    _loadOwnerId(); // 🔥 ownerId first, pets later
  }

  @override
  void dispose() {
    _inlineDescCtrl.dispose();
    _emptyFieldController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _sortLostPetsLast(
    List<Map<String, dynamic>> pets,
  ) {
    final active = <Map<String, dynamic>>[];
    final lost = <Map<String, dynamic>>[];

    for (final pet in pets) {
      final status = _getPetField<String>(pet, [
        'Status',
        'PetStatus',
        'status',
      ])?.toUpperCase();

      if (status == 'L') {
        lost.add(pet); // 🔴 lost pets
      } else {
        active.add(pet); // 🟢 active / others
      }
    }

    return [...active, ...lost]; // ✅ lost pets at the end
  }

  Future<void> _loadOwnerId() async {
    try {
      final ownerIdStr = await SessionManager.getOwnerId();
      final ownerId = int.tryParse(ownerIdStr ?? "0") ?? 0;

      if (!mounted) return;

      setState(() {
        _ownerId = ownerId;
        _isOwnerLoading = false;
      });

      logger.i("✅ OwnerID loaded from SharedPref: $_ownerId");

      // ✅ LOAD PETS ONLY AFTER OWNER ID IS READY
      await _initPets();
    } catch (e, st) {
      logger.e("❌ Failed to load OwnerID", error: e, stackTrace: st);
      if (mounted) setState(() => _isOwnerLoading = false);
    }
  }

  Future<void> _initPets() async {
    if (_initialLoadDone) {
      logger.i("⛔ Skipping pet load (already done)");
      return;
    }

    _initialLoadDone = true; // 🔒 lock immediately

    // Case 1: Pets already passed
    if (widget.initialPets != null && widget.initialPets!.isNotEmpty) {
      setState(() {
        _pets = _sortLostPetsLast(
          List<Map<String, dynamic>>.from(widget.initialPets!),
        );
        _selectedPet = _pets.first;
        _selectedDateTime = DateTime.now();
        _isLoading = false;
      });
      return;
    }

    // Case 2: Fetch from API
    await _loadPetDetails();
  }

  bool _isFetching = false;

  Future<void> _loadPetDetails() async {
    if (_ownerId <= 0) {
      logger.e("⛔ Skipping pet fetch: invalid OwnerID=$_ownerId");
      return;
    }

    if (_isFetching) {
      logger.w("⛔ Duplicate fetch prevented");
      return;
    }

    _isFetching = true;

    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final petList = await PetListService()
          .getPetsByOwnerID(_ownerId)
          .timeout(const Duration(seconds: 25));

      if (!mounted) return;

      final sortedPets = _sortLostPetsLast(
        List<Map<String, dynamic>>.from(petList),
      );

      setState(() {
        _pets = sortedPets;
        _selectedPet = _pets.isNotEmpty ? _pets.first : null;
        _selectedDateTime = DateTime.now();
      });
    } catch (e, st) {
      logger.e("ERROR LOADING PETS", error: e, stackTrace: st);
      if (mounted) setState(() => _error = e.toString());
    } finally {
      _isFetching = false;
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // returns filtered pet list based on _searchQuery
  List<Map<String, dynamic>> get _filteredPets {
    if (_searchQuery.trim().isEmpty) return _pets;
    final q = _searchQuery.trim().toLowerCase();
    return _pets.where((pet) {
      final name =
          _getPetField<String>(pet, [
            'PetName',
            'Pet',
            'Name',
          ])?.toLowerCase() ??
          '';
      final species =
          _getPetField<String>(pet, [
            'SpeciesName',
            'BreedName',
          ])?.toLowerCase() ??
          '';
      return name.contains(q) || species.contains(q);
    }).toList();
  }

  Widget _shimmerPetCard(Color cardColor) {
    return Container(
      width: 140,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: cardColor.withOpacity(0.6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            height: 100,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.3),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(height: 14, width: 80, color: Colors.grey.withOpacity(0.3)),
          const SizedBox(height: 6),
          Container(
            height: 12,
            width: 60,
            color: Colors.grey.withOpacity(0.25),
          ),
        ],
      ),
    );
  }

  Widget _buildPetShimmerList(Color cardColor) {
    return SizedBox(
      height: 170,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        itemCount: 4,
        itemBuilder: (_, __) => _shimmerPetCard(cardColor),
      ),
    );
  }

  T? _getPetField<T>(Map<String, dynamic> pet, List<String> keys) {
    for (final k in keys) {
      if (pet.containsKey(k) && pet[k] != null) return pet[k] as T;
    }
    return null;
  }

  void _selectPetOrToggle(Map<String, dynamic> pet) {
    // toggle selection: tap same pet -> deselect
    if (_selectedPet != null) {
      final currentId = _getPetField<dynamic>(_selectedPet!, [
        "PetID",
        "PetId",
        "petid",
        "ID",
        "id",
      ]);
      final tappedId = _getPetField<dynamic>(pet, [
        "PetID",
        "PetId",
        "petid",
        "ID",
        "id",
      ]);
      if (currentId != null &&
          tappedId != null &&
          currentId.toString() == tappedId.toString()) {
        setState(() {
          _selectedPet = null;
          _inlineDescCtrl.clear();
          _selectedDateTime = DateTime.now();
        });
        return;
      }
    }

    setState(() {
      _selectedPet = pet;
      _inlineDescCtrl.clear();
      _selectedDateTime = DateTime.now();
    });
  }

  Future<void> _pickDateTimeInline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
    );
    if (time == null) return;
    setState(
      () => _selectedDateTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
    );
  }

  Future<void> _doReportInline() async {
    final petIdDynamic = _getPetField<dynamic>(_selectedPet ?? {}, [
      "PetID",
      "PetId",
      "petid",
      "ID",
      "id",
    ]);

    final petID = petIdDynamic == null
        ? null
        : int.tryParse(petIdDynamic.toString());

    if (petID == null) {
      Fluttertoast.showToast(msg: "Pet ID not available");
      return;
    }

    if (_inlineDescCtrl.text.trim().isEmpty) {
      Fluttertoast.showToast(msg: "Please enter description");
      return;
    }

    setState(() => _submitting = true);

    try {
      final resp = await LostPetService().reportLostPet(
        petID: petID,
        ownerID: _ownerId,
        lostDateTime: _selectedDateTime,
        description: _inlineDescCtrl.text.trim(),
      );

      // ❌ error case
      if (resp.containsKey('error')) {
        Fluttertoast.showToast(
          msg: resp['message']?.toString() ?? resp['error'].toString(),
        );
        return;
      }

      // ✅ SUCCESS → show backend message directly
      final backendMessage =
          resp['OutPutResult'] ?? resp['message'] ?? "Reported successfully";

      Fluttertoast.showToast(msg: backendMessage.toString());

      await Future.delayed(const Duration(milliseconds: 600));

      if (!mounted) return;

      Navigator.pop(context, true); // ✅ return success flag
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed: $e");
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  // Helper to format date/time as: dd-mm-yyyy hh:mm AM/PM (12-hour)
  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    final y = local.year.toString();
    final hour24 = local.hour;
    final minute = local.minute.toString().padLeft(2, '0');

    final period = hour24 >= 12 ? 'PM' : 'AM';
    int hour12 = hour24 % 12;
    if (hour12 == 0) hour12 = 12;
    final hh = hour12.toString().padLeft(2, '0');

    return '$d-$m-$y $hh:$minute $period';
  }

  Widget _buildSearchBar(
    Color secondaryText,
    Color panelColor,
    Color shadowColor,
  ) {
    const barBackground = Colors.white;
    final iconColor = Colors.black54;
    final hintColor = Colors.black45;
    final borderRadius = BorderRadius.circular(12);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: Material(
        elevation: 4,
        borderRadius: borderRadius,
        color: barBackground,
        // white
        shadowColor: shadowColor,
        child: TextField(
          controller: _searchCtrl,
          onSubmitted: (q) {
            Fluttertoast.showToast(msg: 'Searching for "$q"');
          },
          onChanged: (v) {
            setState(() => _searchQuery = v);
          },
          decoration: InputDecoration(
            prefixIcon: Icon(Icons.search, color: iconColor),
            hintText: "Search pets name..",
            hintStyle: TextStyle(color: hintColor),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.clear, color: iconColor),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                : null, // ✅ no icon when empty
          ),

          style: const TextStyle(color: Colors.black87),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);
    final isDark = themeNotifier.isDark;

    // prefer Theme colors where possible
    final theme = Theme.of(context);
    final primaryText = isDark ? Colors.white : Colors.blue.shade900;
    final secondaryText = isDark ? Colors.grey.shade300 : Colors.black87;

    // background gradient (keeps existing look but feels cohesive)
    final backgroundGradient = isDark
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

    // use adaptive panel/card colors instead of hard-coded white always
    final panelColor = isDark
        ? Colors.white.withOpacity(.04)
        : Colors.white.withOpacity(.22);
    final cardColor = isDark
        ? Colors.white.withOpacity(.04)
        : Colors.white.withOpacity(.95);

    // icon color more visible in dark mode
    final iconColor = isDark ? Colors.blue.shade200 : Colors.blueAccent;

    // Input decoration defaults
    final inputFillColor = panelColor;
    final inputHintColor = isDark ? Colors.white70 : Colors.black45;
    final borderColor = isDark ? Colors.white12 : Colors.black12;
    final focusedBorderColor = isDark
        ? Colors.blue.shade300
        : Colors.blue.shade700;

    // if search filter hides selected pet, deselect it
    if (_selectedPet != null) {
      final selId = _getPetField<dynamic>(_selectedPet!, [
        "PetID",
        "PetId",
        "petid",
        "ID",
        "id",
      ])?.toString();
      final found = _filteredPets.any(
        (p) =>
            _getPetField<dynamic>(p, [
              "PetID",
              "PetId",
              "petid",
              "ID",
              "id",
            ])?.toString() ==
            selId,
      );
      if (!found) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted)
            setState(() {
              _selectedPet = null;
              _inlineDescCtrl.clear();
              _selectedDateTime = DateTime.now();
            });
        });
      }
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent, // 🔥 IMPORTANT
      appBar: AppBar(
        title: Text(
          "Report Lost Pet",
          style: TextStyle(color: primaryText, fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: primaryText),
        centerTitle: true,
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(gradient: backgroundGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // SEARCH FIELD: using the provided widget
                _buildSearchBar(
                  secondaryText,
                  panelColor,
                  Colors.black.withOpacity(.08),
                ),

                const SizedBox(height: 10),

                // body area
                // body area
                (_isLoading || !_initialLoadDone)
                    ? _buildPetShimmerList(cardColor)
                    : _error != null
                    ? Center(
                        child: Text(
                          "Failed to load pets.\n$_error",
                          style: TextStyle(color: secondaryText),
                          textAlign: TextAlign.center,
                        ),
                      )
                    : _pets.isEmpty
                    ? Center(
                        child: Text(
                          "No pets found",
                          style: TextStyle(color: secondaryText),
                          textAlign: TextAlign.center,
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 10),

                          // HORIZONTAL LIST (uses filtered pets)
                          SizedBox(
                            height: 170,
                            child: _filteredPets.isEmpty
                                ? Center(
                                    child: Text(
                                      "No pets match \"$_searchQuery\".",
                                      style: TextStyle(color: secondaryText),
                                    ),
                                  )
                                : ListView.builder(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: _filteredPets.length,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    itemBuilder: (context, index) {
                                      final pet = _filteredPets[index];
                                      final photoUrl =
                                          _getPetField<String>(pet, [
                                            'Photo',
                                            'PhotoPath',
                                            'Image',
                                          ]) ??
                                          "";
                                      final petName =
                                          _getPetField<String>(pet, [
                                            'PetName',
                                            'Pet',
                                            'Name',
                                          ]) ??
                                          "Unnamed";
                                      final species =
                                          _getPetField<String>(pet, [
                                            'SpeciesName',
                                            'BreedName',
                                          ]) ??
                                          '';

                                      final isSelected =
                                          _selectedPet != null &&
                                          _getPetField<dynamic>(_selectedPet!, [
                                                "PetID",
                                                "PetId",
                                                "petid",
                                                "ID",
                                                "id",
                                              ])?.toString() ==
                                              _getPetField<dynamic>(pet, [
                                                "PetID",
                                                "PetId",
                                                "petid",
                                                "ID",
                                                "id",
                                              ])?.toString();

                                      final status = _getPetField<String>(pet, [
                                        'Status',
                                        'PetStatus',
                                        'status',
                                      ])?.toUpperCase();
                                      final isLost = status == 'L';

                                      return Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8.0,
                                        ),
                                        child: GestureDetector(
                                          onTap: () {
                                            if (isLost) {
                                              Fluttertoast.showToast(
                                                msg:
                                                    "This pet is already reported lost",
                                              );
                                              return;
                                            }
                                            _selectPetOrToggle(pet);
                                          },
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 200,
                                            ),
                                            width: 140,
                                            decoration: BoxDecoration(
                                              color: cardColor,
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              border: Border.all(
                                                color: isSelected
                                                    ? (isDark
                                                          ? Colors.blue.shade300
                                                          : Colors
                                                                .blue
                                                                .shade700)
                                                    : borderColor,
                                                width: isSelected ? 2 : 1,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withOpacity(.08),
                                                  blurRadius: 8,
                                                  offset: const Offset(0, 4),
                                                ),
                                              ],
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.center,
                                              children: [
                                                ClipRRect(
                                                  borderRadius:
                                                      const BorderRadius.vertical(
                                                        top: Radius.circular(
                                                          14,
                                                        ),
                                                      ),
                                                  child: Container(
                                                    height: 100,
                                                    width: double.infinity,
                                                    color: Colors.grey
                                                        .withOpacity(
                                                          isDark ? 0.08 : 0.08,
                                                        ),
                                                    child: Stack(
                                                      children: [
                                                        // 🖼 Pet Image (greyed if lost)
                                                        Positioned.fill(
                                                          child:
                                                              photoUrl
                                                                  .isNotEmpty
                                                              ? CachedNetworkImage(
                                                                  imageUrl:
                                                                      photoUrl,
                                                                  fit: BoxFit
                                                                      .cover,

                                                                  placeholder:
                                                                      (
                                                                        _,
                                                                        __,
                                                                      ) => Center(
                                                                        child: CircularProgressIndicator(
                                                                          strokeWidth:
                                                                              2,
                                                                          color:
                                                                              iconColor,
                                                                        ),
                                                                      ),

                                                                  errorWidget:
                                                                      (
                                                                        _,
                                                                        __,
                                                                        ___,
                                                                      ) => Center(
                                                                        child: Icon(
                                                                          //
                                                                          Icons
                                                                              .pets,
                                                                          size:
                                                                              44,
                                                                          color:
                                                                              iconColor,
                                                                        ),
                                                                      ),
                                                                )
                                                              : Center(
                                                                  child: Icon(
                                                                    Icons.pets,
                                                                    size: 44,
                                                                    color:
                                                                        iconColor,
                                                                  ),
                                                                ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 10),
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 8.0,
                                                      ),
                                                  child: Text(
                                                    petName,
                                                    style: TextStyle(
                                                      color: primaryText,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      fontSize: 14,
                                                    ),
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    maxLines: 1,
                                                    textAlign: TextAlign.center,
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 8.0,
                                                      ),
                                                  child: Text(
                                                    species,
                                                    style: TextStyle(
                                                      color: secondaryText,
                                                      fontSize: 12,
                                                    ),
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    maxLines: 1,
                                                    textAlign: TextAlign.center,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          ),

                          const SizedBox(height: 10),

                          // INLINE LOST DETAILS ONLY WHEN SELECTED
                          if (_selectedPet != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 12,
                              ), // <-- added spacing
                              child: Container(
                                padding: const EdgeInsets.all(19),
                                decoration: BoxDecoration(
                                  color: cardColor,
                                  borderRadius: BorderRadius.circular(19),
                                  border: Border.all(color: borderColor),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // ⚠ Warning message
                                    Container(
                                      margin: const EdgeInsets.only(bottom: 14),
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.orange.withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: Colors.orange.withOpacity(0.4),
                                        ),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Icon(
                                            Icons.info_outline,
                                            color: Colors.orange,
                                            size: 20,
                                          ),

                                          const SizedBox(width: 10),

                                          Expanded(
                                            child: Text(
                                              "Microchip registration is mandatory before reporting a pet as lost.",
                                              style: TextStyle(
                                                color: isDark
                                                    ? Colors.orange.shade200
                                                    : Colors.orange.shade900,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    Text(
                                      "Lost Details",
                                      style: TextStyle(
                                        color: primaryText,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 8),

                                    // show pet name + species here
                                    Builder(
                                      builder: (_) {
                                        final petName =
                                            _getPetField<String>(
                                              _selectedPet!,
                                              ['PetName', 'Pet', 'Name'],
                                            ) ??
                                            "Unnamed";
                                        final species =
                                            _getPetField<String>(
                                              _selectedPet!,
                                              ['SpeciesName', 'BreedName'],
                                            ) ??
                                            "";
                                        return Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              "Pet Name:- $petName",
                                              style: TextStyle(
                                                color: primaryText,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            if (species.isNotEmpty)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 4.0,
                                                ),
                                                child: Text(
                                                  "Species:- $species",
                                                  style: TextStyle(
                                                    color: secondaryText,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                            const SizedBox(height: 10),
                                          ],
                                        );
                                      },
                                    ),

                                    // Date + Time Picker
                                    GestureDetector(
                                      onTap: _pickDateTimeInline,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 12,
                                          horizontal: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          color: panelColor,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: borderColor,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.calendar_today,
                                              color: iconColor,
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Text(
                                                _formatDateTime(
                                                  _selectedDateTime,
                                                ),
                                                style: TextStyle(
                                                  color: secondaryText,
                                                ),
                                              ),
                                            ),
                                            TextButton(
                                              onPressed: _pickDateTimeInline,
                                              style: TextButton.styleFrom(
                                                foregroundColor: iconColor,
                                              ),
                                              child: const Text("Change"),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 10),

                                    // Description
                                    TextFormField(
                                      controller: _inlineDescCtrl,
                                      maxLines: 4,
                                      decoration: InputDecoration(
                                        hintText:
                                            "Where/when did you lose your pet? Add landmarks, collars, tags, etc.",
                                        hintStyle: TextStyle(
                                          color: inputHintColor,
                                          fontSize: 14,
                                        ),
                                        filled: true,
                                        fillColor: inputFillColor,
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          borderSide: BorderSide(
                                            color: borderColor,
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          borderSide: BorderSide(
                                            color: focusedBorderColor,
                                          ),
                                        ),
                                      ),
                                      style: TextStyle(color: primaryText),
                                    ),

                                    const SizedBox(height: 12),

                                    // Report Button
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton(
                                        onPressed: _submitting
                                            ? null
                                            : _doReportInline,
                                        style: ElevatedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 14,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          backgroundColor: isDark
                                              ? Colors.blue.shade600
                                              : Colors.blue.shade700,
                                          foregroundColor: Colors.white,
                                        ),
                                        child: _submitting
                                            ? const SizedBox(
                                                height: 18,
                                                width: 18,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color: Colors.white,
                                                    ),
                                              )
                                            : const Text(
                                                "Report Lost",
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  color: Colors.white,
                                                ),
                                              ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                          const SizedBox(height: 12),
                        ],
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
