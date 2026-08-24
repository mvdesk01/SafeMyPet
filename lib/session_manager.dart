// import 'package:shared_preferences/shared_preferences.dart';
//
// class SessionManager {
//   static const String keyRememberMe = "remember_me";
//   static const String keyLoggedUser = "logged_user";
//   static const String key_user = "user_role";
//
//   // ✅ NEW KEYS
//   static const String keyOwnerId = "owner_id";
//   static const String keyOwnerName = "owner_name";
//   static const _alertBannerShownKey = "alert_banner_shown";
//
//
//   /// Save login session
//   static Future<void> saveLogin(String email, String role) async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setBool(keyRememberMe, true);
//     await prefs.setString(keyLoggedUser, email);
//     await prefs.setString(key_user, role);
//   }
//
//   /// ✅ SAVE OWNER ID
//   static Future<void> saveOwnerId(String ownerId) async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setString(keyOwnerId, ownerId);
//   }
//
//   /// ✅ GET OWNER ID
//   static Future<String?> getOwnerId() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getString(keyOwnerId);
//   }
//
//   /// ✅ SAVE OWNER NAME
//   static Future<void> saveOwnerName(String ownerName) async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setString(keyOwnerName, ownerName);
//   }
//
//   /// ✅ GET OWNER NAME
//   static Future<String?> getOwnerName() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getString(keyOwnerName);
//   }
//
//   /// Clear login session
//   static Future<void> logout() async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setBool(keyRememberMe, false);
//     await prefs.remove(keyLoggedUser);
//     await prefs.remove(key_user);
//     await prefs.remove(keyOwnerId);
//     await prefs.remove(keyOwnerName); // ✅ clear owner name
//   }
//
//   /// Check if user is remembered
//   static Future<bool> isRemembered() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getBool(keyRememberMe) ?? false;
//   }
//
//   /// Get logged user email
//   static Future<String?> getLoggedUser() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getString(keyLoggedUser);
//   }
//
//   /// Get user role
//   static Future<String?> getUserRole() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getString(key_user);
//   }
//
//
//
// ///banner
//   static Future<bool> isAlertBannerShown() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getBool(_alertBannerShownKey) ?? false;
//   }
//
//   static Future<void> setAlertBannerShown() async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setBool(_alertBannerShownKey, true);
//   }
//
//   static Future<void> clearAlertBannerShown() async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.remove(_alertBannerShownKey);
//   }
//   static const _lastAlertCountKey = "last_alert_count";
//
//   static Future<int> getLastAlertCount() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getInt(_lastAlertCountKey) ?? 0;
//   }
//
//   static Future<void> setLastAlertCount(int count) async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setInt(_lastAlertCountKey, count);
//   }
//
// }

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SessionManager {
  static const String keyRememberMe = "remember_me";
  static const String keyLoggedUser = "logged_user";
  static const String key_user = "user_role";

  // ✅ NEW KEYS
  static const String keyOwnerId = "owner_id";
  static const String keyOwnerName = "owner_name";
  static const String keyMobilenumber = "mobile_number";
  static const _alertBannerShownKey = "alert_banner_shown";

  static const String keyDoctorId = "doctor_id";
  static const String keyDoctorName = "doctor_name";

  static const String userFCMToken = "user_FCM_Token";

  static Future<void> saveFCMToken (String fcmToken) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(userFCMToken, fcmToken);
  }

  static Future<String?> fetchFCMToken () async {
    final prefs = await SharedPreferences.getInstance();
    return  prefs.getString(userFCMToken);
  }

  static Future<void> saveDoctorName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyDoctorName, name);
  }

  static Future<String?> getDoctorName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyDoctorName);
  }



  /// Save login session
  static Future<void> saveLogin(String email, String role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyRememberMe, true);
    await prefs.setString(keyLoggedUser, email);
    await prefs.setString(key_user, role);
  }

  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(keyRememberMe);
    await prefs.remove(keyLoggedUser);
    await prefs.remove(key_user);
    await prefs.remove(keyOwnerId);
    await prefs.remove(keyOwnerName);
    await prefs.remove(keyDoctorId);
    await prefs.remove(keyDoctorName);
  }


  /// ✅ SAVE DOCTOR ID
  static Future<void> saveDoctorId(String doctorId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyDoctorId, doctorId);
  }

  /// ✅ GET DOCTOR ID
  static Future<String?> getDoctorId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyDoctorId);
  }


  /// ✅ SAVE OWNER ID
  static Future<void> saveOwnerId(String ownerId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyOwnerId, ownerId);
  }

  /// ✅ GET OWNER ID
  static Future<String?> getOwnerId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyOwnerId);
  }

  /// ✅ SAVE OWNER NAME
  static Future<void> saveOwnerName(String ownerName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyOwnerName, ownerName);
  }

  /// ✅ GET OWNER NAME
  static Future<String?> getOwnerName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyOwnerName);
  }

  static Future<void> savemobilenumber(String mobilenumber) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyMobilenumber, mobilenumber);
  }
  static Future<String?> getMobilenumber() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyMobilenumber);
  }



  /// Clear login session
  static Future<void> logout() async {

    final prefs = await SharedPreferences.getInstance();

    // Clear session
    await prefs.setBool(keyRememberMe, false);
    await prefs.remove(keyLoggedUser);
    await prefs.remove(key_user);
    await prefs.remove(keyOwnerId);
    await prefs.remove(keyOwnerName);
    await prefs.remove(keyDoctorId);
    await prefs.remove(keyDoctorName);

    //  Clear network image cache
    await DefaultCacheManager().emptyCache();

  }

  /// Check if user is remembered
  static Future<bool> isRemembered() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(keyRememberMe) ?? false;
  }

  /// Get logged user email
  static Future<String?> getLoggedUser() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyLoggedUser);
  }

  /// Get user role
  static Future<String?> getUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key_user);
  }



  ///banner
  static Future<bool> isAlertBannerShown() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_alertBannerShownKey) ?? false;
  }

  static Future<void> setAlertBannerShown() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_alertBannerShownKey, true);
  }

  static Future<void> clearAlertBannerShown() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_alertBannerShownKey);
  }
  static const _lastAlertCountKey = "last_alert_count";

  static Future<int> getLastAlertCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_lastAlertCountKey) ?? 0;
  }

  static Future<void> setLastAlertCount(int count) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastAlertCountKey, count);
  }

}

