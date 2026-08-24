import 'dart:io';

import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

// class AppUpdateService {
//
//   // change this when releasing new app
//   static const String iosLatestVersion = "1.0.9";
//
//   static Future<void> checkAndUpdate(BuildContext context) async {
//     try {
//
//       /// ANDROID
//       if (Platform.isAndroid) {
//
//         final AppUpdateInfo info =
//         await InAppUpdate.checkForUpdate();
//
//         debugPrint(
//           "Update Availability: ${info.updateAvailability}",
//         );
//
//         if (info.updateAvailability ==
//             UpdateAvailability.updateAvailable) {
//
//           // FORCE UPDATE
//           if (info.immediateUpdateAllowed) {
//             await InAppUpdate.performImmediateUpdate();
//             return;
//           }
//
//           // fallback
//           _showForceUpdateDialog(context);
//         }
//       }
//
//       /// IOS
//       if (Platform.isIOS) {
//
//         final packageInfo =
//         await PackageInfo.fromPlatform();
//
//         final currentVersion =
//             packageInfo.version;
//
//         debugPrint(
//           "Current Version: $currentVersion",
//         );
//
//         // compare versions
//         if (_isUpdateRequired(
//           currentVersion,
//           iosLatestVersion,
//         )) {
//           _showForceUpdateDialog(context);
//         }
//       }
//
//     } catch (e) {
//       debugPrint("Update check failed: $e");
//     }
//   }
//
//   static bool _isUpdateRequired(
//       String currentVersion,
//       String latestVersion,
//       ) {
//
//     List<int> current =
//     currentVersion.split('.').map(int.parse).toList();
//
//     List<int> latest =
//     latestVersion.split('.').map(int.parse).toList();
//
//     for (int i = 0; i < latest.length; i++) {
//
//       if (current[i] < latest[i]) {
//         return true;
//       }
//
//       if (current[i] > latest[i]) {
//         return false;
//       }
//     }
//
//     return false;
//   }
//
//   static void _showForceUpdateDialog(
//       BuildContext context,
//       ) {
//
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (_) => WillPopScope(
//         onWillPop: () async => false,
//         child: AlertDialog(
//           title: const Text("Update Required"),
//           content: const Text(
//             "Please update the app to continue using it.",
//           ),
//           actions: [
//             TextButton(
//               onPressed: () async {
//                 await _openStore();
//               },
//               child: const Text("Update"),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   static Future<void> _openStore() async {
//
//     final Uri url = Platform.isAndroid
//         ? Uri.parse(
//       "https://play.google.com/store/apps/details?id=com.mtech.attendance",
//     )
//         : Uri.parse(
//       "https://apps.apple.com/app/id6757391560",
//     );
//
//     if (await canLaunchUrl(url)) {
//
//       await launchUrl(
//         url,
//         mode: LaunchMode.externalApplication,
//       );
//     }
//   }
// }
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class AppUpdateService {
  // ---------------------------------------------------------------------------
  // IOS
  // ---------------------------------------------------------------------------

  static const String iosLatestVersion = "1.0.9";

  // ---------------------------------------------------------------------------
  // ANDROID PLAY STORE
  // ---------------------------------------------------------------------------

  static const String androidPackageName =
      "com.mtech.attendance";

  static Future<bool> checkAndUpdate(
      BuildContext context,
      ) async {
    try {
      // =======================================================================
      // ANDROID
      // =======================================================================

      if (Platform.isAndroid) {
        return await _checkAndroidUpdate(context);
      }

      // =======================================================================
      // IOS
      // =======================================================================

      if (Platform.isIOS) {
        return await _checkIOSUpdate(context);
      }

      return true;
    } catch (e, stackTrace) {
      debugPrint(
        "APP UPDATE ERROR: $e",
      );

      debugPrint(
        "APP UPDATE STACKTRACE:\n$stackTrace",
      );

      // Decide whether your app should continue when update
      // checking itself fails.
      //
      // Usually it is better to allow the app to continue if
      // the update service/network is unavailable.
      return true;
    }
  }

  // ===========================================================================
  // ANDROID
  // ===========================================================================
  static Future<bool> _checkAndroidUpdate(
      BuildContext context,
      ) async {
    try {
      debugPrint("APP UPDATE: Checking Android update...");

      final AppUpdateInfo info =
      await InAppUpdate.checkForUpdate();

      debugPrint(
        "APP UPDATE: availability = ${info.updateAvailability}",
      );

      debugPrint(
        "APP UPDATE: immediateAllowed = "
            "${info.immediateUpdateAllowed}",
      );

      debugPrint(
        "APP UPDATE: flexibleAllowed = "
            "${info.flexibleUpdateAllowed}",
      );

      // No update
      if (info.updateAvailability !=
          UpdateAvailability.updateAvailable) {
        debugPrint("APP UPDATE: No update available");
        return true;
      }

      // Update available
      debugPrint("APP UPDATE: UPDATE AVAILABLE");

      // Show YOUR custom dialog
      await _showForceUpdateDialog(
        context,
        info,
      );

      // User cannot continue without updating
      return false;
    } catch (e, stackTrace) {
      debugPrint("ANDROID UPDATE CHECK ERROR: $e");
      debugPrint("ANDROID UPDATE STACKTRACE:\n$stackTrace");

      // Decide whether network/API failure should block your app.
      return true;
    }
  }
  // static Future<bool> _checkAndroidUpdate(BuildContext context,) async {
  //   try {
  //     debugPrint(
  //       "APP UPDATE: Checking Android update...",
  //     );
  //
  //     final AppUpdateInfo info =
  //     await InAppUpdate.checkForUpdate();
  //
  //     debugPrint(
  //       "APP UPDATE: availability = "
  //           "${info.updateAvailability}",
  //     );
  //
  //     debugPrint(
  //       "APP UPDATE: immediateAllowed = "
  //           "${info.immediateUpdateAllowed}",
  //     );
  //
  //     debugPrint(
  //       "APP UPDATE: flexibleAllowed = "
  //           "${info.flexibleUpdateAllowed}",
  //     );
  //
  //     // -----------------------------------------------------------------------
  //     // NO UPDATE
  //     // -----------------------------------------------------------------------
  //
  //     if (info.updateAvailability !=
  //         UpdateAvailability.updateAvailable) {
  //       debugPrint(
  //         "APP UPDATE: No update available",
  //       );
  //
  //       return true;
  //     }
  //
  //     // -----------------------------------------------------------------------
  //     // UPDATE AVAILABLE
  //     // -----------------------------------------------------------------------
  //
  //     debugPrint(
  //       "APP UPDATE: UPDATE AVAILABLE",
  //     );
  //
  //     // Show OUR mandatory dialog.
  //     await _showForceUpdateDialog(
  //       context,
  //     );
  //
  //     return false;
  //   } catch (e, stackTrace) {
  //     debugPrint(
  //       "ANDROID UPDATE CHECK ERROR: $e",
  //     );
  //
  //     debugPrint(
  //       "ANDROID UPDATE STACKTRACE:\n$stackTrace",
  //     );
  //
  //     return true;
  //   }
  // }

  // ===========================================================================
  // IOS
  // ===========================================================================

  static Future<bool> _checkIOSUpdate(
      BuildContext context,
      ) async {
    try {
      final packageInfo =
      await PackageInfo.fromPlatform();

      final currentVersion =
          packageInfo.version;

      debugPrint(
        "APP UPDATE: Current iOS version = "
            "$currentVersion",
      );

      debugPrint(
        "APP UPDATE: Latest iOS version = "
            "$iosLatestVersion",
      );

      if (_isUpdateRequired(
        currentVersion,
        iosLatestVersion,
      )) {
        debugPrint(
          "APP UPDATE: iOS UPDATE AVAILABLE",
        );

        await _showForceUpdateDialog(
          context,
        );

        return false;
      }

      debugPrint(
        "APP UPDATE: iOS is up to date",
      );

      return true;
    } catch (e, stackTrace) {
      debugPrint(
        "IOS UPDATE CHECK ERROR: $e",
      );

      debugPrint(
        "IOS UPDATE STACKTRACE:\n$stackTrace",
      );

      return true;
    }
  }
  // ===========================================================================
  // FORCE UPDATE DIALOG
  // ===========================================================================

  static Future<void> _showForceUpdateDialog(
      BuildContext context, [
        AppUpdateInfo? info,
      ]) async {
    if (!context.mounted) {
      return;
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return PopScope(
          canPop: false,
          child: AlertDialog(
            title: const Text(
              "Update Required",
            ),
            content: const Text(
              "A new version of the app is available. "
                  "Please update the app to continue.",
            ),
            actions: [
              TextButton(
                onPressed: () {
                  debugPrint(
                    "APP UPDATE: User selected EXIT",
                  );

                  SystemNavigator.pop();
                },
                child: const Text("EXIT"),
              ),

              ElevatedButton(
                onPressed: () async {
                  debugPrint(
                    "APP UPDATE: User selected UPDATE",
                  );

                  await _startUpdate(info);
                },
                child: const Text("UPDATE"),
              ),
            ],
          ),
        );
      },
    );
  }
  // ===========================================================================
  // START UPDATE
  // ===========================================================================
  static Future<void> _startUpdate(
      AppUpdateInfo? info,
      ) async {
    try {
      // ============================================================
      // IOS
      // ============================================================

      if (Platform.isIOS) {
        await _openStore();
        return;
      }

      // ============================================================
      // ANDROID
      // ============================================================

      if (Platform.isAndroid) {
        // Android requires AppUpdateInfo
        if (info == null) {
          debugPrint(
            "APP UPDATE: AppUpdateInfo is null",
          );

          // Fallback to Play Store
          await _openStore();
          return;
        }

        debugPrint(
          "APP UPDATE: Starting Android immediate update...",
        );

        // ----------------------------------------------------------
        // Immediate update available
        // ----------------------------------------------------------

        if (info.immediateUpdateAllowed) {
          debugPrint(
            "APP UPDATE: Immediate update allowed",
          );

          final result =
          await InAppUpdate.performImmediateUpdate();

          debugPrint(
            "APP UPDATE: Immediate update result = $result",
          );

          return;
        }

        // ----------------------------------------------------------
        // Immediate update NOT allowed
        // ----------------------------------------------------------

        debugPrint(
          "APP UPDATE: Immediate update not allowed",
        );

        await _openStore();
        return;
      }
    } catch (e, stackTrace) {
      debugPrint(
        "APP UPDATE START ERROR: $e",
      );

      debugPrint(
        "APP UPDATE STACKTRACE:\n$stackTrace",
      );

      // Fallback
      await _openStore();
    }
  }

  // static Future<void> _startUpdate() async {
  //   try {
  //     // -----------------------------------------------------------------------
  //     // ANDROID
  //     // -----------------------------------------------------------------------
  //
  //     if (Platform.isAndroid) {
  //       debugPrint(
  //         "APP UPDATE: Starting Android update...",
  //       );
  //
  //       final info =
  //       await InAppUpdate.checkForUpdate();
  //
  //       if (info.updateAvailability ==
  //           UpdateAvailability.updateAvailable) {
  //         if (info.immediateUpdateAllowed) {
  //           debugPrint(
  //             "APP UPDATE: Immediate update allowed",
  //           );
  //
  //           await InAppUpdate.performImmediateUpdate();
  //
  //           return;
  //         }
  //
  //         debugPrint(
  //           "APP UPDATE: Immediate update not allowed",
  //         );
  //
  //         // Fallback to Play Store.
  //         await _openStore();
  //
  //         return;
  //       }
  //
  //       debugPrint(
  //         "APP UPDATE: No update available",
  //       );
  //
  //       return;
  //     }
  //
  //     // -----------------------------------------------------------------------
  //     // IOS
  //     // -----------------------------------------------------------------------
  //
  //     if (Platform.isIOS) {
  //       await _openStore();
  //     }
  //   } catch (e, stackTrace) {
  //     debugPrint(
  //       "APP UPDATE START ERROR: $e",
  //     );
  //
  //     debugPrint(
  //       "APP UPDATE STACKTRACE:\n$stackTrace",
  //     );
  //
  //     // If Android immediate update fails,
  //     // open Play Store as fallback.
  //     await _openStore();
  //   }
  // }

  // ===========================================================================
  // OPEN STORE
  // ===========================================================================

  static Future<void> _openStore() async {
    final Uri url = Platform.isAndroid
        ? Uri.parse(
      "https://play.google.com/store/apps/details?id=$androidPackageName",
    )
        : Uri.parse(
      "https://apps.apple.com/app/id6757391560",
    );

    debugPrint(
      "APP UPDATE: Opening store: $url",
    );

    if (await canLaunchUrl(url)) {
      await launchUrl(
        url,
        mode: LaunchMode.externalApplication,
      );
    } else {
      debugPrint(
        "APP UPDATE: Could not launch store URL",
      );
    }
  }

  // ===========================================================================
  // VERSION COMPARISON
  // ===========================================================================

  static bool _isUpdateRequired(
      String currentVersion,
      String latestVersion,
      ) {
    final current =
    _parseVersion(currentVersion);

    final latest =
    _parseVersion(latestVersion);

    final length =
    current.length > latest.length
        ? current.length
        : latest.length;

    for (int i = 0; i < length; i++) {
      final currentPart =
      i < current.length
          ? current[i]
          : 0;

      final latestPart =
      i < latest.length
          ? latest[i]
          : 0;

      if (currentPart < latestPart) {
        return true;
      }

      if (currentPart > latestPart) {
        return false;
      }
    }

    return false;
  }

  static List<int> _parseVersion(
      String version,
      ) {
    return version
        .split('.')
        .map(
          (part) =>
      int.tryParse(part) ?? 0,
    )
        .toList();
  }
}