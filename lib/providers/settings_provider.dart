// Small preferences that stay on the phone (not stored in Firebase).

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider extends ChangeNotifier {
  SettingsProvider(this._p);
  final SharedPreferences _p;

  // Every getter has a default value for the first launch.
  bool get onboardingDone => _p.getBool('onboarding_done') ?? false;
  bool get notifications => _p.getBool('notifications') ?? true;
  String get language => _p.getString('language') ?? 'English';
  bool get locationOn => _p.getBool('location_on') ?? false;

  Future<void> completeOnboarding() async {
    await _p.setBool('onboarding_done', true);
    notifyListeners();
  }

  Future<void> toggleNotifications() async {
    await _p.setBool('notifications', !notifications);
    notifyListeners();
  }

  Future<void> setLanguage(String v) async {
    await _p.setString('language', v);
    notifyListeners();
  }

  Future<void> setLocationOn(bool v) async {
    await _p.setBool('location_on', v);
    notifyListeners();
  }
}