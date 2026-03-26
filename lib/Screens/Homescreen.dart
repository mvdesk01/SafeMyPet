// Screens/Homescreen.dart//aks
import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:pet_alert/Screens/Petregistration_screen.dart';
import 'package:pet_alert/Screens/lostpet_screen.dart';
import 'package:pet_alert/Screens/pet_details.dart';
import 'package:provider/provider.dart';

import '../api/alert_service.dart';
import '../api/owner_details_service.dart';
import '../api/pet_info_service.dart';
import '../service/PetCacheManager.dart';
import '../service/log_file_manager.dart';
import '../session_manager.dart';
import 'OwnerProfileScreen.dart';
import '../theme_notifier.dart';
import 'alert_notifications.dart';
import 'foundpet_screen.dart';
import 'owner_allappointment_screen.dart';
//again
class Homescreen extends StatefulWidget {
  @override
  State<Homescreen> createState() => Homescreenstate();
}
///new
class Homescreenstate extends State<Homescreen>
    with SingleTickerProviderStateMixin

{
  late final AnimationController _pulseController;

  List<Map<String, dynamic>> petsFromAPI = [];
  bool isPetLoading = true;

  final PageController _bannerController = PageController();
  Timer? _bannerTimer;
  //int _currentBannerIndex = 0;
  final ValueNotifier<int> _bannerIndex = ValueNotifier(0);

  String ownerId="0";
  int _alertCount = 0;
  bool _showAlertDot = false;
  bool _shownAlertBanner = false;



  String _ownerName = "";
  bool _isLoadingOwnerName = true;


// Temporary model (replace with API later)
  final List<Map<String, String>> _bannerItems = [
    {
      "title": "Lost Pet Alert",
      "subtitle": "Help reunite pets with their families",
      "image": "assets/img1.png",
    },
    {
      "title": "Pet Safety Tips",
      "subtitle": "Microchip & vaccinate your pet",
      "image": "assets/img1.png",
    },
    {
      "title": "Nearby Doctors",
      "subtitle": "Help Find you doctors for Fur Friends",
      "image": "assets/img1.png",
    },
  ];


  @override
  // void initState() {
  //   super.initState();
  //   _pulseController = AnimationController(
  //     vsync: this,
  //     duration: const Duration(milliseconds: 1400),
  //     lowerBound: 0.0,
  //     upperBound: 0.06,
  //   )..repeat(reverse: true);
  //   intializedata();
  //   _loadOwnerNameSmart();
  // }
  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
      lowerBound: 0.0,
      upperBound: 0.06,
    )..repeat(reverse: true);

    intializedata();
    _loadOwnerNameSmart();

    // 🔥 START AUTO SLIDE AFTER UI IS READY
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startBannerAutoSlide();
      // if (_alertCount > 0 && !_shownAlertBanner) {
      //   _shownAlertBanner = true;
      //   _showAlertBanner(context);
      // }
    });

  }
  void _showAlertBanner(BuildContext context) {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    entry = OverlayEntry(
      builder: (_) => Positioned(
        top: MediaQuery.of(context).padding.top + 12,
        left: 16,
        right: 16,
        child: GestureDetector(
          onTap: () {
            entry.remove();
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => NotificationScreen(ownerID: ownerId),
              ),
            );
          },
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1F2937) // 🌙 Dark solid
                    : const Color(0xFFEFF6FF), // ☀ Light solid
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.notifications_active,
                      color: Colors.blue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "You have $_alertCount new alert${_alertCount > 1 ? "s" : ""}",
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.blue.shade900,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 14,
                    color: isDark ? Colors.white70 : Colors.blueGrey,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);

    // ⏱ Auto dismiss after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      entry.remove();
    });
  }


  List<Map<String, dynamic>> _sortLostPetsLast(List<Map<String, dynamic>> pets) {
    final active = <Map<String, dynamic>>[];
    final lost = <Map<String, dynamic>>[];

    for (final pet in pets) {
      final status = pet["Status"]?.toString().toUpperCase();
      if (status == "L") {
        lost.add(pet);     // 🔴 lost pets
      } else {
        active.add(pet);   // 🟢 active pets
      }
    }

    return [...active, ...lost]; // ✅ lost pets at end
  }


  Future<void> _loadOwnerNameSmart() async {
    try {
      // 1️⃣ Try SharedPreferences first
      final cachedName = await SessionManager.getOwnerName();
      if (cachedName != null && cachedName.trim().isNotEmpty) {
        if (!mounted) return;
        setState(() {
          _ownerName = cachedName;
          _isLoadingOwnerName = false;
        });
        return;
      }

      // 2️⃣ If not in pref, fetch from API
      final email = await SessionManager.getLoggedUser();
      if (email == null) {
        if (!mounted) return;
        setState(() => _isLoadingOwnerName = false);
        return;
      }

      final details = await OwnerDetailsService().getOwnerDetails(email: email);

      final apiName =
          details["fullName"] ??
              details["FullName"] ??
              "";

      // 3️⃣ Save to pref
      if (apiName.trim().isNotEmpty) {
        await SessionManager.saveOwnerName(apiName);
      }

      if (!mounted) return;

      setState(() {
        _ownerName = apiName;
        _isLoadingOwnerName = false;
      });

    } catch (e) {
      debugPrint("Owner name load failed: $e");
      if (mounted) setState(() => _isLoadingOwnerName = false);
    }
  }


  Future<void> intializedata() async {
    await _loadUserName();
    await _loadPetDetails();
    await _loadAlertCount();
    // _startBannerAutoSlide();

  }

  @override
  void dispose() {
    _pulseController.dispose();
    _bannerTimer?.cancel();
    _bannerController.dispose();

    super.dispose();
  }

  Map<String, String> user = {"name": "", "ownerID": ""};

  void _startBannerAutoSlide() {
    _bannerTimer?.cancel();
    _bannerTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (!_bannerController.hasClients) return;

      _bannerIndex.value =
          (_bannerIndex.value + 1) % _bannerItems.length;

      _bannerController.animateToPage(
        _bannerIndex.value,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    });
  }

  Future<void> _loadUserName() async {
    try {
      final email = await SessionManager.getLoggedUser();
      if (email == null) return;

      final details =
      await OwnerDetailsService().getOwnerDetails(email: email);

      // final ownerId = details["OwnerID"]?.toString() ?? "";
       ownerId = details["OwnerID"]?.toString() ?? "";

      // 👇 handle both FullName & fullName safely
      final ownerName =
          details["fullName"] ??
              details["FullName"] ??
              "";

      // 3️⃣ SAVE TO SESSION
      await SessionManager.saveOwnerId(ownerId);
      await SessionManager.saveOwnerName(ownerName);

      if (!mounted) return;
      setState(() {
        user["ownerID"] = ownerId;
        _ownerName = ownerName;
        _isLoadingOwnerName = false;
      });

      debugPrint("🌐 Owner loaded from API");

    } catch (e) {
      debugPrint("❌ Error loading owner: $e");
      if (mounted) setState(() => _isLoadingOwnerName = false);
    }
  }

  Future<void> _loadAlertCount() async {
    try {
      final alerts = await AlertService().getAlerts(ownerID: ownerId);
      final newCount = alerts.length;

      final lastCount = await SessionManager.getLastAlertCount();

      if (!mounted) return;

      setState(() {
        _alertCount = newCount;
        _showAlertDot = newCount > 0;
      });

      // 🔥 ONLY WHEN NEW ALERTS ARRIVE
      if (newCount > lastCount) {
        await SessionManager.setLastAlertCount(newCount);

        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showAlertBanner(context);
        });
      } else {
        // update count silently
        await SessionManager.setLastAlertCount(newCount);
      }
    } catch (_) {}
  }




  void _showToast(String text) {
    Fluttertoast.showToast(
      msg: text,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Colors.black87,
      textColor: Colors.white,
    );
  }

  String _getInitials(String name) {
    if (name.trim().isEmpty) return "?";

    final parts = name.trim().split(" ");

    if (parts.length == 1) {
      return parts[0][0].toUpperCase();
    }

    final first = parts.first[0].toUpperCase();
    final last = parts.last[0].toUpperCase();
    return first + last;
  }

  Widget _buildHeader(
      Color primaryText,
      Color secondaryText,
      Color panelColor,
      Color shadowColor,
      ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final String initials =
    _isLoadingOwnerName ? "?" : _getInitials(_ownerName);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isLoadingOwnerName
                      ? "Hi 👋"
                      : "Hi $_ownerName 👋",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: primaryText,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Keep your fur friends safe",
                  style: TextStyle(
                    color: secondaryText,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              GestureDetector(
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => NotificationScreen(ownerID: ownerId),
                    ),
                  );

                  // ✅ Refresh count instead of clearing it
                  _loadAlertCount();
                },

                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: panelColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: shadowColor,
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.blue,
                    ),
                    child: const Icon(
                      Icons.notifications,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
              ),

              // 🔴 BADGE
              if (_showAlertDot)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      _alertCount > 9 ? "9+" : _alertCount.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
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


  Widget _buildBanner(Color primaryText, Color secondaryText, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Column(
        children: [
          SizedBox(
            height: 150,
            child: PageView.builder(
              controller: _bannerController,
              itemCount: _bannerItems.length,
              onPageChanged: (index) {
                _bannerIndex.value = index;
              },
              itemBuilder: (context, index) {
                final item = _bannerItems[index];

                return Container(
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      colors: isDark
                          ? [Color(0xFF1E293B), Color(0xFF0F172A)]
                          : [Colors.white, Colors.blue.shade50],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(.12),
                        blurRadius: 10,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item["title"]!,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: primaryText,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                item["subtitle"]!,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Image.asset(
                          item["image"]!,
                          width: 90,
                          height: 90,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) =>
                              Icon(Icons.pets, size: 60, color: secondaryText),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 10),

          // Dots indicator
          ValueListenableBuilder<int>(
            valueListenable: _bannerIndex,
            builder: (_, index, __) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _bannerItems.length,
                      (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: index == i ? 16 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: index == i ? Colors.blue : Colors.grey,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              );
            },
          ),

        ],
      ),
    );
  }

  Widget _buildStatsRow(
      Color panelColor,
      Color primaryText,
      Color secondaryText,
      Color accent,
      Color shadowColor,
      int petCount,
      ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isSmallScreen = constraints.maxWidth < 360;

        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isSmallScreen ? 16 : 30,
            vertical: 18,
          ),
          child: Row(
            children: [
              Expanded(
                child: _miniStatCard(
                  Icons.check_circle,
                  "Total Register",
                  petCount.toString(),
                  panelColor,
                  primaryText,
                  secondaryText,
                  accent,
                  shadowColor,
                ),
              ),

              SizedBox(width: isSmallScreen ? 12 : 20),

              Expanded(
                child: _miniStatCard(
                  Icons.map,
                  "Lost Pets",
                  lostPetCount.toString(), // 🔥 dynamic count
                  panelColor,
                  primaryText,
                  secondaryText,
                  accent,
                  shadowColor,
                ),
              ),
            ],
          ),
        );
      },
    );
  }


  Widget _miniStatCard(
      IconData icon,
      String title,
      String value,
      Color panelColor,
      Color primaryText,
      Color secondaryText,
      Color accent,
      Color shadowColor,
      ) {
    return Container(
      height: 110, // slightly larger for safety
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: panelColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),

      // ⬇ FittedBox prevents any overflow by scaling the content
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              decoration: BoxDecoration(
                color: accent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.all(6),
              child: Icon(icon, color: accent, size: 22),
            ),

            const SizedBox(height: 6),

            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: secondaryText,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),

            const SizedBox(height: 4),

            Text(
              value,
              style: TextStyle(
                color: primaryText,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPetsList(
    Color cardColor,
    Color primaryText,
    Color secondaryText,
    Color shadowColor,
  ) {
    if (isPetLoading) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 0, 8),
        child: SizedBox(
          height: 180,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: 3,
            itemBuilder: (_, __) => _shimmerPetCard(cardColor),
          ),
        ),
      );
    }

    if (petsFromAPI.isEmpty) {
      if (petsFromAPI.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                Icons.pets,
                size: 56,
                color: secondaryText.withOpacity(0.6),
              ),
              const SizedBox(height: 12),
              Text(
                "No pets registered yet 🐾",
                style: TextStyle(
                  color: primaryText,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                "Register your beloved pet to keep them safe,\ntrack details, and get alerts.",
                style: TextStyle(
                  color: secondaryText,
                  fontSize: 14,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              // 👇 Visual hint towards Add Pet button
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.arrow_downward, color: secondaryText),
                  const SizedBox(width: 6),
                  Text(
                    "Tap Add Pet to get started",
                    style: TextStyle(
                      color: secondaryText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }
      // return Padding(
      //   padding: const EdgeInsets.all(20),
      //   child: Text(
      //     "No pets registered yet.",
      //     style: TextStyle(color: secondaryText, fontSize: 16),
      //   ),
      // );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 0, 8),
      child: SizedBox(
        height: 180,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: petsFromAPI.length,
          itemBuilder: (context, index) => _buildPetCardFromAPI(
            petsFromAPI[index],
            index,
            cardColor,
            primaryText,
            secondaryText,
            shadowColor,
          ),
        ),
      ),
    );
  }

  Widget _shimmerPetCard(Color cardColor) {
    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 14),
      decoration: BoxDecoration(
        color: cardColor.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Container(
            height: 110,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.3),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(height: 14, width: 80, color: Colors.grey.withOpacity(0.3)),
          const SizedBox(height: 6),
          Container(height: 12, width: 60, color: Colors.grey.withOpacity(0.3)),
        ],
      ),
    );
  }



  Widget _buildPetCardFromAPI(
      Map<String, dynamic> pet,
      int index,
      Color cardColor,
      Color primaryText,
      Color secondaryText,
      Color shadowColor,
      ) {
    print("🐶 BUILDING CIRCULAR IMAGE FOR: ${pet["PetName"]}");
    final bool isLostPet =
        pet["Status"]?.toString().toUpperCase() == "L";
    print(
        "PET CARD -> ID: ${pet["PetID"]}, "
            "NAME: ${pet["PetName"]}, "
            "PHOTO_LEN: ${(pet["Photo"] ?? "").toString().length}"
    );
    final isDark = Theme.of(context).brightness == Brightness.dark; // ✅ FIX
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 400 + index * 80),
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.scale(
          scale: 0.9 + (v * 0.1), // Subtle scale animation
          child: child,
        ),
      ),
      child: GestureDetector(
        onTap: () => _nextscreen(pet),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 🔵 Pet Image with Border
            // Container(
            //   padding: const EdgeInsets.all(3), // border thickness
            //   decoration: BoxDecoration(
            //     shape: BoxShape.circle,
            //     gradient: LinearGradient(
            //       colors: isDark
            //           ? const [Color(0xFF60A5FA), Color(0xFF38BDF8)]
            //           : const [Color(0xFF3AA0FF), Color(0xFF00C6FF)],
            //     ),
            //     boxShadow: [
            //       BoxShadow(
            //         color: isDark
            //             ? Colors.black.withOpacity(0.6)
            //             : Colors.black.withOpacity(0.15),
            //         blurRadius: 10,
            //         offset: const Offset(0, 6),
            //       ),
            //     ],
            //   ),
            //   child: CircleAvatar(
            //     radius: 50,
            //     backgroundColor: isDark ? Colors.grey[800] : Colors.grey[300],
            //     backgroundImage: pet["Photo"] != null && pet["Photo"] != ""
            //         ? MemoryImage(
            //       hexStringToUint8List(pet["Photo"].toString()),
            //     )
            //         : null,
            //     child: pet["Photo"] == null || pet["Photo"] == ""
            //         ? Icon(Icons.pets, size: 48, color: secondaryText)
            //         : null,
            //   ),
            // ),
            Container(
              padding: const EdgeInsets.all(3), // border thickness
              decoration: BoxDecoration(
                shape: BoxShape.circle,

                // 🔥 RING COLOR LOGIC
                gradient: LinearGradient(
                  colors: isLostPet
                      ? const [Color(0xFFFF5A5A), Color(0xFFFF2D2D)] // 🔴 LOST
                      : isDark
                      ? const [Color(0xFF60A5FA), Color(0xFF38BDF8)] // 🔵 NORMAL
                      : const [Color(0xFF3AA0FF), Color(0xFF00C6FF)],
                ),

                boxShadow: [
                  BoxShadow(
                    color: isLostPet
                        ? Colors.red.withOpacity(0.5)
                        : isDark
                        ? Colors.black.withOpacity(0.6)
                        : Colors.black.withOpacity(0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),

              child: CircleAvatar(
                radius: 50,

                // 🔥 AVATAR BG COLOR
                backgroundColor: isLostPet
                    ? Colors.red.shade100
                    : isDark
                    ? Colors.grey[800]
                    : Colors.grey[300],

                backgroundImage: pet["Photo"] != null && pet["Photo"] != ""
                    ? MemoryImage(
                  hexStringToUint8List(pet["Photo"].toString()),
                )
                    : null,

                child: pet["Photo"] == null || pet["Photo"] == ""
                    ? Icon(
                  Icons.pets,
                  size: 48,
                  color: isLostPet ? Colors.red : secondaryText,
                )
                    : null,
              ),
            ),


            const SizedBox(height: 8),

            // 🐾 Pet Name
            SizedBox(
              width: 100, // keeps text aligned under image
              child: Text(
                (pet["PetName"] ?? "Unknown").toString().toUpperCase(),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: secondaryText,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),

        // Container(
        //   margin: const EdgeInsets.only(right: 14),
        //   // child: CircleAvatar(
        //   //   radius: 50,
        //   //   backgroundColor: Theme.of(context).brightness == Brightness.dark
        //   //       ? Colors.grey[800]
        //   //       : Colors.grey[300],
        //   //   backgroundImage: pet["Photo"] != null && pet["Photo"] != ""
        //   //       ? MemoryImage(hexStringToUint8List(pet["Photo"].toString()))
        //   //       : null,
        //   //   child: pet["Photo"] != null && pet["Photo"] != ""
        //   //       ? null
        //   //       : Icon(
        //   //     Icons.pets,
        //   //     size: 48,
        //   //     color: secondaryText,
        //   //   ),
        //   // ),
        //   child: Container(
        //     padding: const EdgeInsets.all(3), // 🔥 border thickness
        //     decoration: BoxDecoration(
        //       shape: BoxShape.circle,
        //       gradient: LinearGradient(
        //         colors: isDark
        //             ? [Color(0xFF60A5FA), Color(0xFF38BDF8)] // cool blue glow
        //             : [Color(0xFF3AA0FF), Color(0xFF00C6FF)],
        //       ),
        //       boxShadow: [
        //         BoxShadow(
        //           color: isDark
        //               ? Colors.black.withOpacity(0.6)
        //               : Colors.black.withOpacity(0.15),
        //           blurRadius: 10,
        //           offset: const Offset(0, 6),
        //         ),
        //       ],
        //     ),
        //     child: CircleAvatar(
        //       radius: 47,
        //       backgroundColor: isDark ? Colors.grey[800] : Colors.grey[300],
        //       backgroundImage: pet["Photo"] != null && pet["Photo"] != ""
        //           ? MemoryImage(hexStringToUint8List(pet["Photo"].toString()))
        //           : null,
        //       child: pet["Photo"] == null || pet["Photo"] == ""
        //           ? Icon(Icons.pets, size: 48, color: secondaryText)
        //           : null,
        //     ),
        //   ),
        //
        // ),
      ),
    );
  }

  Uint8List? hexToBytesSafe(String? hex, {bool trySalvage = true}) {
    if (hex == null || hex.trim().isEmpty) return null;
    var s = hex
        .trim()
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll(RegExp(r'0x', caseSensitive: false), '');
    if (s.isEmpty) return null;
    // if odd length, try prepending a '0'
    if (s.length % 2 != 0) {
      s = '0' + s; // best-effort
    }
    try {
      final bytes = Uint8List(s.length ~/ 2);
      for (int i = 0; i < s.length; i += 2) {
        bytes[i ~/ 2] = int.parse(s.substring(i, i + 2), radix: 16);
      }

      // salvage: if JPEG start but missing EOI, append 0xD9
      if (trySalvage &&
          bytes.length >= 2 &&
          bytes[0] == 0xFF &&
          bytes[1] == 0xD8) {
        final endsWithEoi =
            bytes.length >= 2 &&
            bytes[bytes.length - 2] == 0xFF &&
            bytes[bytes.length - 1] == 0xD9;
        if (!endsWithEoi) {
          final fixed = Uint8List(bytes.length + 2);
          fixed.setRange(0, bytes.length, bytes);
          fixed[fixed.length - 2] = 0xFF;
          fixed[fixed.length - 1] = 0xD9;
          return fixed;
        }
      }

      return bytes;
    } catch (e) {
      debugPrint('hexToBytesSafe parse failed: $e');
      return null;
    }
  }

  // quick header checks
  bool _looksLikeJpeg(Uint8List b) =>
      b.length >= 2 && b[0] == 0xFF && b[1] == 0xD8;

  bool _looksLikePng(Uint8List b) =>
      b.length >= 8 &&
      b[0] == 0x89 &&
      b[1] == 0x50 &&
      b[2] == 0x4E &&
      b[3] == 0x47 &&
      b[4] == 0x0D &&
      b[5] == 0x0A &&
      b[6] == 0x1A &&
      b[7] == 0x0A;

  // extra heuristic to reject tiny/truncated blobs
  bool _seemsValidImageBytes(Uint8List bytes) {
    if (bytes.isEmpty) return false;
    if (_looksLikePng(bytes)) {
      return bytes.length > 200; // require >200 bytes for PNG (tweak as needed)
    }
    if (_looksLikeJpeg(bytes)) {
      return bytes.length >
          512; // require >512 bytes for JPEG thumbnails (tweak)
    }
    return false;
  }

  // placeholder widget used when bytes invalid
  Widget _imagePlaceholder(double? width, double? height, Color? tint) {
    return Container(
      width: width,
      height: height,
      color: tint == null ? Colors.grey.shade300 : tint.withOpacity(.12),
      child: Center(child: Icon(Icons.pets, size: 36, color: Colors.white70)),
    );
  }

  // safe Image widget that first validates bytes
  Widget safeImageFromHex(
    String? hex, {
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
    int? cacheWidth,
    int? cacheHeight,
    Color? placeholderTint,
  }) {
    try {
      final bytes = hexToBytesSafe(hex);
      if (bytes == null || !_seemsValidImageBytes(bytes)) {
        debugPrint(
          'safeImageFromHex: invalid bytes or too small (len=${bytes?.length ?? 0})',
        );
        return _imagePlaceholder(width, height, placeholderTint);
      }

      return Image.memory(
        bytes,
        width: width,
        height: height,
        fit: fit,
        gaplessPlayback: false,
        cacheWidth: cacheWidth,
        cacheHeight: cacheHeight,
        errorBuilder: (ctx, error, stack) {
          debugPrint('Image.memory decode failed: $error');
          return _imagePlaceholder(width, height, placeholderTint);
        },
      );
    } catch (e) {
      debugPrint('safeImageFromHex exception: $e');
      return _imagePlaceholder(width, height, placeholderTint);
    }
  }

  Uint8List hexToBytes(String hex) {
    hex = hex.replaceAll(" ", "");
    return Uint8List.fromList([
      for (int i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16),
    ]);
  }

  Widget _buildLostFoundCards(Color primaryText, Color shadowColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: [
          // 🔴 LOST PET CARD
          Expanded(
            child: GestureDetector(
              onTap: () async {
                final bool? didReport = await _lospetmethod();
                if (didReport == true) {
                  await _loadPetDetails(forceApi: true); // 🔄 refresh counts
                }
              },
              child: Container(
                height: 160,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF7A7A), Color(0xFFFF5060)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red.withOpacity(.18),
                      blurRadius: 14,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 120),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Lost a Pet?",
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              "Create a quick report",
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    SizedBox(
                      width: 72,
                      height: 72,
                      child: Image.asset(
                        "assets/lost_pet.png",
                        fit: BoxFit.contain,
                        errorBuilder: (c, e, s) => const Icon(
                          Icons.pets,
                          size: 48,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(width: 14),

          // 🔵 APPOINTMENT CARD (CENTERED + GRADIENT)
          Expanded(
            child: GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OwnerBookingScreen(),
                  ),
                );
              },
              child: Container(
                height: 160,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF7EC6DD), Color(0xFF67A1C8)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.teal.withOpacity(.25),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Appointments",
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            "View your appointments",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.calendar_month_rounded,
                      size: 52,
                      color: Colors.white70,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }



  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);
    final isDark = themeNotifier.isDark;

    // Derived colors depending on isDark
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

    final cardColor = isDark
        ? const Color(0xFF0F1724).withOpacity(0.6)
        : Colors.white.withOpacity(0.95);
    final panelColor = isDark ? const Color(0xFF111827) : Colors.white;
    final primaryText = isDark ? Colors.white : Colors.blue.shade900;
    final secondaryText = isDark
        ? Colors.grey.shade300
        : Colors.blueGrey.shade700;
    final accent = isDark ? const Color(0xFF60A5FA) : const Color(0xFF3AA0FF);
    final statIconBg = isDark ? const Color(0xFF0B1220) : Colors.blue.shade50;
    final shadowColor = isDark
        ? Colors.black.withOpacity(.6)
        : Colors.black.withOpacity(.06);

    // Background gradient
    return Scaffold(
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.extended(
            backgroundColor: accent,
            onPressed: () async {
              final added = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PetRegistrationPage(),
                ),
              );
              if (added == true) {
                _loadPetDetails(forceApi: true);
              }
            },
            icon: const Icon(Icons.add, size: 22, color: Colors.white),
            label: Text(
              "Add Pet",
              style: GoogleFonts.poppins(color: Colors.white),
            ),
          ),
        ],
      ),
      body: SizedBox.expand(
        child: Container(
          decoration: BoxDecoration(gradient: backgroundGradient),
          child: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 18),
                  _buildHeader(
                    primaryText,
                    secondaryText,
                    panelColor,
                    shadowColor,
                  ),
                  _buildBanner(primaryText, secondaryText, isDark),
                  // Padding(
                  //   padding: const EdgeInsets.symmetric(horizontal: 20),
                  //   child: Text(
                  //     "Total Register",
                  //     style: TextStyle(
                  //       fontSize: 18,
                  //       fontWeight: FontWeight.w700,//
                  //       color: primaryText,
                  //     ),
                  //   ),
                  // ),
                  _buildPetsList(
                    cardColor,
                    primaryText,
                    secondaryText,
                    shadowColor,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      "Overview",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                      ),
                    ),
                  ),
                  _buildStatsRow(
                    panelColor,
                    primaryText,
                    secondaryText,
                    accent,
                    shadowColor,
                    petsFromAPI.length, //
                  ),
                  _buildLostFoundCards(primaryText, shadowColor),
                  const SizedBox(height: 24),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _actionChip(
    IconData icon,
    String text,
    Color panelColor,
    Color accent,
    Color secondaryText,
    Color shadowColor,
  ) {
    return GestureDetector(
      onTap: () => _showToast("$text tapped"),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: panelColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              blurRadius: 8,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: accent),
            const SizedBox(width: 8),
            Text(text, style: TextStyle(color: secondaryText)),
          ],
        ),
      ),
    );
  }

  Future<void> _nextscreen(Map<String, dynamic> pet) async {
    final bool? updated = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PetDetailsPage(pet: pet),
      ),
    );

    if (updated == true) {
      // 🔥 CLEAR UI IMMEDIATELY
      if (mounted) {
        setState(() {
          petsFromAPI = [];
          isPetLoading = true;
        });
      }

      // 🔥 THEN CALL API
      await _loadPetDetails(forceApi: true);
    }
  }


  Future<bool?> _lospetmethod() {
    return Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => LostpetScreen(
          initialPets: petsFromAPI.isNotEmpty ? petsFromAPI : null,
        ),
      ),
    );
  }


  void _foundpetmethod() {
    final ownerIdStr = user?['ownerID']?.toString() ?? '0';
    final ownerId = int.tryParse(ownerIdStr) ?? 0;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => FoundPetScreen(ownerID: ownerId)),
    );
  }

  Future<void> _loadPetDetails({
    bool retry = false,
    bool forceApi = false,
  }) async {
    if (!mounted) return;

    try {
      // 🔥 If forcing API, clear UI instantly
      if (forceApi) {
        setState(() {
          petsFromAPI = [];      // remove old data immediately
          isPetLoading = true;   // show shimmer immediately
        });
      }

      // 🔹 Load cache ONLY if not forcing API
      if (!forceApi) {
        final cachedPets = await PetCacheManager.loadPets();

        if (cachedPets != null && cachedPets.isNotEmpty) {
          if (!mounted) return;

          setState(() {
            petsFromAPI = _sortLostPetsLast(cachedPets);
            isPetLoading = false;
          });

          debugPrint("⚡ Pets loaded from cache");
          return; // stop here
        }
      }

      // 🔹 API CALL
      setState(() => isPetLoading = true);

      final ownerIdStr = user["ownerID"];
      final ownerID = int.tryParse(ownerIdStr ?? "");

      if (ownerID == null || ownerID <= 0) {
        debugPrint("❌ Invalid owner ID");
        return;
      }

      final petList =
      await PetListService().getPetsByOwnerID(ownerID);

      final sortedPets =
      _sortLostPetsLast(List<Map<String, dynamic>>.from(petList));

      await PetCacheManager.savePets(sortedPets);

      if (!mounted) return;

      setState(() {
        petsFromAPI = sortedPets;
      });

      debugPrint("🌐 Pets loaded from API");

    } catch (e) {
      debugPrint("❌ Pet load error: $e");

      if (!retry) {
        await Future.delayed(const Duration(milliseconds: 800));
        return _loadPetDetails(
          retry: true,
          forceApi: forceApi,
        );
      }

      _showToast("Unable to load pets");
    } finally {
      if (mounted) {
        setState(() => isPetLoading = false);
      }
    }
  }



  int get lostPetCount {
    return petsFromAPI.where((pet) {
      final status = pet["Status"]?.toString().toUpperCase();
      return status == "L"; // L = Lost
    }).length;
  }




  Uint8List hexStringToUint8List(String hexString) {
    try {
      // Remove any whitespace and clean the string
      hexString = hexString.trim();

      // Remove any prefix like "0x" or "#"
      if (hexString.startsWith('0x') || hexString.startsWith('0X')) {
        hexString = hexString.substring(2);
      }
      if (hexString.startsWith('#')) {
        hexString = hexString.substring(1);
      }

      // If string is empty or null after cleaning, return empty Uint8List
      if (hexString.isEmpty) {
        return Uint8List(0);
      }

      // Make sure hex string has even length (2 chars per byte)
      if (hexString.length % 2 != 0) {
        hexString = '0' + hexString; // Pad with leading zero
      }

      // Create Uint8List
      final length = hexString.length ~/ 2;
      final bytes = Uint8List(length);

      for (int i = 0; i < length; i++) {
        final start = i * 2;
        final hexByte = hexString.substring(start, start + 2);
        final byte = int.parse(hexByte, radix: 16);

        // Handle invalid hex characters
        if (byte.isNaN) {
          throw FormatException('Invalid hex character in string: $hexByte');
        }

        bytes[i] = byte;
      }

      return bytes;
    } catch (e) {
      print('Error converting hex to Uint8List: $e');
      return Uint8List(0); // Return empty byte array on error
    }
  }

  Future<void> allbookinginfo() async {
    Fluttertoast.showToast(msg: 'underdevelopment');
  }
}
