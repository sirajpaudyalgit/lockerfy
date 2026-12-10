// Route names and small navigation helpers.

import 'package:material_ui/material_ui.dart';

import 'package:lockerfy/providers/auth_provider.dart';

/// Named routes used with Navigator.pushNamed.
class Routes {
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const auth = '/auth';
  static const home = '/home';
  static const location = '/location';
  static const compartments = '/compartments';
  static const duration = '/duration';
  static const review = '/review';
  static const confirmation = '/confirmation';
  static const taken = '/taken';
  static const booking = '/booking';
  static const staff = '/staff';
  static const admin = '/admin';
  static const help = '/help';
  static const report = '/report';
  static const feedback = '/feedback';
  static const saved = '/saved';
  static const privacy = '/privacy';
}

/// Reads the String argument passed to the current route (a location id or booking id).
String? routeArg(BuildContext context) {
  final a = ModalRoute.of(context)?.settings.arguments;
  return a is String ? a : null;
}

/// Chooses the first screen for the current session: admin panel, staff desk,
/// customer home or the login screen.
String startRoute(AuthProvider auth) {
  if (auth.isAdmin) return Routes.admin;
  if (auth.isStaff) return Routes.staff;
  if (auth.isSignedIn) return Routes.home;
  return Routes.auth;
}