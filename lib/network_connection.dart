// import 'dart:async';
// import 'package:flutter/material.dart';
// import 'package:pet_alert/service/internet_provider.dart';
// import 'package:pet_alert/service/internet_service.dart';
// import 'package:provider/provider.dart';
// import 'package:internet_connection_checker/internet_connection_checker.dart';
//
// import 'internet_dialogue.dart';
//
// final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();///
//
// class NetworkListener extends StatefulWidget {
//   final Widget child;
//
//   const NetworkListener({Key? key, required this.child}) : super(key: key);
//
//   // 🔥 GLOBAL METHOD (used by SplashScreen also)
//   static void showGlobalDialog() {
//     final context = appNavigatorKey.currentContext;
//     if (context == null) return;
//
//     // Prevent duplicate dialogs
//     if (_NetworkListenerState.isDialogVisible) return;
//
//     _NetworkListenerState.isDialogVisible = true;
//
//     showDialog(
//       context: context,
//       barrierDismissible: false, // 🔒 BLOCK USER COMPLETELY
//       barrierColor: Colors.black54,
//       builder: (_) => Consumer<InternetProvider>(
//         builder: (context, internetProvider, __) {
//           return NoInternetDialog(
//             isChecking: internetProvider.isChecking,
//             onOkPressed: () async {
//               internetProvider.setChecking(true);
//               bool ok = await InternetConnectionChecker().hasConnection;
//               internetProvider.setChecking(false);
//
//               if (ok) {
//                 internetProvider.setInternetStatus(true);
//                 Navigator.of(context, rootNavigator: true).pop();
//               }
//             },
//           );
//         },
//       ),
//     ).then((_) {
//       _NetworkListenerState.isDialogVisible = false;
//     });
//   }
//
//   @override
//   State<NetworkListener> createState() => _NetworkListenerState();
// }
//
// class _NetworkListenerState extends State<NetworkListener> {
//   static bool isDialogVisible = false;
//
//   bool _handlingSlowInternet = false;
//
//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       _setupInternetListeners();
//     });
//   }
//
//   void _setupInternetListeners() {
//     final internetProvider = context.read<InternetProvider>();
//
//     // Start monitoring connectivity
//     InternetService().startMonitoring();
//
//     InternetService().onConnectionChange = (bool isConnected) async {
//       if (!mounted) return;
//
//       internetProvider.setInternetStatus(isConnected);
//
//       if (!isConnected) {
//         NetworkListener.showGlobalDialog();
//       } else {
//         _closeDialogIfOpen();
//       }
//     };
//
//     InternetService().onSlowInternet = () {
//       if (_handlingSlowInternet) return;
//
//       _handlingSlowInternet = true;
//       _showSlowInternetSnackBar();
//
//       Future.delayed(const Duration(seconds: 4), () {
//         _handlingSlowInternet = false;
//       });
//     };
//
//     // Initial internet check (important)
//     InternetConnectionChecker().hasConnection.then((connected) {
//       if (!mounted) return;
//
//       internetProvider.setInternetStatus(connected);
//
//       if (!connected) {
//         NetworkListener.showGlobalDialog();
//       }
//     });
//   }
//
//   void _showSlowInternetSnackBar() {
//     final context = appNavigatorKey.currentContext;
//     if (context == null) return;
//
//     ScaffoldMessenger.of(context).clearSnackBars();
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(
//         duration: Duration(seconds: 3),
//         backgroundColor: Colors.orange,
//         content: Row(
//           children: [
//             Icon(Icons.signal_wifi_statusbar_connected_no_internet_4,
//                 color: Colors.white),
//             SizedBox(width: 10),
//             Text("Slow internet detected"),
//           ],
//         ),
//       ),
//     );
//   }
//
//   void _closeDialogIfOpen() {
//     if (!isDialogVisible) return;
//
//     final context = appNavigatorKey.currentContext;
//     if (context != null) {
//       Navigator.of(context, rootNavigator: true).pop();
//     }
//     isDialogVisible = false;
//   }
//
//   @override
//   void dispose() {
//     // Optional: InternetService().stopMonitoring();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) => widget.child;
// }
//
//
//
// // class NetworkListener extends StatefulWidget {
// //   final Widget child;
// //
// //   const NetworkListener({Key? key, required this.child}) : super(key: key);
// //
// //
// //
// //   @override
// //   State<NetworkListener> createState() => _NetworkListenerState();
// // }
// //
// // class _NetworkListenerState extends State<NetworkListener> {
// //   bool _dialogVisible = false;
// //   bool _handlingSlowInternet = false;
// //
// //   @override
// //   void initState() {
// //     super.initState();
// //     // delay to allow context to be ready
// //     WidgetsBinding.instance.addPostFrameCallback((_) {
// //       _setupInternetListeners();
// //     });
// //   }
// //
// //   void _setupInternetListeners() {
// //     final internetProvider = context.read<InternetProvider>();
// //
// //     // Ensure service is started
// //     InternetService().startMonitoring();
// //
// //     InternetService().onConnectionChange = (isConnected) async {
// //       if (!mounted) return;
// //
// //       internetProvider.setInternetStatus(isConnected);
// //
// //       if (!isConnected) {
// //         _showNoInternetDialog();
// //       } else {
// //         _closeDialogIfOpen();
// //       }
// //     };
// //
// //     InternetService().onSlowInternet = () {
// //       if (!_handlingSlowInternet) {
// //         _handlingSlowInternet = true;
// //         _showSlowInternetSnackbar();
// //         Future.delayed(const Duration(seconds: 4), () {
// //           _handlingSlowInternet = false;
// //         });
// //       }
// //     };
// //
// //     // Initial check: show dialog if not connected
// //     InternetConnectionChecker().hasConnection.then((connected) {
// //       if (!mounted) return;
// //       internetProvider.setInternetStatus(connected);
// //       if (!connected) {
// //         _showNoInternetDialog();
// //       }
// //     });
// //   }
// //
// //   void _showSlowInternetSnackbar() {
// //     final context = appNavigatorKey.currentContext;
// //     if (context == null) return;
// //
// //     ScaffoldMessenger.of(context).clearSnackBars();
// //     ScaffoldMessenger.of(context).showSnackBar(
// //       SnackBar(
// //         duration: const Duration(seconds: 3),
// //         backgroundColor: Colors.orange,
// //         content: Row(
// //           children: [
// //             const Icon(
// //               Icons.signal_wifi_statusbar_connected_no_internet_4,
// //               color: Colors.white,
// //             ),
// //             const SizedBox(width: 10),
// //             const Text("Slow internet detected"),
// //           ],
// //         ),
// //       ),
// //     );
// //   }
// //
// //   void _showNoInternetDialog() {
// //     if (_dialogVisible) return;
// //     _dialogVisible = true;
// //
// //     final context = appNavigatorKey.currentContext;
// //     if (context == null) {
// //       _dialogVisible = false;
// //       return;
// //     }
// //
// //     showDialog(
// //       context: context,
// //       barrierDismissible: false,
// //       barrierColor: Colors.black54,
// //       builder: (_) => Consumer<InternetProvider>(
// //         builder: (context, internetProvider, child) {
// //           return NoInternetDialog(
// //             onOkPressed: () async {
// //               internetProvider.setChecking(true);
// //               bool ok = await InternetConnectionChecker().hasConnection;
// //               internetProvider.setChecking(false);
// //
// //               if (ok) {
// //                 internetProvider.setInternetStatus(true);
// //                 _closeDialogIfOpen();
// //               }
// //             },
// //             isChecking: internetProvider.isChecking,
// //           );
// //         },
// //       ),
// //     ).then((_) {
// //       // dialog closed
// //       _dialogVisible = false;
// //     });
// //   }
// //
// //   void _closeDialogIfOpen() {
// //     if (!_dialogVisible) return;
// //
// //     final context = appNavigatorKey.currentContext;
// //     if (context != null) {
// //       // Use rootNavigator to ensure dialog popped
// //       Navigator.of(context, rootNavigator: true).pop();
// //     }
// //     _dialogVisible = false;
// //   }
// //
// //   @override
// //   void dispose() {
// //     // Stop service if desired
// //     // InternetService().stopMonitoring();
// //     super.dispose();
// //   }
// //
// //   @override
// //   Widget build(BuildContext context) => widget.child;
// // }
//
// /// ******************************************************************
// /// INTERNET SERVICE
// /// ******************************************************************
