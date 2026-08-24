import 'package:firebase_analytics/firebase_analytics.dart';

class AnalyticsService {
  static final FirebaseAnalytics analytics =
      FirebaseAnalytics.instance;

  /// -------------------------------
  /// GENERIC EVENT LOGGER
  /// -------------------------------
  static Future<void> logEvent(
      String name, {
        Map<String, Object>? params,
      }) async {
    await analytics.logEvent(
      name: name,
      parameters: params,

    );

    print("✅ Event Logged: $name");
  }

  /// -------------------------------
  /// APP OPEN
  /// -------------------------------
  static Future<void> logAppOpen() async {
    await analytics.logAppOpen();

    print("✅ App Open Logged");
  }

  /// -------------------------------
  /// LOGIN
  /// -------------------------------
  static Future<void> logLogin({
    required String method,
  }) async {
    await analytics.logLogin(
      loginMethod: method,
    );

    print("✅ Login Event Logged");
  }

  /// -------------------------------
  /// SIGNUP
  /// -------------------------------
  static Future<void> logSignup({
    required String method,
  }) async {
    await analytics.logSignUp(
      signUpMethod: method,
    );

    print("✅ Signup Event Logged");
  }

  /// -------------------------------
  /// ADD NEW PET
  /// -------------------------------
  static Future<void> logAddPet({
    required String petType,
    required String breed,
  }) async {
    await analytics.logEvent(
      name: "add_pet",
      parameters: {
        "pet_type": petType,
        "breed": breed,
      },
    );

    print("✅ Add Pet Event Logged");
  }

  /// -------------------------------
  /// BOOK APPOINTMENT
  /// -------------------------------
  static Future<void> logBookAppointment({
    required String doctorName,
    required String petType,
    required String appointmentType,
  }) async {
    await analytics.logEvent(
      name: "book_pet_appointment",
      parameters: {
        "doctor_name": doctorName,
        "pet_type": petType,
        "appointment_type": appointmentType,
      },
    );

    print("✅ Appointment Event Logged");
  }

  /// -------------------------------
  /// PET PROFILE VIEW
  /// -------------------------------
  static Future<void> logPetProfileView({
    required String petType,
  }) async {
    await analytics.logEvent(
      name: "view_pet_profile",
      parameters: {
        "pet_type": petType,
      },
    );
  }

  /// -------------------------------
  /// SEARCH DOCTOR
  /// -------------------------------
  static Future<void> logDoctorSearch({
    required String specialization,
  }) async {
    await analytics.logEvent(
      name: "search_doctor",
      parameters: {
        "specialization": specialization,
      },
    );
  }

  /// -------------------------------
  /// PET LOST REPORT
  /// -------------------------------
  static Future<void> logLostPetReport({
    required String petType,
  }) async {
    await analytics.logEvent(
      name: "report_lost_pet",
      parameters: {
        "pet_type": petType,
      },
    );
  }

  /// -------------------------------
  /// SCREEN TRACKING
  /// -------------------------------
  static Future<void> setScreen({
    required String screenName,
  }) async {
    await analytics.setCurrentScreen(
      screenName: screenName,
    );

    print("✅ Screen Logged: $screenName");
  }

  /// -------------------------------
  /// USER ID
  /// -------------------------------
  static Future<void> setUserId({
    required String userId,
  }) async {
    await analytics.setUserId(id: userId);
  }

  /// -------------------------------
  /// USER PROPERTY
  /// -------------------------------
  static Future<void> setUserProperty({
    required String name,
    required String value,
  }) async {
    await analytics.setUserProperty(
      name: name,
      value: value,
    );
  }
}