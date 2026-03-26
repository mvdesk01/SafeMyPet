import 'package:flutter/material.dart';

// class NoInternetDialog extends StatelessWidget {///
// final VoidCallback onOkPressed;
//
// const NoInternetDialog({Key? key, required this.onOkPressed})
//     : super(key: key);
//
// @override
// Widget build(BuildContext context) {
// final dark = Theme.of(context).brightness == Brightness.dark;
//
// return WillPopScope(
// onWillPop: () async => false,
// child: Dialog(
// insetPadding: EdgeInsets.symmetric(horizontal: 40, vertical: 200),
// backgroundColor: Colors.transparent,
// child: Container(
// padding: EdgeInsets.all(24),
// decoration: BoxDecoration(
// gradient: LinearGradient(
// colors: dark
// ? [Color(0xFF0F1724), Color(0xFF1E2A38)]
//     : [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
// ),
// borderRadius: BorderRadius.circular(20),
// boxShadow: [
// BoxShadow(
// color: Colors.black26,
// blurRadius: 15,
// offset: Offset(0, 6),
// )
// ],
// ),
// child: Column(
// mainAxisSize: MainAxisSize.min,
// children: [
// Icon(Icons.wifi_off_rounded,
// size: 60, color: dark ? Colors.white : Colors.blueGrey),
//
// SizedBox(height: 12),
//
// Text(
// "No Internet Connection",
// textAlign: TextAlign.center,
// style: TextStyle(
// color: dark ? Colors.white : Colors.blueGrey.shade900,
// fontSize: 20,
// fontWeight: FontWeight.bold,
// ),
// ),
//
// SizedBox(height: 8),
//
// Text(
// "Please reconnect your internet.\nApp will resume automatically.",
// textAlign: TextAlign.center,
// style: TextStyle(
// color: dark ? Colors.white70 : Colors.blueGrey.shade700,
// ),
// ),
//
// SizedBox(height: 24),
//
// ElevatedButton(
// onPressed: onOkPressed,
// style: ElevatedButton.styleFrom(
// backgroundColor: dark ? Colors.white24 : Colors.white,
// ),
// child: Text(
// "OK",
// style: TextStyle(
// color: dark ? Colors.white : Colors.blueGrey.shade900,
// ),
// ),
// )
// ],
// ),
// ),
// ),
// );
// }
// }


class NoInternetDialog extends StatelessWidget {
  final VoidCallback onOkPressed;
  final bool isChecking;

  const NoInternetDialog({
    Key? key,
    required this.onOkPressed,
    required this.isChecking,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return WillPopScope(
      onWillPop: () async => false,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 200),
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: dark
                  ? [const Color(0xFF0F1724), const Color(0xFF1E2A38)]
                  : [const Color(0xFFB4F0E6), const Color(0xFF83CCF1)],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 15,
                offset: const Offset(0, 6),
              )
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.wifi_off_rounded,
                  size: 60, color: dark ? Colors.white : Colors.blueGrey),

              const SizedBox(height: 12),

              Text(
                "No Internet Connection",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: dark ? Colors.white : Colors.blueGrey.shade900,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                "Please reconnect your internet.\nApp will resume automatically.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: dark ? Colors.white70 : Colors.blueGrey.shade700,
                ),
              ),

              const SizedBox(height: 24),

              if (isChecking)
                const CircularProgressIndicator()
              else
                ElevatedButton(
                  onPressed: onOkPressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: dark ? Colors.white24 : Colors.white,
                    minimumSize: const Size(120, 48),
                  ),
                  child: Text(
                    "TRY AGAIN",
                    style: TextStyle(
                      color: dark ? Colors.white : Colors.blueGrey.shade900,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
            ],
          ),
        ),
      ),
    );
  }
}