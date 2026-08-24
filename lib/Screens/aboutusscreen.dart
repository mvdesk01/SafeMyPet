import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme_notifier.dart';

class AboutUsScreen extends StatefulWidget {
  const AboutUsScreen({Key? key}) : super(key: key);

  @override
  AboutUsScreenState createState() => AboutUsScreenState();
}

class AboutUsScreenState extends State<AboutUsScreen> {
  String appVersion = "";

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    appVersion = info.version;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeNotifier>(context).isDark;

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

    final cardColor =
    isDark ? Colors.white.withOpacity(.06) : Colors.white.withOpacity(.95);

    final primaryText = isDark ? Colors.white : Colors.blue.shade900;
    final secondaryText =
    isDark ? Colors.grey.shade300 : Colors.blueGrey.shade700;

    final accent = isDark ? const Color(0xFF60A5FA) : const Color(0xFF3AA0FF);

    return Scaffold(
      appBar: AppBar(
        title: const Text("About SafeMyPet",style: TextStyle(fontWeight: FontWeight.w700),),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(gradient: backgroundGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [

                /// ================= APP LOGO =================
                CircleAvatar(
                  radius: 52,
                  backgroundColor: cardColor,
                  child: const Icon(
                    Icons.pets,
                    size: 48,
                    color: Colors.blue,
                  ),
                ),

                const SizedBox(height: 18),

                /// ================= APP NAME =================
                Text(
                  "SafeMyPet",
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: primaryText,
                  ),
                ),

                const SizedBox(height: 6),

                /// ================= TAGLINE =================
                Text(
                  "From Microchipping to Medical Care",
                  style: TextStyle(
                    color: secondaryText,
                    fontSize: 14,
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 30),

                /// ================= WHAT WE DO =================
                _infoCard(
                  title: "What SafeMyPet Does",
                  icon: Icons.health_and_safety_outlined,
                  text:
                  "SafeMyPet is a comprehensive digital platform designed to manage your pet’s complete lifecycle records. From storing microchip information to maintaining detailed medical history, everything is securely available in one place.",
                  cardColor: cardColor,
                  primaryText: primaryText,
                  secondaryText: secondaryText,
                  accent: accent,
                ),

                const SizedBox(height: 20),

                /// ================= OUR PURPOSE =================
                _infoCard(
                  title: "Our Purpose",
                  icon: Icons.flag_outlined,
                  text:
                  "Our main purpose is to digitize pet healthcare management and ensure that critical information is never lost. We aim to provide pet owners and veterinarians with instant access to reliable records anytime, anywhere.",
                  cardColor: cardColor,
                  primaryText: primaryText,
                  secondaryText: secondaryText,
                  accent: accent,
                ),

                const SizedBox(height: 20),

                /// ================= KEY FEATURES =================
                _infoCard(
                  title: "Key Features",
                  icon: Icons.star_outline,
                  text:
                  "• Digital medical record storage\n"
                      "• Microchipping details management\n"
                      "• Lost pet reporting system\n"
                      "• Appointment booking with doctors\n"
                      "• Vaccination and treatment tracking\n"
                      "• Secure and centralized pet profile",
                  cardColor: cardColor,
                  primaryText: primaryText,
                  secondaryText: secondaryText,
                  accent: accent,
                ),

                const SizedBox(height: 30),

                /// 🔻 FOOTER
                _socialFooter(isDark),

                const SizedBox(height: 30),

                Text(
                  "App Version $appVersion",
                  style: TextStyle(
                    color: secondaryText,
                    fontSize: 13,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  "© 2026 SafeMyPet. All Rights Reserved.",
                  style: TextStyle(
                    color: secondaryText,
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoCard({
    required String title,
    required IconData icon,
    required String text,
    required Color cardColor,
    required Color primaryText,
    required Color secondaryText,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.08),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accent),
              const SizedBox(width: 10),
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: primaryText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            text,
            style: TextStyle(
              color: secondaryText,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  //----UI ICON FOOTER-----//
  Widget _socialFooter(bool isDark) {
    final iconBg = isDark
        ? Colors.white.withOpacity(0.14)
        : Colors.white.withOpacity(0.25);

    final textColor = isDark ? Colors.white70 : Colors.white;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Follow us on:",
              style: TextStyle(
                color: textColor,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.3,
              ),
            ),

            const SizedBox(height: 12),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _socialIcon(
                  icon: FontAwesomeIcons.xTwitter,
                  bgColor: iconBg,
                  iconColor: isDark ? Colors.white : Colors.black,
                  url: "https://x.com/InnovationMtech",
                ),
                _socialIcon(
                  icon: FontAwesomeIcons.instagram,
                  bgColor: iconBg,
                  iconColor: Colors.pinkAccent,
                  url: "https://www.instagram.com/mtechinnovation?igsh=MTc1b3VtOXJka2txZA==",
                ),
                _socialIcon(
                  icon: FontAwesomeIcons.facebookF,
                  bgColor: iconBg,
                  iconColor: const Color(0xFF1877F2),
                  url: "https://www.facebook.com/MtechInnovationIndia?mibextid=rS40aB7S9Ucbxw6v",
                ),
              ],
            ),

          ],
        ),
      ),
    );
  }

  Widget _socialIcon({
    required IconData icon,
    required Color bgColor,
    required Color iconColor,
    required String url,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: () => _openUrl(url),
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: bgColor,
          ),
          child: Center(
            child: FaIcon(
              icon,
              size: 20,
              color: iconColor,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openUrl(String url) async {
    final Uri uri = Uri.parse(url);

    if (!await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    )) {
      Fluttertoast.showToast(
        msg: "Could not open link",
        backgroundColor: Colors.black87,
        textColor: Colors.white,
      );
    }
  }

}