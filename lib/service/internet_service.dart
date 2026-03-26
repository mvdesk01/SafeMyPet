import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:http/http.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../internet_dialogue.dart';
import '../main.dart';
import '../network_utils.dart';
import 'internet_provider.dart';
//again

/*
class InternetService {
  static final InternetService _instance = InternetService._internal();
  factory InternetService() => _instance;
  InternetService._internal();

  final Connectivity _connectivity = Connectivity();
  StreamSubscription? _subscription;

  bool _dialogShown = false;

  // void startListening(BuildContext context) {
  //   _subscription ??=
  //       _connectivity.onConnectivityChanged.listen((_) async {
  //         bool hasInternet = await InternetConnectionChecker().hasConnection;
  //
  //         if (!hasInternet) {
  //           _showDialog(context);
  //         } else {
  //           _dismissDialog(context);
  //         }
  //       });
  // }
  void startListening(BuildContext context) {
    _subscription ??=
        _connectivity.onConnectivityChanged.listen((_) async {
          bool hasInternet = await InternetConnectionChecker().hasConnection;

          if (hasInternet) {
            // 🔥 IMPORTANT: notify splash
            context.read<InternetProvider>().setInternetStatus(true);

            _dismissDialog(context);
          } else {
            // context.read<InternetProvider>().setInternetStatus(false);
            _showDialog(context);
          }
        });
  }


  void _showDialog(BuildContext context) {
    if (_dialogShown) return;
    _dialogShown = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => NoInternetDialog(
          onOkPressed: () {},
          isChecking: false,
        ),
      ).then((_) => _dialogShown = false);
    });
  }

  void _dismissDialog(BuildContext context) {
    if (!_dialogShown) return;
    if (Navigator.of(context, rootNavigator: true).canPop()) {
      Navigator.of(context, rootNavigator: true).pop();
    }
    _dialogShown = false;
  }

  void stopListening() {
    _subscription?.cancel();
    _subscription = null;
  }
}
*/

class InternetService {
  static final InternetService _instance = InternetService._internal();

  factory InternetService() => _instance;

  InternetService._internal();

  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _dialogShown = false;
  bool _isSyncing = false; // ✅ Prevent duplicate syncs

  // void startListening(BuildContext context) {
  //   _subscription = _connectivity.onConnectivityChanged.listen((result) async {
  //     if (result != ConnectivityResult.none) {
  //       // Small delay to stabilize connection
  //       await Future.delayed(const Duration(seconds: 2));
  //       bool hasInternet = await hasInternetAccess();
  //       if (hasInternet) {
  //         _dismissDialog(context);
  //         // await _syncDataOnce(); // ✅ Controlled sync execution
  //       } else {
  //         showNoInternetDialog(context);
  //       }
  //     } else {
  //       showNoInternetDialog(context);
  //     }
  //   });
  // }
  void startListening(BuildContext context) {
    if (_subscription != null) return; // prevent duplicates

    _subscription = _connectivity.onConnectivityChanged.listen((_) async {
      final hasInternet = await hasInternetAccess();

      context.read<InternetProvider>().setInternetStatus(hasInternet);

      if (hasInternet) {
        _dismissDialog(context);
      } else {
        showNoInternetDialog(context);
      }
    });
  }
  ///new change if required
  // void startListening(BuildContext context) {
  //   if (_subscription != null) return;
  //
  //   _subscription = _connectivity.onConnectivityChanged.listen((_) async {
  //     final hasInternet = await NetworkUtils.safeInternetCheck();
  //
  //     context.read<InternetProvider>().setInternetStatus(hasInternet);
  //
  //     if (hasInternet) {
  //       _dismissDialog(context);
  //     } else {
  //       showNoInternetDialog(context);
  //     }
  //   });
  // }


  Future<void> checkInternetAndProceed(BuildContext context) async {
    try {
      bool hasInternet = await hasInternetAccess();
      if (!hasInternet) {
        print("else: no internet");
        showNoInternetDialog(context);
      } else {
        return;
      }
    } catch (e) {
      debugPrint("Error checking internet: $e");
      startListening(context); // Restart listener if an error occurs
    }
  }

  Future<bool> hasInternetAccess() async {
    try {
      // return await InternetConnectionChecker().hasConnection;
      //return await InternetConnectionChecker().instance.hasConnection;
      return await InternetConnectionChecker.instance.hasConnection;
      //return await NetworkUtils.safeInternetCheck();
    } catch (e) {
      debugPrint("Internet check error: $e");
      return false;
    }
  }

  void showNoInternetDialog(BuildContext context) {
    if (_dialogShown) return;
    _dialogShown = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      showDialog(
        barrierDismissible: false,
        context: context,
        builder: (dialogContext) =>
            Dialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.blue.withOpacity(0.1),
                      Colors.blue.withOpacity(0.4)
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off, size: 60,
                        color: Colors.lightBlueAccent),
                    const SizedBox(height: 20),
                    const Text(
                      "No Internet Connection",
                      style: TextStyle(fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.lightBlueAccent),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      "Please check your connection and try again.",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: Colors.black87),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.lightBlueAccent,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 30, vertical: 10),
                      ),
                      onPressed: () async {
                        bool hasInternet = await hasInternetAccess();
                        if (hasInternet) {
                          if (Navigator.of(context).canPop()) {
                            Navigator.pop(context);
                          }
                          await Future.delayed(const Duration(
                              milliseconds: 500));
                          // await _syncDataOnce();
                          //startListening(context);
                        } else {
                          showNoInternetDialog(context);
                        }
                      },
                      child: const Text("Retry",
                          style: TextStyle(color: Colors.white, fontSize: 16)),
                    ),
                  ],
                ),
              ),
            ),
      ).then((_) => _dialogShown = false);
    });
  }

  void _dismissDialog(BuildContext context) {
    if (!_dialogShown) return;
    _dialogShown = false;
    if (Navigator.of(context, rootNavigator: true).canPop()) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  void stopListening() {
    _subscription?.cancel();
  }
}