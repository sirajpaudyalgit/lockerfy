// Maps every route name to the screen that it opens.

import 'package:material_ui/material_ui.dart';

import 'package:lockerfy/routes.dart';
import 'package:lockerfy/screens/admin_screen.dart';
import 'package:lockerfy/screens/auth_screen.dart';
import 'package:lockerfy/screens/booking_detail_screen.dart';
import 'package:lockerfy/screens/compartment_taken_screen.dart';
import 'package:lockerfy/screens/compartments_screen.dart';
import 'package:lockerfy/screens/confirmation_screen.dart';
import 'package:lockerfy/screens/duration_screen.dart';
import 'package:lockerfy/screens/feedback_screen.dart';
import 'package:lockerfy/screens/help_screen.dart';
import 'package:lockerfy/screens/location_details_screen.dart';
import 'package:lockerfy/screens/main_shell.dart';
import 'package:lockerfy/screens/onboarding_screen.dart';
import 'package:lockerfy/screens/privacy_screen.dart';
import 'package:lockerfy/screens/report_issue_screen.dart';
import 'package:lockerfy/screens/review_screen.dart';
import 'package:lockerfy/screens/saved_locations_screen.dart';
import 'package:lockerfy/screens/splash_screen.dart';
import 'package:lockerfy/screens/staff_desk_screen.dart';

final Map<String, WidgetBuilder> appRoutes = {
  Routes.splash: (_) => const SplashScreen(),
  Routes.onboarding: (_) => const OnboardingScreen(),
  Routes.auth: (_) => const AuthScreen(),
  Routes.home: (_) => const MainShell(), // holds the four bottom-navigation tabs
  Routes.location: (_) => const LocationDetailsScreen(),
  Routes.compartments: (_) => const CompartmentsScreen(),
  Routes.duration: (_) => const DurationScreen(),
  Routes.review: (_) => const ReviewScreen(),
  Routes.confirmation: (_) => const ConfirmationScreen(),
  Routes.taken: (_) => const CompartmentTakenScreen(),
  Routes.booking: (_) => const BookingDetailScreen(),
  Routes.staff: (_) => const StaffDeskScreen(),
  Routes.admin: (_) => const AdminScreen(),
  Routes.help: (_) => const HelpScreen(),
  Routes.report: (_) => const ReportIssueScreen(),
  Routes.feedback: (_) => const FeedbackScreen(),
  Routes.saved: (_) => const SavedLocationsScreen(),
  Routes.privacy: (_) => const PrivacyScreen(),
};