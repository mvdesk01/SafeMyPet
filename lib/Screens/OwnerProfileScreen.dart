// lib/screens/user_profile_page.dart (or your original path)
import 'package:cached_network_image/cached_network_image.dart';

import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:image_picker/image_picker.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pet_alert/Screens/pet_reminder_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';

import '../api/api_client.dart';
import '../api/app_logger.dart';
import '../api/city_service.dart';
import '../api/owner_details_service.dart';
import '../api/owner_registration_service.dart';
import '../api/pet_info_service.dart';
import '../api/state_service.dart';
import '../api/userdelete_service.dart';
import 'aboutusscreen.dart';
import 'changepasswordscreen.dart';
import 'deleteaccountpage.dart';
import 'editownerprofilescreen.dart';
import 'onboarding_screen.dart';
import 'owner_login_page.dart';
import '../session_manager.dart';
import '../theme_notifier.dart';

class OwnerProfileScreen extends StatefulWidget {
  final Map<String, String>? user;

  const OwnerProfileScreen({Key? key, this.user}) : super(key: key);

  @override
  State<OwnerProfileScreen> createState() => _OwnerProfileScreenState();
}

class _OwnerProfileScreenState extends State<OwnerProfileScreen> {
  Map<String, String> user = {
    "name": "",
    "email": "",
    "phone": "",
    "location": "",
    "address": "",
    "bio": "",
    "Photo": "",
  };

  // Pets loaded from API (each map corresponds to the API object)
  List<Map<String, dynamic>> petsFromAPI = [];
  bool _isLoading = true;
  bool _isPetsLoading = true;
  String? _ownerEmail;
  bool _settingsExpanded = false;
  bool _profileExpanded = false; // New state for profile expansion

  // edit controllers...
  final TextEditingController _editName = TextEditingController();
  final TextEditingController _editEmail = TextEditingController();
  final TextEditingController _editPassword = TextEditingController();
  final TextEditingController _editLocation = TextEditingController();
  final TextEditingController _editPhone = TextEditingController();

  List<String> _states = [];
  List<String> _cities = [];

  String? _selectedState;
  String? _selectedCity;

  bool _loadingStates = false;
  bool _loadingCities = false;

  final ImagePicker _picker = ImagePicker();

  bool _isUpdatingProfile = false;
  String appVersion = "";

  @override
  void initState() {
    super.initState();
    _loadEmailAndProfile();
    _loadVersion();
  }

  @override
  void dispose() {
    _editName.dispose();
    _editEmail.dispose();
    _editPassword.dispose();
    _editLocation.dispose();
    _editPhone.dispose();
    super.dispose();
  }

  bool _isFirstLoad = true;

  Future<void> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    appVersion = info.version;
  }

  Future<void> _loadEmailAndProfile() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      _ownerEmail = prefs.getString('ownerEmail');

      logger.i("Loaded email from shared pref: $_ownerEmail");

      if (_ownerEmail == null || _ownerEmail!.isEmpty) {
        _showToast("No email found. Please login again.");
        user = {
          "name": "",
          "email": "",
          "phone": "",
          "location": "",
          "bio": "",
        };
        // still set pets empty and return
        petsFromAPI = [];
        return;
      }

      final details = await OwnerDetailsService().getOwnerDetails(
        email: _ownerEmail!,
      );

      // build user map defensively
      setState(() {
        user = {
          "name": details["fullName"] ?? "",
          "email": details["email"] ?? _ownerEmail!,
          "phone": details["mobileNo"] ?? "",
          "location": [
            if ((details['city'] ?? '').toString().isNotEmpty) details['city'],
            if ((details['state'] ?? '').toString().isNotEmpty)
              details['state'],
          ].join(', '),
          // ⭐ STORE ADDRESS SEPARATELY
          "address": details["address"] ?? details["Address"] ?? "",
          "bio": details["bio"] ?? "",
          "Photo": details["Photo"] ?? "",
          "OwnerID": details["OwnerID"] ?? "",
        };
      });

      // Try to extract OwnerID (int) from details (multiple possible keys)
      int? ownerID;
      final rawOwnerID =
          details['OwnerID'] ??
          details['ownerID'] ??
          details['OwnerId'] ??
          details['id'] ??
          details['ownerId'];
      if (rawOwnerID != null) {
        try {
          ownerID = int.parse(rawOwnerID.toString());
        } catch (_) {
          // if it's not parseable, leave ownerID null
        }
      }

      // If we couldn't find OwnerID from details, try to parse from stored user map
      if (ownerID == null) {
        final ownerIDStr = user['OwnerID'] ?? "";
        if (ownerIDStr.isNotEmpty) {
          try {
            ownerID = int.parse(ownerIDStr);
          } catch (_) {}
        }
      }

      // If still null, we try to call a fallback (if your OwnerDetailsService returns owner id nested)
      if (ownerID != null) {
        setState(() {
          _isPetsLoading = true;
        });
      } else {
        logger.w("OwnerProfile: OwnerID not found - skipping pet load.");
        petsFromAPI = [];
      }
    } catch (e) {
      logger.e("Profile load error: $e");
      _showToast("Failed to load profile");
      user = {"name": "", "email": "", "phone": "", "location": "", "bio": ""};
      petsFromAPI = [];
    } finally {
      if (!mounted) return;
      setState(() {
        _isLoading = false; // owner loaded
        _isFirstLoad = false;
      });
    }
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

  void _confirmLogout(bool isDark, Color primaryText, Color secondaryText) {
    final accent = isDark ? const Color(0xFF60A5FA) : const Color(0xFF3AA0FF);
    final panelColor = isDark ? const Color(0xFF111827) : Colors.white;
    final shadowColor = isDark
        ? Colors.black.withOpacity(.6)
        : Colors.black.withOpacity(.08);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: panelColor,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: shadowColor,
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: accent.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.logout, color: accent, size: 36),
                ),

                const SizedBox(height: 16),

                // Title
                Text(
                  "Logout",
                  style: TextStyle(
                    color: primaryText,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                // Subtitle
                Text(
                  "Are you sure you want to logout?",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: secondaryText, fontSize: 15),
                ),

                const SizedBox(height: 26),

                Row(
                  children: [
                    // Cancel
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          side: BorderSide(
                            color: secondaryText.withOpacity(.4),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: Text(
                          "Cancel",
                          style: TextStyle(fontSize: 16, color: secondaryText),
                        ),
                      ),
                    ),

                    const SizedBox(width: 12),

                    // Logout
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accent,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 2,
                        ),
                        onPressed: () async {
                          Navigator.of(ctx).pop();

                          try {
                            // 🔥 CLEAR ALL CACHE + SESSION HERE
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.clear();

                          //  await SessionManager.logout();

                            _showToast("Logged out");
                          } catch (e) {
                            _showToast("Logout failed");
                          }

                          // 🔄 NAVIGATE TO LOGIN
                          if (!mounted) return;
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(builder: (_) => OwnerLoginPage()),
                            (route) => false,
                          );
                        },
                        child: const Text(
                          "Logout",
                          style: TextStyle(fontSize: 16, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _shimmerBox({
    required double height,
    required double width,
    BorderRadius? radius,
    required bool isDark,
  }) {
    return Shimmer.fromColors(
      baseColor: isDark ? const Color(0xFF122231) : const Color(0xFFB4F0E6),
      highlightColor: isDark
          ? const Color(0xFF1E293B)
          : const Color(0xFF83CCF1),
      child: Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: radius ?? BorderRadius.circular(12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);
    final isDark = themeNotifier.isDark;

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
        : Colors.blueGrey.shade600;
    final accent = isDark ? const Color(0xFF60A5FA) : const Color(0xFF3AA0FF);
    final statIconBg = isDark ? const Color(0xFF0B1220) : Colors.blue.shade50;
    final shadowColor = isDark
        ? Colors.black.withOpacity(.6)
        : Colors.black.withOpacity(.04);

    final registeredText = _isPetsLoading
        ? "Loading..."
        : "${petsFromAPI.length} pet${petsFromAPI.length == 1 ? '' : 's'}";

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,

      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: true,
        iconTheme: IconThemeData(color: primaryText),
        title: Text(
          "My Profile",
          style: TextStyle(color: primaryText, fontWeight: FontWeight.w700),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(gradient: backgroundGradient),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(top: 20, bottom: 10),
                  child: Column(
                    children: [
                      // User Brief Header Animation
                      _buildUserBrief(primaryText, secondaryText, isDark),

                      const SizedBox(height: 24),

                      _buildProfileCard(
                        cardColor,
                        shadowColor,
                        primaryText,
                        secondaryText,
                        accent,
                      ),

                      const SizedBox(height: 18),

                      // ℹ️ ABOUT US CARD
                      _buildAboutCard(
                        cardColor,
                        shadowColor,
                        primaryText,
                        secondaryText,
                        accent,
                      ),

                      const SizedBox(height: 18),

                      // ⚙️ SETTINGS EXPANDABLE CARD
                      _buildSettingsCard(
                        cardColor,
                        shadowColor,
                        primaryText,
                        secondaryText,
                        accent,
                        isDark,
                      ),

                      const SizedBox(height: 30),

                    ],
                  ),
                ),
              ),

              // FOOTER VERSION
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  "App Version $appVersion",
                  style: TextStyle(color: secondaryText, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserBrief(Color primaryText, Color secondaryText, bool isDark) {
    final photoUrl = user["Photo"] ?? "";

    return TweenAnimationBuilder(
      duration: const Duration(milliseconds: 800),
      tween: Tween<double>(begin: 0, end: 1),

      builder: (context, double value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: child,
          ),
        );
      },

      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(4),

            decoration: BoxDecoration(
              shape: BoxShape.circle,

              border: Border.all(
                color: Colors.white.withOpacity(0.5),
                width: 2,
              ),
            ),

            child: CircleAvatar(
              radius: 50,
              backgroundColor:
              isDark ? Colors.white10 : Colors.white24,

              child: ClipOval(
                child: photoUrl.trim().isNotEmpty
                    ? CachedNetworkImage(
                  imageUrl: photoUrl,
                  width: 100,
                  height: 100,
                  fit: BoxFit.cover,

                  placeholder: (_, __) => const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  ),

                  errorWidget: (_, __, ___) {
                    return Image.asset(
                      "assets/img.png",
                      fit: BoxFit.cover,
                    );
                  },
                )
                    : Image.asset(
                  "assets/img.png",
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          Text(
            user["name"] ?? "User",

            style: TextStyle(
              color: primaryText,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAboutCard(
    Color cardColor,
    Color shadowColor,
    Color primaryText,
    Color secondaryText,
    Color accent,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: 15,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Icon(Icons.info_outline, color: accent),
        title: Text(
          "About Us",
          style: TextStyle(color: primaryText, fontWeight: FontWeight.w600),
        ),
        trailing: Icon(Icons.arrow_forward_ios, size: 14, color: secondaryText),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AboutUsScreen()),
          );
        },
      ),
    );
  }

  Widget _buildSettingsCard(
    Color cardColor,
    Color shadowColor,
    Color primaryText,
    Color secondaryText,
    Color accent,
    bool isDark,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: 15,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          // HEADER
          ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 8,
            ),
            leading: Icon(Icons.settings, color: accent),
            title: Text(
              "Settings",
              style: TextStyle(color: primaryText, fontWeight: FontWeight.w600),
            ),
            trailing: AnimatedRotation(
              duration: const Duration(milliseconds: 300),
              turns: _settingsExpanded ? 0.5 : 0,
              child: Icon(Icons.expand_more, color: secondaryText),
            ),
            onTap: () {
              setState(() {
                _settingsExpanded = !_settingsExpanded;
              });
            },
          ),

          // EXPANDABLE CONTENT
          AnimatedCrossFade(
            firstChild: const SizedBox(),
            secondChild: Column(
              children: [
                Divider(color: secondaryText.withOpacity(.2)),

                SwitchListTile(
                  value: isDark,
                  activeColor: accent,
                  title: Text(
                    "Dark Mode",
                    style: TextStyle(color: primaryText),
                  ),
                  onChanged: (value) {
                    Provider.of<ThemeNotifier>(
                      context,
                      listen: false,
                    ).toggleTheme();
                  },
                ),

                ListTile(
                  leading: Icon(Icons.notifications_active, color: accent),
                  title: Text(
                    "Pet Care Reminders",
                    style: TextStyle(color: primaryText),
                  ),
                  trailing: Icon(Icons.chevron_right, color: secondaryText),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>  PetReminderScreen(),
                      ),
                    );
                  },
                ),


                ListTile(
                  leading: Icon(Icons.logout, color: accent),
                  title: Text("Logout", style: TextStyle(color: primaryText)),
                  onTap: () =>
                      _confirmLogout(isDark, primaryText, secondaryText),
                ),

                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: const Text(
                    "Delete Account",
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => DeleteAccountPage()),
                    );
                  },
                ),
                const SizedBox(height: 10),
              ],
            ),
            crossFadeState: _settingsExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 300),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCard(
    Color cardColor,
    Color shadowColor,
    Color primaryText,
    Color secondaryText,
    Color accent,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: 15,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          // HEADER - Now acts as the trigger for expansion
          ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 10,
            ),
            leading: Icon(Icons.person_outline, color: accent),
            title: Text(
              "Profile",
              style: TextStyle(color: primaryText, fontWeight: FontWeight.w600),
            ),
            trailing: AnimatedRotation(
              duration: const Duration(milliseconds: 300),
              turns: _profileExpanded ? 0.5 : 0,
              child: Icon(Icons.expand_more, color: secondaryText),
            ),
            onTap: () {
              setState(() {
                _profileExpanded = !_profileExpanded;
              });
            },
          ),

          // EXPANDABLE PROFILE CONTENT
          AnimatedCrossFade(
            firstChild: const SizedBox(),
            secondChild: Column(
              children: [
                Divider(
                  color: secondaryText.withOpacity(.2),
                  indent: 20,
                  endIndent: 20,
                ),

                // // Quick Info Display
                // _buildExpandableInfoItem(Icons.phone_android, "Phone", user["phone"] ?? "N/A", secondaryText, primaryText),
                // _buildExpandableInfoItem(Icons.location_on_outlined, "Location", user["location"] ?? "N/A", secondaryText, primaryText),
                const SizedBox(height: 8),

                // UPDATE PROFILE Action
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 32),
                  leading: Icon(Icons.edit_outlined, color: accent, size: 20),
                  title: Text(
                    "Update Profile",
                    style: TextStyle(color: primaryText, fontSize: 14),
                  ),
                  trailing: Icon(
                    Icons.arrow_forward_ios,
                    size: 12,
                    color: secondaryText,
                  ),
                  onTap: () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => OwnerUpdateProfileScreen(
                          email: user["email"] ?? "",
                        ),
                      ),
                    );

                    /// 🔥 ONLY RELOAD AFTER SUCCESS
                    if (result != null && result["updated"] == true) {
                      await _loadEmailAndProfile();
                    }
                  },
                ),

                // CHANGE PASSWORD Action
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 32),
                  leading: Icon(Icons.lock_outline, color: accent, size: 20),
                  title: Text(
                    "Change Password",
                    style: TextStyle(color: primaryText, fontSize: 14),
                  ),
                  trailing: Icon(
                    Icons.arrow_forward_ios,
                    size: 12,
                    color: secondaryText,
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => ChangePasswordScreen()),
                    );
                  },
                ),
              ],
            ),
            crossFadeState: _profileExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 300),
          ),
          const SizedBox(height: 5),
        ],
      ),
    );
  }

  Widget _buildExpandableInfoItem(
    IconData icon,
    String label,
    String value,
    Color labelColor,
    Color valueColor,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: labelColor.withOpacity(0.7)),
          const SizedBox(width: 12),
          Text("$label: ", style: TextStyle(color: labelColor, fontSize: 13)),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: valueColor,
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
