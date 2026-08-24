import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:pet_alert/service/firebase_messaging_services.dart';
import 'package:pet_alert/service/internet_provider.dart';
import 'package:pet_alert/service/internet_service.dart';
import 'package:pet_alert/session_manager.dart';
import 'package:provider/provider.dart';

import 'Screens/doctor_main_navigator.dart';
import 'Screens/doctorbottomnavigation.dart';
import 'Screens/main_navigator.dart';
import 'appupdate_service.dart';
import 'core/service/notification_service.dart';
import 'firebase_options.dart';
import 'meta_event_service.dart';
import 'network_utils.dart';
import 'theme_notifier.dart';
import 'Screens/Homescreen.dart';
import 'Screens/onboarding_screen.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>(); /////
final FirebaseAnalytics analytics = FirebaseAnalytics.instance;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final themeNotifier = ThemeNotifier();
  await themeNotifier.loadFromPrefs();

  HttpOverrides.global = MyHttpOverrides();

  await NotificationService.instance.initialize();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  await FirebaseMessagingServices.initFCM();
  //_postStartupInit();

  // List a = [1, 2,]
  // await dotenv.load(fileName: ".env");
  // print(dotenv.env['OPENAI_API_KEY']);
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeNotifier),
        ChangeNotifierProvider(create: (_) => InternetProvider()),
      ],
      child: const App(),
    ),
  );
}

// Future<void> _postStartupInit() async {
//   try {
//     await Firebase.initializeApp(
//       options: DefaultFirebaseOptions.currentPlatform,
//     );
//     await FirebaseMessagingServices.initFCM();
//   } catch (e) {
//     debugPrint("Firebase init failed: $e");
//   }
// }


/// Background message handler
 Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
await Firebase.initializeApp();
FirebaseMessagingServices.showLocalNotification(message);
}

class App extends StatefulWidget {
  const App({Key? key}) : super(key: key);

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = appNavigatorKey.currentContext;
      if (context != null) {
        InternetService().startListening(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeNotifier>(
      builder: (context, themeNotifier, child) {
        return MaterialApp(
          navigatorObservers: [
            FirebaseAnalyticsObserver(analytics: analytics),
          ],
          navigatorKey: appNavigatorKey,
          debugShowCheckedModeBanner: false,
          title: 'SafeMyPet',
          theme: ThemeData(brightness: Brightness.light),
          darkTheme: ThemeData(brightness: Brightness.dark),
          themeMode:
          themeNotifier.isDark ? ThemeMode.dark : ThemeMode.light,
          home: SplashScreenFirst(),
        );

      },
    );
  }
}


class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (X509Certificate cert, String host, int port) => true;
  }
}
///already working correct

class SplashScreenFirst extends StatefulWidget {
  @override
  _SplashScreenFirstState createState() => _SplashScreenFirstState();
}
// ku8juj

class _SplashScreenFirstState extends State<SplashScreenFirst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  bool _waitingForInternet = false;
  bool _hasInitialInternet = false;
  VoidCallback? _internetListener;
  Timer? _splashTimer;
  Timer? _initialTimeoutTimer;

  @override
  void initState() {
    super.initState();

    MetaEventService.trackAppOpen();

    MetaEventService.testEvent();

    // FirebaseMessagingServices.initFCM();
    // requestPermissions(context);

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _scale = Tween<double>(begin: 0.7, end: 1.05).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );

    _fade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _controller.forward();

    // Start checking internet after a short delay (allow animation to start)
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) _checkInitialInternet();
    });

    initiallize();
  }

  Future<void> initiallize() async{
    //check and force user to update app on playStore
    //await AppUpdateService.checkAndUpdate(context);
    await AppUpdateService.checkAndUpdate(context);


    // track app open event and sent it to firebase analytics
    FirebaseAnalytics.instance.logEvent(
      name: "app_opened",
      parameters: {
        "platform": Platform.operatingSystem,
      },
    );

    print("Analytics event sent app_opened");
  }

  Future<void> _checkInitialInternet() async {
    final hasConnection = await InternetConnectionChecker.instance.hasConnection;

    if (!mounted) return;

    setState(() {
      _hasInitialInternet = hasConnection;
    });

    final internetProvider = context.read<InternetProvider>();
    internetProvider.setInternetStatus(hasConnection);

    if (hasConnection) {
      _startSplashNavigationTimer();
    } else {
      // 🔥 SHOW GLOBAL DIALOG ON SPLASH
      //NetworkListener.showGlobalDialog();

      // Continue your existing logic (unchanged)
      _waitForInternetOrTimeout();
    }
  }
  ///new change
  // Future<void> _checkInitialInternet() async {
  //   final hasConnection = await NetworkUtils.safeInternetCheck();
  //
  //   if (!mounted) return;
  //
  //   setState(() {
  //     _hasInitialInternet = hasConnection;
  //   });
  //
  //   final internetProvider = context.read<InternetProvider>();
  //   internetProvider.setInternetStatus(hasConnection);
  //
  //   if (hasConnection) {
  //     _startSplashNavigationTimer();
  //   } else {
  //     _waitForInternetOrTimeout();
  //   }
  // }

  void _waitForInternetOrTimeout() {
    final internetProvider = context.read<InternetProvider>();

    if (_internetListener == null) {
      _internetListener = () {
        // This callback runs whenever InternetProvider notifies (internet status changed)
        if (!mounted) return;

        if (internetProvider.hasInternet && _waitingForInternet) {
          // Internet returned while we were waiting — proceed immediately
          _waitingForInternet = false;
          _cancelTimers();
          _proceedAfterSplash();
        }
      };
//colors: [Color(0xFFB4F0E6), Color(0xFF83CCF1)]

      internetProvider.addListener(_internetListener!);
    }

    _waitingForInternet = true;

    // Fallback: after 30s proceed anyway (so splash doesn't hang forever)
    _initialTimeoutTimer = Timer(const Duration(seconds: 30), () {
      if (!mounted) return;
      if (_waitingForInternet) {
        _waitingForInternet = false;
        _cancelTimers();
        // Keep the provider status as it is (likely false). Proceed.
        _proceedAfterSplash();
      }
    });
  }

  void _startSplashNavigationTimer() {
    // This timer gives the splash a chance to finish animations, etc.
    // If a splash timer is already running, don't start another.
    if (_splashTimer != null && _splashTimer!.isActive) return;

    // Wait for the remainder of splash (e.g., 2300ms)
    _splashTimer = Timer(const Duration(milliseconds: 2300), () {
      if (!mounted) return;
      // If we were waiting for internet earlier but internet got restored, proceed.
      _proceedAfterSplash();
    });
  }

  Future<void> _proceedAfterSplash() async {
    final internetProvider = context.read<InternetProvider>();

    // 🔴 BLOCK navigation if NO internet
    if (!internetProvider.hasInternet) {
      // Navigator.of(context).pushReplacement(
      //   MaterialPageRoute(builder: (_) => SplashScreenFirst()),
      // );
      return; // ⛔ DO NOT GO TO HOME
    }

    // existing logic (unchanged)
    if (_internetListener != null) {
      internetProvider.removeListener(_internetListener!);
      _internetListener = null;
    }

    final isRemembered = await SessionManager.isRemembered();
    final role = await SessionManager.getUserRole();
    if (!mounted) return;

    if (isRemembered) {
      // Navigator.of(context).pushReplacement(
      //   MaterialPageRoute(builder: (_) => MainNavigation()),
      // );
      if (role == "D") {
        Navigator.of(context).pushReplacement(
          //MaterialPageRoute(builder: (_) => Doctorhomescreen()),
          MaterialPageRoute(builder: (_) => DoctorBottomNavScreen()),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => MainNavigation()),
        );
      }
    }

    else {


      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => OnboardingScreen()),
      );
    }
  }

  void _cancelTimers() {
    _splashTimer?.cancel();
    _initialTimeoutTimer?.cancel();
    _splashTimer = null;
    _initialTimeoutTimer = null;
  }

  @override
  void dispose() {
    // Remove provider listener if attached
    if (_internetListener != null) {
      final internetProvider = context.read<InternetProvider>();
      try {
        internetProvider.removeListener(_internetListener!);
      } catch (_) {}
      _internetListener = null;
    }

    _cancelTimers();
    _controller.dispose();
    super.dispose();
  }

  Widget _buildLogo()
  {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ScaleTransition(
          scale: _scale,
          child: FadeTransition(
            opacity: _fade,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Colors.white, Colors.white70],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  Icons.pets_rounded,
                  size: 80,
                  color: Colors.teal.shade700,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        FadeTransition(
          opacity: _fade,
          child: RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: const TextStyle(
                fontSize: 20,
                color: Colors.white,
                letterSpacing: 0.2,
                fontWeight: FontWeight.w600,
              ),
              children: [
                //const TextSpan(text: 'Pet'),
                TextSpan(
                    text: 'SafeMyPet',
                    style: const TextStyle(color: Colors.yellow)
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        FadeTransition(
          opacity: _fade,
          child: const Text(
            'From Microchip to Medicalcare',
            style: TextStyle(color: Colors.blue, fontSize: 25),
          ),
        ),

      ],
    );
  }

  Widget _buildFooter() {
    return FadeTransition(
      opacity: _fade,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            // Divider(
            //   color: Colors.white24,
            //   indent: 80,
            //   endIndent: 80,
            //   thickness: 1,
            // ),
            SizedBox(height: 8),
            Text(
              "Developed by M-tech Innovation",
              style: TextStyle(
                  color: Colors.blue,
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.6,
                  fontStyle: FontStyle.italic
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 1),

              // Logo & Title
              _buildLogo(),

              const Spacer(flex: 1),

              // Footer credit
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

    Future<void> requestPermissions(BuildContext context) async {
      if (Platform.isAndroid) {
        while (true) {
          if (!context.mounted) return; // safety check before loop

          PermissionStatus status = await Permission.manageExternalStorage.status;

          if (status.isGranted) {
            print("✅ Storage permission granted.");
            break; // Exit loop when granted
          }

          PermissionStatus newStatus = await Permission.manageExternalStorage.request();

          if (newStatus.isGranted) {
            print("✅ Storage permission granted.");
            break;
          } else if (newStatus.isPermanentlyDenied) {
            print("❌ Permission permanently denied. Opening settings...");
            await showPermissionDialog(
                context,
                "Storage Permission Required",
                "This app needs storage access to work properly. Please enable it in settings."
            );
            await openAppSettings();
          } else {
            await showPermissionDialog(
                context,
                "Storage Permission Required",
                "We need access to your storage to save and read files. Without this, the app cannot function."
            );
          }
        }
      } else {
        print("ℹ️ Storage permission not required on iOS.");
      }
    }

  Future<void> showPermissionDialog(BuildContext context, String title, String message) async {
    return showDialog(
      context: context,
      barrierDismissible: false, // User must tap button
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              child: const Text("OK"),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }

}


