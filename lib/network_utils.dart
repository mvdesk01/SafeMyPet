import 'dart:async';
import 'package:internet_connection_checker/internet_connection_checker.dart';

class NetworkUtils {
  static Future<bool> safeInternetCheck({
    Duration timeout = const Duration(seconds: 5),
  }) async {
    try {
      return await InternetConnectionChecker.instance
          .hasConnection
          .timeout(timeout);
    } on TimeoutException {
      return false; // ⛔ DNS / network stuck
    } catch (_) {
      return false; // ⛔ Any unexpected failure
    }
  }
}
