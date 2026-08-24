import 'package:facebook_app_events/facebook_app_events.dart';

final FacebookAppEvents facebookAppEvents = FacebookAppEvents();

class MetaEventService {

  /// -----------------------------------------------------------
  /// APP OPEN EVENT
  /// -----------------------------------------------------------
  // static Future<void> trackAppOpen() async {
  //   await facebookAppEvents.logEvent(
  //     name: "fb_mobile_activate_app",
  //   );
  // }

  static Future<void> testEvent() async {

    print("META TEST EVENT CALLED");

    await facebookAppEvents.logEvent(
      name: "test_event",
    );
    await facebookAppEvents.flush();
  }


  static Future<void> trackAppOpen() async {
    await facebookAppEvents.activateApp();

    await facebookAppEvents.flush();
  }

  /// -----------------------------------------------------------
  /// DOCTOR REGISTRATION EVENT
  /// -----------------------------------------------------------
  static Future<void> trackDoctorRegistration() async {
    print("Doctor META EVENT SUCCESS");
    await facebookAppEvents.logCompletedRegistration(
      registrationMethod: "doctor_registration",
    );

    await facebookAppEvents.flush();
  }

  /// -----------------------------------------------------------
  /// OWNER REGISTRATION EVENT
  /// -----------------------------------------------------------
  static Future<void> trackOwnerRegistration() async {
    print("Owner META EVENT SUCCESS");
    await facebookAppEvents.logCompletedRegistration(
      registrationMethod: "owner_registration",
    );

    await facebookAppEvents.flush();
  }

/// -----------------------------------------------------------
/// PURCHASE EVENT
/// Currently not in use
/// Uncomment when payment/purchase flow is added
/// -----------------------------------------------------------

/*
  static Future<void> trackPurchase({
    required double amount,
    required String currency,
  }) async {
    await facebookAppEvents.logPurchase(
      amount: amount,
      currency: currency,
    );
  }
  */

}