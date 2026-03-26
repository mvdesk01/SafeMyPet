// internet_provider.dart
import 'package:flutter/material.dart';
import 'internet_service.dart';

class InternetProvider extends ChangeNotifier {
  bool _hasInternet = true;
  bool _isChecking = false;

  bool get hasInternet => _hasInternet;
  bool get isChecking => _isChecking;

  void setInternetStatus(bool status) {
    if (_hasInternet != status) {
      _hasInternet = status;
      notifyListeners();
    }
  }

  void setChecking(bool checking) {
    _isChecking = checking;
    notifyListeners();
  }
}