// lib/Screens/forgot_password_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';
import '../api/owner_forgot_pass_service.dart';
import '../api/app_logger.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({Key? key}) : super(key: key);

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}
///new
class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;

  final _formKey = GlobalKey<FormState>();

  bool _isLoading = false;
  bool _otpSent = false;

  final OwnerForgotPassService _service = OwnerForgotPassService();

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) return 'Email is required';
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+');
    if (!emailRegex.hasMatch(value.trim())) return 'Enter a valid email';
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.trim().isEmpty) return 'Password is required';
    if (value.trim().length < 6) return 'Minimum 6 characters';
    return null;
  }

  // Future<void> _sendOtp() async {
  //   if (_validateEmail(_emailController.text) != null) {
  //     ScaffoldMessenger.of(context)
  //         .showSnackBar(const SnackBar(content: Text('Enter a valid email')));
  //     return;
  //   }
  //
  //   setState(() => _isLoading = true);
  //
  //   final result = await _service.sendOtp(_emailController.text.trim());
  //
  //   setState(() => _isLoading = false);
  //
  //   if (result['success'] == true) {
  //     setState(() => _otpSent = true);
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(content: Text(result['message'] ?? 'OTP sent')),
  //     );
  //   } else {
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(content: Text(result['message'] ?? 'Failed to send OTP')),
  //     );
  //   }
  // }
  Future<void> _sendOtp() async {
    if (_validateEmail(_emailController.text) != null) {
      _showToast('Please enter a valid registered email');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final result = await _service
          .sendOtp(_emailController.text.trim())
          .timeout(const Duration(seconds: 15));

      setState(() => _isLoading = false);

      if (result['success'] == true) {
        setState(() => _otpSent = true);
        _showToast(
          result['message'] ?? 'OTP sent successfully',
          isError: false,
        );
      } else {
        _showToast(
          result['message'] ?? 'Failed to send OTP. Please try again',
        );
      }
    } on TimeoutException {
      setState(() => _isLoading = false);
      _showToast('Request timed out. Please check your internet connection');
    } catch (e) {
      setState(() => _isLoading = false);
      _showToast('Unable to send OTP. Server not responding');
    }
  }


  void _showToast(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : Colors.green,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }


  Future<void> _changePassword() async {
    if (!_formKey.currentState!.validate()) return;

    final otp = _otpController.text.trim();
    final newPass = _passwordController.text;
    final confirm = _confirmController.text;
    if (otp.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter the OTP')));
      return;
    }
    if (newPass != confirm) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Passwords do not match')));
      return;
    }

    setState(() => _isLoading = true);
    final result = await _service.resetPassword(
      email: _emailController.text.trim(),
      password: newPass,
      otp: otp,
    );
    setState(() => _isLoading = false);

    if (result['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] ?? 'Password changed')),
      );
      Navigator.of(context).pop(); // go back to login screen
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] ?? 'Failed to change')),
      );
    }
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    required Color fillColor,
    required Color iconColor,
    required Color hintColor,
  }) {
    return InputDecoration(
      prefixIcon: Icon(icon, color: iconColor),
      hintText: hint,
      hintStyle: TextStyle(color: hintColor),
      filled: true,
      fillColor: fillColor,
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Top-level colors you can change quickly
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final backgroundGradient = isDark
        ? const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF071028), Color(0xFF0F1724)],
    )
        : const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF2BD4B7), Color(0xFF3AA0FF)],
    );

    final cardColor = isDark
        ? Colors.grey.shade900.withOpacity(0.6)
        : Colors.white.withOpacity(0.08);
    final inputFill = isDark
        ? Colors.grey.shade800.withOpacity(0.6)
        : Colors.white.withOpacity(0.9);
    final primaryText = isDark ? Colors.white : Colors.black;
    final secondaryText = isDark ? Colors.grey.shade300 : Colors.white70;
    final hintTextColor = isDark ? Colors.grey.shade400 : Colors.grey.shade700;
    final buttonBg = const Color(0xFF3AA0FF);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: backgroundGradient),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding:
              const EdgeInsets.symmetric(horizontal: 20.0, vertical: 30.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: Card(
                  elevation: 80,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  color: cardColor,
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Form(
                      key: _formKey,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        // Header
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Forgot password',
                                    style: TextStyle(
                                      color: primaryText,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Enter your registered email to receive an OTP',
                                    style: TextStyle(
                                      color: secondaryText,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 18),

                        // Email
                        TextFormField(
                          controller: _emailController,
                          validator: _validateEmail,
                          decoration: _inputDecoration(
                            hint: 'Email',
                            icon: Icons.email_outlined,
                            fillColor: inputFill,
                            iconColor: isDark ? Colors.white70 : Colors.black54,
                            hintColor: hintTextColor,
                          ),
                          keyboardType: TextInputType.emailAddress,
                          style: TextStyle(color: primaryText),
                        ),

                        const SizedBox(height: 14),

                        // Send OTP button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _sendOtp,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: buttonBg,
                              padding:
                              const EdgeInsets.symmetric(vertical: 14.0),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              elevation: 6,
                            ),
                            child: _isLoading && !_otpSent
                                ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                                : Text(
                              _otpSent ? 'Resend OTP' : 'Send OTP',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        // OTP + new password fields (visible after OTP sent)
                        if (_otpSent) ...[
                          TextFormField(
                            controller: _otpController,
                            decoration: _inputDecoration(
                              hint: 'OTP',
                              icon: Icons.confirmation_number,
                              fillColor: inputFill,
                              iconColor:
                              isDark ? Colors.white70 : Colors.black54,
                              hintColor: hintTextColor,
                            ),
                            keyboardType: TextInputType.number,
                            style: TextStyle(color: primaryText),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _passwordController,
                            decoration: _inputDecoration(
                              hint: 'New Password',
                              icon: Icons.lock_outline,
                              fillColor: inputFill,
                              iconColor: isDark ? Colors.white70 : Colors.black54,
                              hintColor: hintTextColor,
                            ).copyWith(
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _hidePassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _hidePassword = !_hidePassword;
                                  });
                                },
                              ),
                            ),
                            obscureText: _hidePassword,
                            validator: _validatePassword,
                            style: TextStyle(color: primaryText),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _confirmController,
                            decoration: _inputDecoration(
                              hint: 'Confirm Password',
                              icon: Icons.lock,
                              fillColor: inputFill,
                              iconColor: isDark ? Colors.white70 : Colors.black54,
                              hintColor: hintTextColor,
                            ).copyWith(
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _hideConfirmPassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _hideConfirmPassword = !_hideConfirmPassword;
                                  });
                                },
                              ),
                            ),
                            obscureText: _hideConfirmPassword,
                            validator: (val) {
                              if (val == null || val.isEmpty) {
                                return 'Confirm password';
                              }

                              if (val != _passwordController.text) {
                                return 'Passwords do not match';
                              }

                              return null;
                            },
                            style: TextStyle(color: primaryText),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _changePassword,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: buttonBg,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 14.0),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                elevation: 6,
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                                  : const Text(
                                'Change Password',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 12),

                        // Back button
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          child: Text(
                            'Back to login',
                            style: TextStyle(color: secondaryText),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
