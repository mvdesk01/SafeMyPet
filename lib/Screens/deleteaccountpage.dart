import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/userdelete_service.dart';
import '../session_manager.dart';
import '../theme_notifier.dart';
import 'onboarding_screen.dart';

class DeleteAccountPage extends StatefulWidget {
  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {

  final TextEditingController _captchaController = TextEditingController();
  final String _captchaText = "DELETE";

  bool _agreed = false;
  bool _isDeleting = false;

  Future<void> _deleteAccount() async {

    if (!_agreed) {
      Fluttertoast.showToast(msg: "Please agree to continue");
      return;
    }

    if (_captchaController.text.trim() != _captchaText) {
      Fluttertoast.showToast(msg: "Captcha does not match");
      return;
    }

    setState(() => _isDeleting = true);

    try {
      final email = await SessionManager.getLoggedUser();
      final role = await SessionManager.getUserRole();

      if (email == null || role == null) {
        Fluttertoast.showToast(msg: "User session not found");
        return;
      }

      final result = await DeactivateUserService().deactivateUser(
        type: role,
        emailId: email,
      );

      if (result.toLowerCase().contains("success")) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();
        await SessionManager.clearAll();

        if (!mounted) return;

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => OnboardingScreen()),
              (_) => false,
        );
      } else {
        Fluttertoast.showToast(msg: result);
      }

    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to delete account");
    } finally {
      if (mounted) {
        setState(() => _isDeleting = false);
      }
    }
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

    final primaryText = isDark ? Colors.white : Colors.blue.shade900;
    final secondaryText =
    isDark ? Colors.grey.shade300 : Colors.blueGrey.shade600;

    final accent = isDark ? const Color(0xFF60A5FA) : const Color(0xFF3AA0FF);
    final shadowColor =
    isDark ? Colors.black.withOpacity(.6) : Colors.black.withOpacity(.08);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: primaryText),
        centerTitle: true,
        title: Text(
          "Delete Account",
          style: TextStyle(
            color: primaryText,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(gradient: backgroundGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: shadowColor,
                        blurRadius: 12,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "This action is permanent.",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.red.shade400,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        "All your data, appointments and records will be permanently deleted.",
                        style: TextStyle(color: secondaryText),
                      ),
                      const SizedBox(height: 24),

                      Row(
                        children: [
                          Checkbox(
                            value: _agreed,
                            activeColor: accent,
                            onChanged: (v) =>
                                setState(() => _agreed = v ?? false),
                          ),
                          Expanded(
                            child: Text(
                              "I understand this action cannot be undone",
                              style: TextStyle(color: primaryText),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      Text(
                        "type DELETE to confirm:",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: primaryText,
                        ),
                      ),

                      const SizedBox(height: 8),

                      TextField(
                        controller: _captchaController,
                        style: TextStyle(color: primaryText),
                        decoration: InputDecoration(
                          hintText: "DELETE",
                          hintStyle: TextStyle(color: secondaryText),
                          filled: true,
                          fillColor:
                          isDark ? Colors.grey.shade900 : Colors.grey[100],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _isDeleting ? null : _deleteAccount,
                    child: _isDeleting
                        ? const CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    )
                        : const Text(
                      "Delete My Account",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
