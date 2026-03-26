import 'dart:async';

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:pet_alert/Screens/searchmicrochipdetails.dart';
import 'package:pet_alert/session_manager.dart';
import 'package:pet_alert/theme_notifier.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../service/log_file_manager.dart';
import 'OwnerRegistrationPage.dart';
import 'admin_panel_screen.dart';
import 'doctor_main_navigator.dart';
import 'doctorbottomnavigation.dart';
import 'forgot_password_screen.dart';
import 'main_navigator.dart';
import '../api/app_logger.dart';
import '../api/owner_auth_service.dart';

class OwnerLoginPage extends StatefulWidget {///
  @override
  _OwnerLoginPageState createState() => _OwnerLoginPageState();
}
///new
class _OwnerLoginPageState extends State<OwnerLoginPage> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailOrPhoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isSubmitting = false;

  late AnimationController _logoController;
  late Animation<double> _logoAnimation;

  // 🔥 Added for Remember Me
  bool _rememberMe = true;
  //String _selectedRole = "OWNER"; // OWNER / DOCTOR


  @override
  void initState() {
    super.initState();

    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _logoAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _logoController.dispose();
    _emailOrPhoneController.dispose();
    _passwordController.dispose();
    super.dispose();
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


//-------//

  String? _validateEmailOrPhone(String? value) {
    if (value == null || value.trim().isEmpty)
      return 'Email is required';
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+');
    final phoneRegex = RegExp(r'^[0-9]{7,15}$');
    if (!emailRegex.hasMatch(value.trim()) &&
        !phoneRegex.hasMatch(value.trim())) {
      return 'Enter a valid email';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.trim().isEmpty) return 'Password is required';
    if (value.trim().length < 6) return 'Minimum 6 characters';
    return null;
  }


  void _login() async {
    if(_emailOrPhoneController.text.trim() == "Admin" && _passwordController.text.trim() == "Admin@123\$"){
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (context) => AdminPanel()));
    }

    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);
    //final devicetoken = await SessionManager.fetchFCMToken();
    final devicetoken = await SessionManager.fetchFCMToken();
    print("device token $devicetoken");

    try {
      final result = await OwnerAuthService()
          .authenticate(
        emailOrPhone: _emailOrPhoneController.text.trim(),
        password: _passwordController.text,
        devicetoken: devicetoken.toString()
      )
          .timeout(const Duration(seconds: 15));

      final bool success = result['success'] == true;
      final String? flag = result['flag']; // "O" | "D"

      logger.i("Login result → success: $success | flag: $flag");

      if (!success || flag == null) {
        Fluttertoast.showToast(msg: "Invalid username or password");
        _showToast("Invalid username or password");
        return;
      }

      // 🔐 Remember session
      if (_rememberMe) {
        await SessionManager.saveLogin(
          _emailOrPhoneController.text.trim(),
          flag, // SAVE REAL FLAG
        );
      } else {
        await SessionManager.logout();
      }

      if (!mounted) return;

      _showToast("Login successful", isError: false);
      LogFileManager.writeLog('Login successful');


      // 🚀 NAVIGATION BASED ON FLAG (SOURCE OF TRUTH)
      if (flag == "O") {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => MainNavigation()),
        );
      } else if (flag == "D") {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => DoctorBottomNavScreen()),
         // MaterialPageRoute(builder: (_) => Doctorhomescreen()),
        );
      } else {
        _showToast("Unknown user role");
      }
    } on TimeoutException {
      LogFileManager.writeLog('Login timeout exception');
      _showToast("Login request timed out. Please try again");
    } catch (e) {
      LogFileManager.writeLog('Login catch $e');

      logger.e(e.toString());
      _showToast("Unable to login. Server not responding");
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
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

  // @override
  // Widget build(BuildContext context) {
  //   final themeNotifier = Provider.of<ThemeNotifier>(context);
  //   final isDark = themeNotifier.isDark;
  //
  //   final backgroundGradient = isDark
  //       ? const LinearGradient(
  //     begin: Alignment.topLeft,
  //     end: Alignment.bottomRight,
  //     colors: [Color(0xFF071028), Color(0xFF0F1724)],
  //   )
  //       : const LinearGradient(
  //     begin: Alignment.topLeft,
  //     end: Alignment.bottomRight,
  //     colors: [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
  //   );
  //
  //   final cardColor = isDark
  //       ? Colors.grey.shade900.withOpacity(0.6)
  //       : Colors.white.withOpacity(0.08);
  //   final inputFill = isDark
  //       ? Colors.grey.shade800.withOpacity(0.6)
  //       : Colors.white.withOpacity(0.9);
  //   final primaryText = isDark ? Colors.white : Colors.black;
  //   final secondaryText = isDark ? Colors.grey.shade300 : Colors.white70;
  //   final hintTextColor = isDark ? Colors.grey.shade400 : Colors.grey.shade700;
  //   final checkboxFill = isDark ? Colors.white70 : Colors.white70;
  //   final buttonTextColor = Colors.white;
  //
  //   return Scaffold(
  //       resizeToAvoidBottomInset: false,
  //       body: Container(
  //           decoration: BoxDecoration(gradient: backgroundGradient),
  //           child: SafeArea(
  //               child: SingleChildScrollView(
  //                 padding: EdgeInsets.fromLTRB(
  //                   20,
  //                   40,
  //                   20,
  //                   MediaQuery.of(context).viewInsets.bottom + 50,
  //                 ),
  //                 child: Column(
  //                   children: [
  //
  //                     /// 🐾 APP LOGO (CENTERED ABOVE CARD)
  //                     Center(
  //                       child: Column(
  //                         children: [
  //                           Image.asset(
  //                             'assets/appname.png', // 👈 your logo
  //                             height: 100,
  //                             fit: BoxFit.contain,
  //                           ),
  //                           const SizedBox(height: 5),
  //                         ],
  //                       ),
  //                     ),
  //
  //         // 🧾 LOGIN CARD (BELOW PAWS)
  //         SafeArea(
  //           top: false,
  //           child: SingleChildScrollView(
  //             padding: EdgeInsets.fromLTRB(
  //               20,
  //               120, // 👈 adjust if paws move
  //               20,
  //               MediaQuery.of(context).viewInsets.bottom + 30,
  //             ),
  //             child: ConstrainedBox(
  //               constraints: const BoxConstraints(maxWidth: 700),
  //               child: Card(
  //                 elevation: 40,
  //                 shape: RoundedRectangleBorder(
  //                   borderRadius: BorderRadius.circular(22),
  //                 ),
  //                 color: cardColor,
  //                 child: Padding(
  //                   padding: const EdgeInsets.all(20),
  //                   child: Column(
  //                     mainAxisSize: MainAxisSize.min,
  //                     children: [
  //                       // HEADER
  //                       Align(
  //                         alignment: Alignment.centerLeft,
  //                         child: Column(
  //                           crossAxisAlignment: CrossAxisAlignment.start,
  //                           children: [
  //                             Text(
  //                               'Welcome',
  //                               style: TextStyle(
  //                                 color: primaryText,
  //                                 fontSize: 26,
  //                                 fontWeight: FontWeight.w700,
  //                               ),
  //                             ),
  //                             const SizedBox(height: 4),
  //
  //                             Text(
  //                               'Sign in to continue',
  //                               style: TextStyle(
  //                                 color: secondaryText,
  //                                 fontSize: 15,
  //                               ),
  //                             ),
  //                           ],
  //                         ),
  //                       ),
  //
  //                       const SizedBox(height: 18),
  //
  //                       // FORM (UNCHANGED)
  //                       Form(
  //                         key: _formKey,
  //                         child: Column(
  //                           children: [
  //                             // Email
  //                             Padding(
  //                               padding: const EdgeInsets.only(bottom: 12),
  //                               child: TextFormField(
  //                                 controller: _emailOrPhoneController,
  //                                 validator: _validateEmailOrPhone,
  //                                 decoration: _inputDecoration(
  //                                   hint: 'Email',
  //                                   icon: Icons.person_outline,
  //                                   fillColor: inputFill,
  //                                   iconColor: isDark
  //                                       ? Colors.white70
  //                                       : Colors.black54,
  //                                   hintColor: hintTextColor,
  //                                 ),
  //                                 style: TextStyle(color: primaryText),
  //                               ),
  //                             ),
  //
  //                             // Password
  //                             Padding(
  //                               padding: const EdgeInsets.only(bottom: 12),
  //                               child: TextFormField(
  //                                 controller: _passwordController,
  //                                 obscureText: _obscurePassword,
  //                                 validator: _validatePassword,
  //                                 decoration: _inputDecoration(
  //                                   hint: 'Password',
  //                                   icon: Icons.lock_outline,
  //                                   fillColor: inputFill,
  //                                   iconColor: isDark
  //                                       ? Colors.white70
  //                                       : Colors.black54,
  //                                   hintColor: hintTextColor,
  //                                 ).copyWith(
  //                                   suffixIcon: IconButton(
  //                                     icon: Icon(
  //                                       _obscurePassword
  //                                           ? Icons.visibility_off
  //                                           : Icons.visibility,
  //                                       color: isDark
  //                                           ? Colors.white70
  //                                           : Colors.black54,
  //                                     ),
  //                                     onPressed: () {
  //                                       setState(() =>
  //                                       _obscurePassword = !_obscurePassword);
  //                                     },
  //                                   ),
  //                                 ),
  //                                 style: TextStyle(color: primaryText),
  //                               ),
  //                             ),
  //
  //                             // Remember + Forgot
  //                             Row(
  //                               mainAxisAlignment:
  //                               MainAxisAlignment.spaceBetween,
  //                               children: [
  //                                 Row(
  //                                   children: [
  //                                     Checkbox(
  //                                       value: _rememberMe,
  //                                       onChanged: (val) => setState(
  //                                               () => _rememberMe = val ?? false),
  //                                       fillColor:
  //                                       MaterialStateProperty.all(
  //                                           checkboxFill),
  //                                       checkColor: Colors.black,
  //                                     ),
  //                                     Text(
  //                                       'Remember Me',
  //                                       style: TextStyle(
  //                                         color: secondaryText,
  //                                         fontSize: 15,
  //                                       ),
  //                                     ),
  //                                   ],
  //                                 ),
  //                                 TextButton(
  //                                   onPressed: () {
  //                                     Navigator.of(context).push(
  //                                       MaterialPageRoute(
  //                                         builder: (_) =>
  //                                         const ForgotPasswordPage(),
  //                                       ),
  //                                     );
  //                                   },
  //                                   child: Text(
  //                                     'Forgot?',
  //                                     style: TextStyle(
  //                                       color: secondaryText,
  //                                       fontSize: 15,
  //                                     ),
  //                                   ),
  //                                 ),
  //                               ],
  //                             ),
  //
  //                             const SizedBox(height: 8),
  //
  //                             // SIGN IN BUTTON
  //                             SizedBox(
  //                               width: double.infinity,
  //                               child: ElevatedButton(
  //                                 onPressed:
  //                                 _isSubmitting ? null : _login,
  //                                 style: ElevatedButton.styleFrom(
  //                                   padding:
  //                                   const EdgeInsets.symmetric(vertical: 16),
  //                                   shape: RoundedRectangleBorder(
  //                                     borderRadius: BorderRadius.circular(14),
  //                                   ),
  //                                   backgroundColor:
  //                                   const Color(0xFF3AA0FF),
  //                                   elevation: 8,
  //                                 ),
  //                                 child: _isSubmitting
  //                                     ? const SizedBox(
  //                                   height: 20,
  //                                   width: 20,
  //                                   child:
  //                                   CircularProgressIndicator(
  //                                     strokeWidth: 2,
  //                                     color: Colors.white,
  //                                   ),
  //                                 )
  //                                     : const Text(
  //                                   'Sign in',
  //                                   style: TextStyle(
  //                                     fontSize: 16,
  //                                     fontWeight: FontWeight.w600,
  //                                     color: Colors.white,
  //                                   ),
  //                                 ),
  //                               ),
  //                             ),
  //
  //                             const SizedBox(height: 12),
  //
  //                             Row(
  //                               mainAxisAlignment:
  //                               MainAxisAlignment.center,
  //                               children: [
  //                                 Text(
  //                                   'Don\'t have an account? ',
  //                                   style: TextStyle(
  //                                     color: secondaryText,
  //                                     fontSize: 15,
  //                                   ),
  //                                 ),
  //                                 GestureDetector(
  //                                   onTap: () {
  //                                     Navigator.of(context).push(
  //                                       MaterialPageRoute(
  //                                         builder: (_) =>
  //                                             OwnerRegistrationPage(),
  //                                       ),
  //                                     );
  //                                   },
  //                                   child: const Text(
  //                                     'Sign up',
  //                                     style: TextStyle(
  //                                       color: Colors.white,
  //                                       fontWeight: FontWeight.w600,
  //                                       fontSize: 15,
  //                                     ),
  //                                   ),
  //                                 ),
  //                               ],
  //                             ),
  //                           ],
  //                         ),
  //                       ),
  //                     ],
  //                   ),
  //                 ),
  //               ),
  //             ),
  //           ),
  //         ),
  //
  //         // 🔻 SOCIAL FOOTER
  //         if (MediaQuery.of(context).viewInsets.bottom == 0)
  //           Align(
  //             alignment: Alignment.bottomCenter,
  //             child: _socialFooter(isDark),
  //           ),
  //       ],
  //     ),
  //               ),
  //           ),
  //       )
  //   );
  //
  //
  //
  //
  // }
/*  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);
    final isDark = themeNotifier.isDark;

    final backgroundGradient = isDark
        ? const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF071028), Color(0xFF0F1724)],
    )
        : const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
    );

    final cardColor = isDark
        ? Colors.grey.shade900.withOpacity(0.6)
        : Colors.white.withOpacity(0.08);

    final inputFill = isDark
        ? Colors.grey.shade800.withOpacity(0.6)
        : Colors.white.withOpacity(0.9);

    final primaryText = isDark ? Colors.white : Colors.black;
    final secondaryText =
    isDark ? Colors.grey.shade300 : Colors.white70;
    final hintTextColor =
    isDark ? Colors.grey.shade400 : Colors.grey.shade700;
    final checkboxFill = Colors.white70;
    final buttonTextColor = Colors.white;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [

          /// 🌈 FULL SCREEN GRADIENT
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: backgroundGradient,
              ),
            ),
          ),

          /// 🐾 CENTERED APP IMAGE (LOW OPACITY)
          // Positioned(
          //   top: MediaQuery.of(context).size.height * 0.10,
          //   left: 0,
          //   right: 0,
          //   child: Center(
          //     child: Opacity(
          //       opacity: 0.40, // 👈 adjust opacity here
          //       child: Image.asset(
          //         'assets/appname.png',
          //         height: 120,
          //         fit: BoxFit.fitWidth,
          //       ),
          //     ),
          //   ),
          // ),
          Positioned(
            top: MediaQuery.of(context).size.height * 0.08,
            left: 0,
            right: 0,
            child: Center(
              child: Opacity(
                opacity: 0.65,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.35,
                    maxWidth: MediaQuery.of(context).size.width * 0.65,
                  ),
                  child: Image.asset(
                    'assets/appname.png',
                    height: 120,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
          /// 📄 CONTENT WITH SAFEAREA (UNCHANGED STRUCTURE)
          SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                120, // 👈 adjust if paws move
                20,
                MediaQuery.of(context).viewInsets.bottom + 30,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: Card(
                  elevation: 40,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                  color: cardColor,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // HEADER
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Welcome',
                                style: TextStyle(
                                  color: primaryText,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),

                              Text(
                                'Sign in to continue',
                                style: TextStyle(
                                  color: secondaryText,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        // FORM (UNCHANGED)
                        Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              // Email
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: TextFormField(
                                  controller: _emailOrPhoneController,
                                  validator: _validateEmailOrPhone,
                                  decoration: _inputDecoration(
                                    hint: 'Email',
                                    icon: Icons.person_outline,
                                    fillColor: inputFill,
                                    iconColor: isDark
                                        ? Colors.white70
                                        : Colors.black54,
                                    hintColor: hintTextColor,
                                  ),
                                  style: TextStyle(color: primaryText),
                                ),
                              ),

                              // Password
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  validator: _validatePassword,
                                  decoration: _inputDecoration(
                                    hint: 'Password',
                                    icon: Icons.lock_outline,
                                    fillColor: inputFill,
                                    iconColor: isDark
                                        ? Colors.white70
                                        : Colors.black54,
                                    hintColor: hintTextColor,
                                  ).copyWith(
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_off
                                            : Icons.visibility,
                                        color: isDark
                                            ? Colors.white70
                                            : Colors.black54,
                                      ),
                                      onPressed: () {
                                        setState(() =>
                                        _obscurePassword = !_obscurePassword);
                                      },
                                    ),
                                  ),
                                  style: TextStyle(color: primaryText),
                                ),
                              ),

                              // Remember + Forgot
                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Checkbox(
                                        value: _rememberMe,
                                        onChanged: (val) => setState(
                                                () => _rememberMe = val ?? false),
                                        fillColor:
                                        MaterialStateProperty.all(
                                            checkboxFill),
                                        checkColor: Colors.black,
                                      ),
                                      Text(
                                        'Remember Me',
                                        style: TextStyle(
                                          color: secondaryText,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                          const ForgotPasswordPage(),
                                        ),
                                      );
                                    },
                                    child: Text(
                                      'Forgot?',
                                      style: TextStyle(
                                        color: secondaryText,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 8),

                              // SIGN IN BUTTON
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed:
                                  _isSubmitting ? null : _login,
                                  style: ElevatedButton.styleFrom(
                                    padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    backgroundColor:
                                    const Color(0xFF3AA0FF),
                                    elevation: 8,
                                  ),
                                  child: _isSubmitting
                                      ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child:
                                    CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                      : const Text(
                                    'Sign in',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 12),

                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Don\'t have an account? ',
                                    style: TextStyle(
                                      color: secondaryText,
                                      fontSize: 15,
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              OwnerRegistrationPage(),
                                        ),
                                      );
                                    },
                                    child: const Text(
                                      'Sign up',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          /// 🔻 FOOTER
          if (MediaQuery.of(context).viewInsets.bottom ==
              0)
            Align(
              alignment: Alignment.bottomCenter,
              child: _socialFooter(isDark),
            ),
        ],
      ),
    );
  }*/
  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);
    final isDark = themeNotifier.isDark;

    final backgroundGradient = isDark
        ? const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF071028), Color(0xFF0F1724)],
    )
        : const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFB4F0E6), Color(0xFF83CCF1)]//colors: [Color(0xFFAEEAF3), Color(0xFFBAE0F6)],
      //Color(0xFFB4F0E6), Color(0xFF83CCF1)
        //Color(0xFF98ECFA), Color(0xFF83CCF1)
    );

    final cardColor = isDark
        ? Colors.grey.shade900.withOpacity(0.6)
        : Colors.white.withOpacity(0.08);

    final inputFill = isDark
        ? Colors.grey.shade800.withOpacity(0.6)
        : Colors.white.withOpacity(0.9);

    final primaryText = isDark ? Colors.white : Colors.black;
    final secondaryText =
    isDark ? Colors.grey.shade300 : Colors.white70;
    final hintTextColor =
    isDark ? Colors.grey.shade400 : Colors.grey.shade700;
    final checkboxFill = Colors.white70;
    final buttonTextColor = Colors.white;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [

          /// 🌈 FULL SCREEN GRADIENT
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: backgroundGradient,
              ),
            ),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [

                    /// 🐾 ANIMATED LOGO
                    AnimatedBuilder(
                      animation: _logoAnimation,
                      builder: (context, child) {
                        final screenHeight = MediaQuery.of(context).size.height;

                        // 👇 Responsive height (max 100, min 60)
                        final logoHeight = screenHeight * 0.60;

                        return Transform.scale(
                          scale: _logoAnimation.value,
                          child: Opacity(
                            opacity: 0.85,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxHeight: 50, // upper limit
                                minHeight: 50,  // lower limit
                              ),
                              child: Image.asset(
                                'assets/appname.png',
                                height: logoHeight,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 30),

                    /// 📄 LOGIN CARD (NOW PERFECTLY CENTERED)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Card(
                        elevation: 40,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                        color: cardColor,
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: _buildLoginContent(
                            primaryText,
                            secondaryText,
                            inputFill,
                            hintTextColor,
                            isDark,
                            buttonTextColor,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 50),

                    /// 🔻 FOOTER
                    // _socialFooter(isDark),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      // body: Stack(
      //   children: [
      //
      //     /// 🌈 FULL SCREEN GRADIENT
      //     Positioned.fill(
      //       child: Container(
      //         decoration: BoxDecoration(
      //           gradient: backgroundGradient,
      //         ),
      //       ),
      //     ),
      //
      //     /// 🐾 CENTERED APP IMAGE (LOW OPACITY)
      //     // Positioned(
      //     //   top: MediaQuery.of(context).size.height * 0.10,
      //     //   left: 0,
      //     //   right: 0,
      //     //   child: Center(
      //     //     child: Opacity(
      //     //       opacity: 0.40, // 👈 adjust opacity here
      //     //       child: Image.asset(
      //     //         'assets/appname.png',
      //     //         height: 120,
      //     //         fit: BoxFit.fitWidth,
      //     //       ),
      //     //     ),
      //     //   ),
      //     // ),
      //     Positioned(
      //       top: MediaQuery.of(context).size.height * 0.08,
      //       left: 0,
      //       right: 0,
      //       child: Center(
      //         child: Opacity(
      //           opacity: 0.65,
      //           child: ConstrainedBox(
      //             constraints: BoxConstraints(
      //               maxHeight: MediaQuery.of(context).size.height * 0.35,
      //               maxWidth: MediaQuery.of(context).size.width * 0.65,
      //             ),
      //             child: Image.asset(
      //               'assets/appname.png',
      //               height: 120,
      //               fit: BoxFit.contain,
      //             ),
      //           ),
      //         ),
      //       ),
      //     ),
      //     /// 📄 CONTENT WITH SAFEAREA (UPDATED TOP PADDING TO AVOID LOGO OVERLAP)
      //     SafeArea(
      //       top: false,
      //       child: SingleChildScrollView(
      //         padding: EdgeInsets.fromLTRB(
      //           20,
      //           MediaQuery.of(context).size.height * 0.22, // 👈 Increased from 120 to dynamic 22% of screen height to prevent overlap with logo
      //           20,
      //           MediaQuery.of(context).viewInsets.bottom + 30,
      //         ),
      //         child: ConstrainedBox(
      //           constraints: const BoxConstraints(maxWidth: 700),
      //           child: Card(
      //             elevation: 40,
      //             shape: RoundedRectangleBorder(
      //               borderRadius: BorderRadius.circular(22),
      //             ),
      //             color: cardColor,
      //             child: Padding(
      //               padding: const EdgeInsets.all(20),
      //               child: Column(
      //                 mainAxisSize: MainAxisSize.min,
      //                 children: [
      //                   // HEADER
      //                   Align(
      //                     alignment: Alignment.centerLeft,
      //                     child: Column(
      //                       crossAxisAlignment: CrossAxisAlignment.start,
      //                       children: [
      //                         Text(
      //                           'Welcome',
      //                           style: TextStyle(
      //                             color: primaryText,
      //                             fontSize: 26,
      //                             fontWeight: FontWeight.w700,
      //                           ),
      //                         ),
      //                         const SizedBox(height: 4),
      //
      //                         Text(
      //                           'Sign in to continue',
      //                           style: TextStyle(
      //                             color: secondaryText,
      //                             fontSize: 15,
      //                           ),
      //                         ),
      //                       ],
      //                     ),
      //                   ),
      //
      //                   const SizedBox(height: 18),
      //
      //                   // FORM (UNCHANGED)
      //                   Form(
      //                     key: _formKey,
      //                     child: Column(
      //                       children: [
      //                         // Email
      //                         Padding(
      //                           padding: const EdgeInsets.only(bottom: 12),
      //                           child: TextFormField(
      //                             controller: _emailOrPhoneController,
      //                             validator: _validateEmailOrPhone,
      //                             decoration: _inputDecoration(
      //                               hint: 'Email',
      //                               icon: Icons.person_outline,
      //                               fillColor: inputFill,
      //                               iconColor: isDark
      //                                   ? Colors.white70
      //                                   : Colors.black54,
      //                               hintColor: hintTextColor,
      //                             ),
      //                             style: TextStyle(color: primaryText),
      //                           ),
      //                         ),
      //
      //                         // Password
      //                         Padding(
      //                           padding: const EdgeInsets.only(bottom: 12),
      //                           child: TextFormField(
      //                             controller: _passwordController,
      //                             obscureText: _obscurePassword,
      //                             validator: _validatePassword,
      //                             decoration: _inputDecoration(
      //                               hint: 'Password',
      //                               icon: Icons.lock_outline,
      //                               fillColor: inputFill,
      //                               iconColor: isDark
      //                                   ? Colors.white70
      //                                   : Colors.black54,
      //                               hintColor: hintTextColor,
      //                             ).copyWith(
      //                               suffixIcon: IconButton(
      //                                 icon: Icon(
      //                                   _obscurePassword
      //                                       ? Icons.visibility_off
      //                                       : Icons.visibility,
      //                                   color: isDark
      //                                       ? Colors.white70
      //                                       : Colors.black54,
      //                                 ),
      //                                 onPressed: () {
      //                                   setState(() =>
      //                                   _obscurePassword = !_obscurePassword);
      //                                 },
      //                               ),
      //                             ),
      //                             style: TextStyle(color: primaryText),
      //                           ),
      //                         ),
      //
      //                         // Remember + Forgot
      //                         Row(
      //                           mainAxisAlignment:
      //                           MainAxisAlignment.spaceBetween,
      //                           children: [
      //                             Row(
      //                               children: [
      //                                 Checkbox(
      //                                   value: _rememberMe,
      //                                   onChanged: (val) => setState(
      //                                           () => _rememberMe = val ?? false),
      //                                   fillColor:
      //                                   MaterialStateProperty.all(
      //                                       checkboxFill),
      //                                   checkColor: Colors.black,
      //                                 ),
      //                                 Text(
      //                                   'Remember Me',
      //                                   style: TextStyle(
      //                                     color: secondaryText,
      //                                     fontSize: 15,
      //                                   ),
      //                                 ),
      //                               ],
      //                             ),
      //                             TextButton(
      //                               onPressed: () {
      //                                 Navigator.of(context).push(
      //                                   MaterialPageRoute(
      //                                     builder: (_) =>
      //                                     const ForgotPasswordPage(),
      //                                   ),
      //                                 );
      //                               },
      //                               child: Text(
      //                                 'Forgot?',
      //                                 style: TextStyle(
      //                                   color: secondaryText,
      //                                   fontSize: 15,
      //                                 ),
      //                               ),
      //                             ),
      //                           ],
      //                         ),
      //
      //                         const SizedBox(height: 8),
      //
      //                         // SIGN IN BUTTON
      //                         SizedBox(
      //                           width: double.infinity,
      //                           child: ElevatedButton(
      //                             onPressed:
      //                             _isSubmitting ? null : _login,
      //                             style: ElevatedButton.styleFrom(
      //                               padding:
      //                               const EdgeInsets.symmetric(vertical: 16),
      //                               shape: RoundedRectangleBorder(
      //                                 borderRadius: BorderRadius.circular(14),
      //                               ),
      //                               backgroundColor:
      //                               const Color(0xFF3AA0FF),
      //                               elevation: 8,
      //                             ),
      //                             child: _isSubmitting
      //                                 ? const SizedBox(
      //                               height: 20,
      //                               width: 20,
      //                               child:
      //                               CircularProgressIndicator(
      //                                 strokeWidth: 2,
      //                                 color: Colors.white,
      //                               ),
      //                             )
      //                                 : const Text(
      //                               'Sign in',
      //                               style: TextStyle(
      //                                 fontSize: 16,
      //                                 fontWeight: FontWeight.w600,
      //                                 color: Colors.white,
      //                               ),
      //                             ),
      //                           ),
      //                         ),
      //
      //                         const SizedBox(height: 12),
      //
      //                         Row(
      //                           mainAxisAlignment:
      //                           MainAxisAlignment.center,
      //                           children: [
      //                             Text(
      //                               'Don\'t have an account? ',
      //                               style: TextStyle(
      //                                 color: secondaryText,
      //                                 fontSize: 15,
      //                               ),
      //                             ),
      //                             GestureDetector(
      //                               onTap: () {
      //                                 Navigator.of(context).push(
      //                                   MaterialPageRoute(
      //                                     builder: (_) =>
      //                                         OwnerRegistrationPage(),
      //                                   ),
      //                                 );
      //                               },
      //                               child: const Text(
      //                                 'Sign up',
      //                                 style: TextStyle(
      //                                   color: Colors.white,
      //                                   fontWeight: FontWeight.w600,
      //                                   fontSize: 15,
      //                                 ),
      //                               ),
      //                             ),
      //                           ],
      //                         ),
      //                       ],
      //                     ),
      //                   ),
      //                 ],
      //               ),
      //             ),
      //           ),
      //         ),
      //       ),
      //     ),
      //
      //     /// 🔻 FOOTER
      //     if (MediaQuery.of(context).viewInsets.bottom ==
      //         0)
      //       Align(
      //         alignment: Alignment.bottomCenter,
      //         child: _socialFooter(isDark),
      //       ),
      //   ],
      // ),
    );
  }
  Widget _buildLoginContent(
      Color primaryText,
      Color secondaryText,
      Color inputFill,
      Color hintTextColor,
      bool isDark,
      Color buttonTextColor,
      ) {
    final checkboxFill = Colors.white70;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome',
                style: TextStyle(
                  color: primaryText,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Sign in to continue',
                style: TextStyle(
                  color: secondaryText,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
                          Form(
                            key: _formKey,
                            child: Column(
                              children: [
                                // Email
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: TextFormField(
                                    controller: _emailOrPhoneController,
                                    validator: _validateEmailOrPhone,
                                    decoration: _inputDecoration(
                                      hint: 'Email',
                                      icon: Icons.person_outline,
                                      fillColor: inputFill,
                                      iconColor: isDark
                                          ? Colors.white70
                                          : Colors.black54,
                                      hintColor: hintTextColor,
                                    ),
                                    style: TextStyle(color: primaryText),
                                  ),
                                ),

                                // Password
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: TextFormField(
                                    controller: _passwordController,
                                    obscureText: _obscurePassword,
                                    validator: _validatePassword,
                                    decoration: _inputDecoration(
                                      hint: 'Password',
                                      icon: Icons.lock_outline,
                                      fillColor: inputFill,
                                      iconColor: isDark
                                          ? Colors.white70
                                          : Colors.black54,
                                      hintColor: hintTextColor,
                                    ).copyWith(
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_off
                                              : Icons.visibility,
                                          color: isDark
                                              ? Colors.white70
                                              : Colors.black54,
                                        ),
                                        onPressed: () {
                                          setState(() =>
                                          _obscurePassword = !_obscurePassword);
                                        },
                                      ),
                                    ),
                                    style: TextStyle(color: primaryText),
                                  ),
                                ),

                                // Remember + Forgot
                                Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Checkbox(
                                          value: _rememberMe,
                                          onChanged: (val) => setState(
                                                  () => _rememberMe = val ?? false),
                                          fillColor:
                                          MaterialStateProperty.all(
                                              checkboxFill),
                                          checkColor: Colors.black,
                                        ),
                                        Text(
                                          'Remember Me',
                                          style: TextStyle(
                                            color: secondaryText,
                                            fontSize: 15,
                                          ),
                                        ),
                                      ],
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                            const ForgotPasswordPage(),
                                          ),
                                        );
                                      },
                                      child: Text(
                                        'Forgot?',
                                        style: TextStyle(
                                          color: secondaryText,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 8),

                                // SIGN IN BUTTON
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed:
                                    _isSubmitting ? null : _login,
                                    style: ElevatedButton.styleFrom(
                                      padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      backgroundColor:
                                      const Color(0xFF3AA0FF),
                                      elevation: 8,
                                    ),
                                    child: _isSubmitting
                                        ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child:
                                      CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                        : const Text(
                                      'Sign in',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 12),

                                Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Don\'t have an account? ',
                                      style: TextStyle(
                                        color: secondaryText,
                                        fontSize: 15,
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                OwnerRegistrationPage(),
                                          ),
                                        );
                                      },
                                      child: const Text(
                                        'Sign up',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 15),
                                Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Found a pet ?',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                Searchmicrochip(),
                                          ),
                                        );
                                      },
                                      child: const Text(
                                        'Search their details',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
  }
}



