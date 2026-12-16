import 'package:flutter_test/flutter_test.dart';

import '../validator/login_validator.dart';

void main() {
  group('Login Validator Tests', () {

    test('Empty email returns error', () {
      final result = LoginValidator.validateEmailOrPhone('');

      expect(result, 'Email is required');
    });

    test('Invalid email returns error', () {
      final result =
      LoginValidator.validateEmailOrPhone('abc');

      expect(result, 'Enter a valid email');
    });

    test('Valid email returns null', () {
      final result =
      LoginValidator.validateEmailOrPhone('test@gmail.com');

      expect(result, null);
    });

    test('Empty password returns error', () {
      final result =
      LoginValidator.validatePassword('');

      expect(result, 'Password is required');
    });

    test('Short password returns error', () {
      final result =
      LoginValidator.validatePassword('123');

      expect(result, 'Minimum 6 characters');
    });

    test('Valid password returns null', () {
      final result =
      LoginValidator.validatePassword('Admin@123');

      expect(result, null);
    });
  });
}