import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/doctor_profile_service.dart';
import '../session_manager.dart';
import '../theme_notifier.dart';
import 'aboutusscreen.dart';
import 'changepasswordscreen.dart';
import 'deleteaccountpage.dart';
import 'doctor_update_screen.dart';
import 'owner_login_page.dart';

class DoctorProfileScreen extends StatefulWidget {
  const DoctorProfileScreen({super.key});

  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
  String? _doctorName;
  String? _doctorEmail;
  bool _loading = true;

  String? _photoUrl;

  String? _licenceUrl;

  @override
  void initState() {
    super.initState();
    _loadDoctorInfo();
  }

  Future<void> _loadDoctorInfo() async {
    try {
      final email = await SessionManager.getLoggedUser();
      if (email == null) return;

      final doctor = await DoctorProfileService().getDoctorByEmail(
        email: email,
      );

      if (doctor == null) return;
      if (!mounted) return;

      setState(() {
        _doctorName = doctor["DoctorName"]?.toString();
        _doctorEmail = doctor["EmailID"]?.toString();

        final photo = doctor["Photo"]?.toString().trim() ?? "";

        final licence = doctor["Licence"]?.toString().trim() ?? "";

        final timestamp = DateTime.now().millisecondsSinceEpoch;

        _photoUrl = photo.isNotEmpty &&
            photo.toLowerCase() != "null"
            ? "$photo?t=$timestamp"
            : null;

        _licenceUrl = licence.isNotEmpty &&
            licence.toLowerCase() != "null"
            ? "$licence?t=$timestamp"
            : null;

        _loading = false;
      });

      await SessionManager.saveDoctorName(_doctorName ?? "");
    } catch (e) {
      setState(() => _loading = false);//
    }
  }
  Future<void> _openEditProfile() async {
    if (_doctorEmail == null || _doctorEmail!.isEmpty) {
      return;
    }

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DoctorProfileUpdatePage(
          email: _doctorEmail!,
        ),
      ),
    );

    if (!mounted) return;

    if (result is Map && result["updated"] == true) {
      await _loadDoctorInfo();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeNotifier>().isDark;
    final primaryColor = Colors.blue.shade400;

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

    final initials = (_doctorName ?? "D")
        .split(" ")
        .where((e) => e.isNotEmpty)
        .map((e) => e[0])
        .take(2)
        .join()
        .toUpperCase();

    return Container(
      decoration: BoxDecoration(gradient: gradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            "Profile Settings",
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          centerTitle: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
        body: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  child: Column(
                    children: [
                      /// 👤 PROFILE CARD WITH SCALE ANIMATION
                      TweenAnimationBuilder(
                        duration: const Duration(milliseconds: 600),
                        tween: Tween<double>(begin: 0.8, end: 1.0),
                        builder: (context, double scale, child) {
                          return Transform.scale(scale: scale, child: child);
                        },
                        child: _buildPremiumProfileCard(isDark, initials),
                      ),

                      const SizedBox(height: 30),

                      /// ⚙ SETTINGS SECTION
                      _buildAnimatedSectionTitle(
                        isDark,
                        "Security & Preferences",
                      ),
                      const SizedBox(height: 12),
                      _buildSettingsCard(isDark),

                      const SizedBox(height: 25),

                      /// ℹ EXPANDABLE INFO SECTION
                      _buildAnimatedSectionTitle(isDark, "Support"),
                      const SizedBox(height: 12),
                      _buildExpandableSupportCard(isDark),

                      const SizedBox(height: 40),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildAnimatedSectionTitle(bool isDark, String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          color: isDark ? Colors.white54 : Colors.black54,
        ),
      ),
    );
  }

  Widget _buildPremiumProfileCard(bool isDark, String initials) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.08)
            : Colors.white.withOpacity(0.4),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              CircleAvatar(
                radius: 60,
                backgroundColor: Colors.blue.withOpacity(0.2),
                backgroundImage: (_photoUrl != null && _photoUrl!.isNotEmpty)
                    ? NetworkImage(_photoUrl!)
                    : null,
                child: _photoUrl == null || _photoUrl!.isEmpty
                    ? Text(
                        initials,
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      )
                    : null,
              ),
              // CircleAvatar(
              //   radius: 18,
              //   backgroundColor: Colors.blue,
              //   child: IconButton(
              //     icon: const Icon(
              //       Icons.camera_alt,
              //       size: 16,
              //       color: Colors.white,
              //     ),
              //     onPressed: () {
              //       /* Logic for changing photo */
              //     },
              //   ),
              // ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            "Dr. ${_doctorName ?? ""}",
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          Text(
            _doctorEmail ?? "",
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.white60 : Colors.black54,
            ),
          ), //

          const SizedBox(height: 12),

          if (_licenceUrl != null && _licenceUrl!.isNotEmpty)
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                showDialog(
                  context: context,
                  builder: (_) => Dialog(
                    backgroundColor: Colors.transparent,
                    insetPadding: const EdgeInsets.all(8),
                    child: Stack(
                      children: [
                        /// BIG LICENCE IMAGE
                        SizedBox(
                          width: double.infinity,
                          height: MediaQuery.of(context).size.height * 0.85,

                          child: InteractiveViewer(
                            minScale: 1,
                            maxScale: 5,

                            child: Center(
                              child: Image.network(
                                _licenceUrl!,
                                fit: BoxFit.contain,

                                loadingBuilder: (context, child, progress) {
                                  if (progress == null) return child;

                                  return const Center(
                                    child: CircularProgressIndicator(),
                                  );
                                },

                                errorBuilder: (_, __, ___) {
                                  return const Center(
                                    child: Text(
                                      "Unable to load licence",
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),

                        /// SMALL CLOSE BUTTON
                        Positioned(
                          top: 12,
                          right: 12,
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              icon: const Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 16,
                              ),
                              onPressed: () {
                                Navigator.pop(context);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },

              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.withOpacity(0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.verified_outlined, color: Colors.blue, size: 18),

                    SizedBox(width: 8),

                    Text(
                      "View Licence",
                      style: TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Column(
              children: [
                Text(
                  "No Licence",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? Colors.white70
                        : Colors.black54,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  "(Edit Profile to attach licence)",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? Colors.white54
                        : Colors.black54,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),

          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _openEditProfile,
            // onPressed: () async {
            //   if (_doctorEmail == null) return;
            //   final result = await Navigator.push(
            //     context,
            //     MaterialPageRoute(
            //       builder: (_) => DoctorProfileUpdatePage(email: _doctorEmail!),
            //     ),
            //   );
            //
            //   /// 🔥 ONLY RELOAD IF UPDATE SUCCESS
            //   if (result != null && result["updated"] == true) {
            //     await _loadDoctorInfo();
            //   }
            // },
            icon: const Icon(Icons.edit_note),
            label: const Text("Edit Profile Information"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              elevation: 0,
              minimumSize: const Size(double.infinity, 45),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsCard(bool isDark) {
    return _glassContainer(
      isDark,
      child: Column(
        children: [
          /// Dark Mode Switch
          Consumer<ThemeNotifier>(
            builder: (_, theme, __) {
              return SwitchListTile(
                secondary: const Icon(
                  Icons.dark_mode_outlined,
                  color: Colors.orangeAccent,
                ),
                title: const Text(
                  "Dark Theme",
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                value: theme.isDark,
                activeColor: Colors.blue,
                onChanged: (_) => theme.toggleTheme(),
              );
            },
          ),
          const Divider(height: 1, indent: 60),

          /// CHANGE PASSWORD BUTTON
          _profileTile(
            icon: Icons.lock_outline_rounded,
            title: "Change Password",
            iconBgColor: Colors.purple.withOpacity(0.15),
            iconColor: Colors.purple,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
              );
            },
          ),
          const Divider(height: 1, indent: 60),

          /// Logout
          _profileTile(
            icon: Icons.logout_rounded,
            title: "Logout",
            iconBgColor: Colors.red.withOpacity(0.15),
            iconColor: Colors.red,
            onTap: _showLogoutDialog,
          ),
          const Divider(height: 1, indent: 60),

          /// Delete Account
          _profileTile(
            icon: Icons.delete_forever_outlined,
            title: "Delete Account",
            iconColor: Colors.redAccent,
            iconBgColor: Colors.red.withOpacity(0.05),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DeleteAccountPage()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpandableSupportCard(bool isDark) {
    return _glassContainer(
      isDark,
      child: ExpansionTile(
        leading: const Icon(Icons.help_outline, color: Colors.blue),
        title: const Text(
          "About & Support",
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        shape: const Border(), // Removes default border
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(60, 0, 20, 15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _profileTile(
                  icon: Icons.info,
                  title: "About Us",
                  iconBgColor: Colors.purple.withOpacity(0.15),
                  iconColor: Colors.purple,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AboutUsScreen()),
                    );
                  },
                ),
                Text(
                  "App Version: 1.0.2",
                  style: TextStyle(
                    color: isDark ? Colors.white60 : Colors.black54,
                  ),
                ),
                const SizedBox(height: 8),
                //const Text("Need help? Contact us at support@clinic.com", style: TextStyle(color: Colors.blue, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _glassContainer(bool isDark, {required Widget child}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.05)
            : Colors.white.withOpacity(0.3),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: child,
    );
  }

  Widget _profileTile({
    required IconData icon,
    required String title,
    required Color iconColor,
    required Color iconBgColor,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconBgColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
      trailing: const Icon(Icons.chevron_right, size: 20),
      onTap: onTap,
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Logout"),
        content: const Text("Do you want to logout?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("CANCEL"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(context);

              await SessionManager.setLastAlertCount(0);

              await SessionManager.logout();

              if (!mounted) return;

              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => OwnerLoginPage()),
                (_) => false,
              );
            },
            child: const Text("YES"),
          ),
        ],
      ),
    );
  }

  // ... (Keep your _showLogoutDialog and _showDeleteDialog methods the same as your original code)
}
