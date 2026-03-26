import 'dart:convert';
import 'dart:typed_data';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:pet_alert/api/lost_pet_service.dart';
import 'package:pet_alert/api/pet_info_service.dart';
import 'package:pet_alert/theme_notifier.dart';
import '../api/app_logger.dart';
import '../api/missing_pet_service.dart';

class FoundPetScreen extends StatefulWidget {
  final int ownerID;

  const FoundPetScreen({super.key, required this.ownerID});

  @override
  State<FoundPetScreen> createState() => _FoundpetScreenState();
}

class _FoundpetScreenState extends State<FoundPetScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _pets = [];
  String? _error;

  // search query
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  // selection + report form state (inline)
  Map<String, dynamic>? _selectedPet;
  DateTime _selectedDateTime = DateTime.now();
  final TextEditingController _inlineDescCtrl = TextEditingController();
  bool _submitting = false;

  int? _selectedIndex;


  // "empty" field visible when no pet selected
  final TextEditingController _emptyFieldController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadMissingPets();
  }

  @override
  void dispose() {
    _inlineDescCtrl.dispose();
    _emptyFieldController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _selectPetByIndex(int index) {
    setState(() {
      if (_selectedIndex == index) {
        // toggle off
        _selectedIndex = null;
        _selectedPet = null;
        _inlineDescCtrl.clear();
      } else {
        _selectedIndex = index;
        _selectedPet = _filteredPets[index];
        _inlineDescCtrl.clear();
      }
    });
  }


  Future<void> _loadMissingPets() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await MissingPetService().getMissingPetDetails();

      // Normalize response to List<Map<String, dynamic>>
      if (result is List) {
        _pets = List<Map<String, dynamic>>.from(result);
      } else if (result is Map<String, dynamic>) {
        _pets = [Map<String, dynamic>.from(result)];
      } else {
        throw Exception("Unexpected response type: ${result.runtimeType}");
      }

      // Select first pet if available
      if (_pets.isNotEmpty) {
        _selectedPet = _pets.first;
        _inlineDescCtrl.clear();
        _selectedDateTime = DateTime.now();
      } else {
        _selectedPet = null;
      }
    } catch (e) {
      _error = e.toString();
      _pets = [];
      _selectedPet = null;
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }


  // returns filtered pet list based on _searchQuery
  List<Map<String, dynamic>> get _filteredPets {
    if (_searchQuery.trim().isEmpty) return _pets;
    final q = _searchQuery.trim().toLowerCase();
    return _pets.where((pet) {
      final name = _getPetField<String>(pet, ['PetName', 'Pet', 'Name'])?.toLowerCase() ?? '';
      final species = _getPetField<String>(pet, ['SpeciesName', 'BreedName'])?.toLowerCase() ?? '';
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
          Container(
            height: 14,
            width: 80,
            color: Colors.grey.withOpacity(0.3),
          ),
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


  /// Defensive image decoding: supports data: URI, base64, and hex strings.
  /// Returns validated image bytes or null.
  Uint8List? _decodeImageSafe(String? s) {
    if (s == null || s.trim().isEmpty) return null;
    final str = s.trim();

    try {
      // 1) data URI with base64 (e.g. data:image/jpeg;base64,...)
      if (str.startsWith('data:') && str.contains('base64,')) {
        final base64part = str.split('base64,').last.replaceAll(RegExp(r'\s+'), '');
        final bytes = _tryDecodeBase64WithPadding(base64part);
        if (bytes != null && _looksLikeImage(bytes)) return bytes;
        logger.w('decodeImageSafe: data: URI decoded but not a recognized image. len=${bytes?.length ?? 0}');
        return null;
      }

      // 2) base64-like (only base64 chars)
      final base64ish = RegExp(r'^[A-Za-z0-9+/=\s]+$');
      final cleaned = str.replaceAll(RegExp(r'\s+'), '');
      if (base64ish.hasMatch(cleaned) && cleaned.length >= 16) {
        final bytes = _tryDecodeBase64WithPadding(cleaned);
        if (bytes != null && _looksLikeImage(bytes)) return bytes;
        // fallthrough to try hex if base64 decode fails
      }

      // 3) hex string (common for your API)
      final hex = str.replaceAll(RegExp(r'[^0-9a-fA-F]'), ''); // remove stray chars
      if (hex.isNotEmpty && RegExp(r'^[0-9a-fA-F]+$').hasMatch(hex)) {
        var h = hex;
        // If odd length, drop last nibble (safer than throwing)
        if (h.length % 2 != 0) {
          logger.w('decodeImageSafe: odd-length hex, dropping last char. original_len=${h.length}');
          h = h.substring(0, h.length - 1);
        }
        final bytes = _hexToBytes(h);
        if (bytes != null && _looksLikeImage(bytes)) return bytes;
        logger.w('decodeImageSafe: hex decoded but not recognized image (len=${bytes?.length ?? 0})');
        return null;
      }
    } catch (e, st) {
      logger.w('decodeImageSafe: exception while decoding image: $e\n$st');
      return null;
    }
    return null;
  }

  Uint8List? _tryDecodeBase64WithPadding(String b64) {
    try {
      if (b64.isEmpty) return null;

      // 1) Remove any characters that are not base64 (keeps = for padding)
      var cleaned = b64.replaceAll(RegExp(r'[^A-Za-z0-9+/=_\-]'), '');

      // 2) Replace URL-safe base64 chars if present
      cleaned = cleaned.replaceAll('-', '+').replaceAll('_', '/');

      // 3) Trim excessive '=' padding to at most 2 (safe)
      cleaned = cleaned.replaceAll(RegExp(r'=+$'), '');
      final padNeeded = (4 - (cleaned.length % 4)) % 4;
      if (padNeeded > 0) cleaned = cleaned + ('=' * padNeeded);

      // Safety: final length must be multiple of 4
      if (cleaned.length % 4 != 0) {
        logger.w('tryDecodeBase64WithPadding: cleaned length not divisible by 4 (${cleaned.length})');
        return null;
      }

      // 4) Try decode
      final bytes = base64Decode(cleaned);

      // quick sanity: must be non-empty
      if (bytes.isEmpty) return null;
      return bytes;
    } on FormatException catch (e) {
      // base64 is still invalid — log and return null
      logger.w('tryDecodeBase64WithPadding failed: $e');
      return null;
    } catch (e) {
      logger.w('tryDecodeBase64WithPadding unexpected error: $e');
      return null;
    }
  }

  Uint8List? _hexToBytes(String hex) {
    try {
      final out = Uint8List(hex.length ~/ 2);
      for (var i = 0; i < hex.length; i += 2) {
        out[i ~/ 2] = int.parse(hex.substring(i, i + 2), radix: 16);
      }
      return out;
    } catch (e) {
      logger.w('hexToBytes failed: $e');
      return null;
    }
  }

  bool _looksLikeImage(Uint8List bytes) {
    if (bytes.length < 4) return false;
    // JPEG starts with 0xFF 0xD8
    if (bytes[0] == 0xFF && bytes[1] == 0xD8) return true;
    // PNG: 89 50 4E 47
    if (bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47) return true;
    // GIF: 'G','I','F'
    if (bytes[0] == 0x47 && bytes[1] == 0x49 && bytes[2] == 0x46) return true;
    return false;
  }

  Widget _petImageWidget(Uint8List? bytes, Color iconColor) {
    if (bytes == null) return Center(child: Icon(Icons.pets, size: 44, color: iconColor));

    try {
      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        // errorBuilder catches async decode failures (prevents framework exception)
        errorBuilder: (BuildContext context, Object error, StackTrace? stackTrace) {
          logger.w('Image.memory errorBuilder: $error');
          return Center(child: Icon(Icons.pets, size: 44, color: iconColor));
        },
      );
    } catch (e) {
      // Synchronous failures (very rare) — fallback to icon
      logger.w('petImageWidget: Image.memory threw synchronously: $e');
      return Center(child: Icon(Icons.pets, size: 44, color: iconColor));
    }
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
        color: barBackground, // white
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
                : null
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
    final panelColor = isDark ? Colors.white.withOpacity(.04) : Colors.white.withOpacity(.22);
    final cardColor = isDark ? Colors.white.withOpacity(.04) : Colors.white.withOpacity(.95);

    // icon color more visible in dark mode
    final iconColor = isDark ? Colors.blue.shade200 : Colors.blueAccent;

    // Input decoration defaults
    final inputFillColor = panelColor;
    final inputHintColor = isDark ? Colors.white70 : Colors.black45;
    final borderColor = isDark ? Colors.white12 : Colors.black12;
    final focusedBorderColor = isDark ? Colors.blue.shade300 : Colors.blue.shade700;

    // if search filter hides selected pet, deselect it
    if (_selectedPet != null) {
      final selId = _getPetField<dynamic>(_selectedPet!, ["PetID", "PetId", "petid", "ID", "id"])?.toString();
      final found = _filteredPets.any((p) =>
      _getPetField<dynamic>(p, ["PetID", "PetId", "petid", "ID", "id"])?.toString() == selId);
      if (!found) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() {
            _selectedPet = null;
            _inlineDescCtrl.clear();
            _selectedDateTime = DateTime.now();
          });
        });
      }
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          "Found a Pet?",
          style: TextStyle(color: primaryText, fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: primaryText),
        centerTitle: true,
      ),
      body: Container(
        decoration: BoxDecoration(gradient: backgroundGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // SEARCH FIELD: using the provided widget
                _buildSearchBar(secondaryText, panelColor, Colors.black.withOpacity(.08)),

                const SizedBox(height: 10),

                // body area
                _isLoading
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
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        "All Missing Pets",
                        style: TextStyle(
                          color: primaryText,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    // row title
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
                        padding: const EdgeInsets.symmetric(horizontal: 20), // ✅ align with search bar
                        itemBuilder: (context, index) {
                          final pet = _filteredPets[index];

                          final photoStr = _getPetField<String>(pet, [
                            'Photo',
                            'PhotoHex',
                            'PhotoBase64',
                            'PetPhoto',
                            'Image',
                            'PhotoPath',
                          ]);

                          final bytes = _decodeImageSafe(photoStr);

                          final petName = _getPetField<String>(pet, [
                            'PetName',
                            'Pet',
                            'Name',
                          ]) ??
                              "Unnamed";

                          final species = _getPetField<String>(pet, [
                            'SpeciesName',
                            'BreedName',
                          ]) ??
                              '';

                          // ✅ INDEX-BASED SELECTION (IMPORTANT)
                          final bool isSelected = _selectedIndex == index;

                          return Padding(
                            padding: const EdgeInsets.only(right: 12), // spacing between cards
                            child: GestureDetector(
                              onTap: () => _selectPetByIndex(index),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 140,
                                decoration: BoxDecoration(
                                  color: cardColor,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: isSelected
                                        ? (isDark
                                        ? Colors.blue.shade300
                                        : Colors.blue.shade700)
                                        : borderColor,
                                    width: isSelected ? 2 : 1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.08),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    ClipRRect(
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(14),
                                      ),
                                      child: Container(
                                        height: 100,
                                        width: double.infinity,
                                        color: Colors.grey.withOpacity(isDark ? 0.08 : 0.08),
                                        child: _petImageWidget(bytes, iconColor),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                      child: Text(
                                        petName,
                                        style: TextStyle(
                                          color: primaryText,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                      child: Text(
                                        species,
                                        style: TextStyle(
                                          color: secondaryText,
                                          fontSize: 12,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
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

                    // // INLINE LOST DETAILS ONLY WHEN SELECTED
                    // if (_selectedPet != null)
                    //   Padding(
                    //     padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12), // <-- added spacing
                    //     child: Container(
                    //       padding: const EdgeInsets.all(19),
                    //       decoration: BoxDecoration(
                    //         color: cardColor,
                    //         borderRadius: BorderRadius.circular(19),
                    //         border: Border.all(
                    //           color: borderColor,
                    //         ),
                    //       ),
                    //       child: Column(
                    //         crossAxisAlignment: CrossAxisAlignment.start,
                    //         children: [
                    //           Text(
                    //             "Missing Pet Details",
                    //             style: TextStyle(
                    //               color: primaryText,
                    //               fontSize: 16,
                    //               fontWeight: FontWeight.w600,
                    //             ),
                    //           ),
                    //           const SizedBox(height: 8),
                    //
                    //           // show pet name + species here
                    //           Builder(
                    //             builder: (_) {
                    //               final petName = _getPetField<String>(_selectedPet!, [
                    //                 'PetName',
                    //                 'Pet',
                    //                 'Name',
                    //               ]) ??
                    //                   "Unnamed";
                    //               final species = _getPetField<String>(_selectedPet!, [
                    //                 'SpeciesName',
                    //                 'BreedName',
                    //               ]) ??
                    //                   "";
                    //               return Column(
                    //                 crossAxisAlignment: CrossAxisAlignment.start,
                    //                 children: [
                    //                   Text(
                    //                     "Pet Name:- $petName",
                    //                     style: TextStyle(
                    //                       color: primaryText,
                    //                       fontSize: 14,
                    //                       fontWeight: FontWeight.w700,
                    //                     ),
                    //                   ),
                    //                   if (species.isNotEmpty)
                    //                     Padding(
                    //                       padding: const EdgeInsets.only(top: 4.0),
                    //                       child: Text(
                    //                         "Species:- $species",
                    //                         style: TextStyle(
                    //                           color: secondaryText,
                    //                           fontSize: 13,
                    //                         ),
                    //                       ),
                    //                     ),
                    //                   const SizedBox(height: 10),
                    //                 ],
                    //               );
                    //             },
                    //           ),
                    //           const SizedBox(height: 10),
                    //
                    //           // Description
                    //           TextFormField(
                    //             controller: _inlineDescCtrl,
                    //             maxLines: 4,
                    //             decoration: InputDecoration(
                    //               hintText:
                    //               "Where/when did you lose your pet? Add landmarks, collars, tags, etc.",
                    //               hintStyle: TextStyle(
                    //                 color: inputHintColor,
                    //                 fontSize: 14,
                    //               ),
                    //               filled: true,
                    //               fillColor: inputFillColor,
                    //               enabledBorder: OutlineInputBorder(
                    //                 borderRadius: BorderRadius.circular(12),
                    //                 borderSide: BorderSide(color: borderColor),
                    //               ),
                    //               focusedBorder: OutlineInputBorder(
                    //                 borderRadius: BorderRadius.circular(12),
                    //                 borderSide: BorderSide(color: focusedBorderColor),
                    //               ),
                    //             ),
                    //             style: TextStyle(color: primaryText),
                    //           ),
                    //
                    //           const SizedBox(height: 12),
                    //
                    //         ],
                    //       ),
                    //     ),
                    //   ),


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