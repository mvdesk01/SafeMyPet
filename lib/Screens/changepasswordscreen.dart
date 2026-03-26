import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../api/changepassword_service.dart';
import '../session_manager.dart';
import '../theme_notifier.dart'; // adjust path

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({Key? key}) : super(key: key);

  @override
  State<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState
    extends State<ChangePasswordScreen> {

  final _formKey = GlobalKey<FormState>();

  final oldCtrl = TextEditingController();
  final newCtrl = TextEditingController();
  final confirmCtrl = TextEditingController();

  bool _loading = false;

  bool _hideOld = true;
  bool _hideNew = true;
  bool _hideConfirm = true;

  String? _appId;
  String _type = "O"; // default owner

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  // ---------------- LOAD USER TYPE + ID ----------------
  Future<void> _loadUser() async {

    final role = await SessionManager.getUserRole();
    print("role $role".toString());
    print("session ${SessionManager.getUserRole().toString()}");


    if (role == "D") {
      _type = "D";
      _appId = await SessionManager.getDoctorId();
    }
    else if(role == "O"){
      _type = "O";
      _appId = await SessionManager.getOwnerId();
  } else{
      Fluttertoast.showToast(msg: "User Not found");
    }
  }

  // ---------------- VALIDATION ----------------
  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return "Password is required";
    }
    if (value.length < 6) {
      return "Minimum 6 characters required";
    }
    return null;
  }

  // ---------------- SUBMIT ----------------
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_appId == null) {
      Fluttertoast.showToast(msg: "User not found");
      return;
    }

    setState(() => _loading = true);

    try {
      final result =
      await ChangePasswordService().changePassword(
        appId: _appId!,
        type: _type,
        oldPassword: oldCtrl.text.trim(),
        newPassword: newCtrl.text.trim(),
      );

      if (result.toLowerCase().contains("success")) {
        Fluttertoast.showToast(msg: result);

        if (!mounted) return;
        Navigator.pop(context, true); // 🔥 go back
      } else {
        Fluttertoast.showToast(msg: result);
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to change password");
    } finally {
      setState(() => _loading = false);
    }
  }

  // ---------------- UI ----------------
  @override
  Widget build(BuildContext context) {
    final isDark =
        Provider.of<ThemeNotifier>(context).isDark;

    final gradient = isDark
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

    final primaryText =
    isDark ? Colors.white : Colors.blue.shade900;

    final accent =
    isDark ? const Color(0xFF60A5FA) : const Color(0xFF3AA0FF);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: gradient),
        child: SafeArea(
          child: Column(
            children: [

              // -------- APPBAR ----------
              Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back,
                        color: primaryText),
                    onPressed: () =>
                        Navigator.pop(context),
                  ),
                  Expanded(
                    child: Text(
                      "Change Password",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: primaryText,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),

              const SizedBox(height: 40),

              // -------- CENTER CARD ----------
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24),
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white
                            .withOpacity(isDark ? .05 : .9),
                        borderRadius:
                        BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withOpacity(.15),
                            blurRadius: 15,
                            offset:
                            const Offset(0, 8),
                          )
                        ],
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [

                            _passwordField(
                              controller: oldCtrl,
                              label: "Old Password",
                              obscure: _hideOld,
                              toggle: () =>
                                  setState(() =>
                                  _hideOld =
                                  !_hideOld),
                              validator: (v) =>
                              v == null ||
                                  v.isEmpty
                                  ? "Enter old password"
                                  : null,
                            ),

                            const SizedBox(height: 20),

                            _passwordField(
                              controller: newCtrl,
                              label: "New Password",
                              obscure: _hideNew,
                              toggle: () =>
                                  setState(() =>
                                  _hideNew =
                                  !_hideNew),
                              validator:
                              _validatePassword,
                            ),

                            const SizedBox(height: 20),

                            _passwordField(
                              controller:
                              confirmCtrl,
                              label:
                              "Confirm Password",
                              obscure: _hideConfirm,
                              toggle: () =>
                                  setState(() =>
                                  _hideConfirm =
                                  !_hideConfirm),
                              validator: (v) {
                                if (v == null ||
                                    v.isEmpty) {
                                  return "Confirm your password";
                                }
                                if (v !=
                                    newCtrl.text) {
                                  return "Passwords do not match";
                                }
                                return null;
                              },
                            ),

                            const SizedBox(height: 30),

                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                onPressed:
                                _loading
                                    ? null
                                    : _submit,
                                style: ElevatedButton
                                    .styleFrom(
                                  backgroundColor:
                                  accent,
                                  shape:
                                  RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius
                                        .circular(
                                        14),
                                  ),
                                ),
                                child: _loading
                                    ? const CircularProgressIndicator(
                                    color: Colors
                                        .white)
                                    : const Text(
                                  "UPDATE PASSWORD",
                                  style: TextStyle(
                                      color: Colors
                                          .white),
                                ),
                              ),
                            )
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  // -------- PASSWORD FIELD WIDGET ----------
  Widget _passwordField({
    required TextEditingController controller,
    required String label,
    required bool obscure,
    required VoidCallback toggle,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: IconButton(
          icon: Icon(
            obscure
                ? Icons.visibility_off
                : Icons.visibility,
          ),
          onPressed: toggle,
        ),
        border: OutlineInputBorder(
          borderRadius:
          BorderRadius.circular(14),
        ),
      ),
    );
  }
}