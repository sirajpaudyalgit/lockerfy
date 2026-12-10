// Entry point of the Lockerfy app.
// Starts Firebase, creates the shared providers and launches the UI.

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lockerfy/app_routes.dart';
import 'package:lockerfy/firebase_options.dart';
import 'package:lockerfy/providers/auth_provider.dart';
import 'package:lockerfy/providers/booking_provider.dart';
import 'package:lockerfy/providers/connectivity_provider.dart';
import 'package:lockerfy/providers/feedback_provider.dart';
import 'package:lockerfy/providers/locker_provider.dart';
import 'package:lockerfy/providers/nav_provider.dart';
import 'package:lockerfy/providers/settings_provider.dart';
import 'package:lockerfy/routes.dart';
import 'package:lockerfy/theme/app_theme.dart';

Future<void> main() async {
  // Required before any plugin (Firebase, shared_preferences) is used.
  WidgetsFlutterBinding.ensureInitialized();

  // The designs are portrait only.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Connect to Firebase. If it fails, show a setup message instead of crashing.
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    runApp(_SetupErrorApp('$e'));
    return;
  }

  final prefs = await SharedPreferences.getInstance();

  // These providers need to talk to each other through the signed-in user,
  // so they are created here instead of inside the widget tree.
  final auth = AuthProvider();
  final lockers = LockerProvider();
  final bookings = BookingProvider();
  final feedback = FeedbackProvider();

  // Whenever the signed-in person changes, every data provider
  // re-subscribes to the data that person is allowed to see.
  void bind() {
    lockers.bindAuth(auth.uid, auth.role);
    bookings.bindAuth(auth.uid, auth.role);
    feedback.bindAuth(auth.uid, auth.role);
  }

  auth.addListener(bind);
  await auth.init(); // restores the previous session, if there is one
  bind();

  runApp(LockerfyApp(
    prefs: prefs,
    auth: auth,
    lockers: lockers,
    bookings: bookings,
    feedback: feedback,
  ));
}

/// Root widget. Registers all providers above [MaterialApp] so every screen can use them.
class LockerfyApp extends StatelessWidget {
  const LockerfyApp({
    super.key,
    required this.prefs,
    required this.auth,
    required this.lockers,
    required this.bookings,
    required this.feedback,
  });

  final SharedPreferences prefs;
  final AuthProvider auth;
  final LockerProvider lockers;
  final BookingProvider bookings;
  final FeedbackProvider feedback;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsProvider>(create: (_) => SettingsProvider(prefs)),
        // The providers created in main() are shared with .value, not created again.
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<LockerProvider>.value(value: lockers),
        ChangeNotifierProvider<BookingProvider>.value(value: bookings),
        ChangeNotifierProvider<FeedbackProvider>.value(value: feedback),
        ChangeNotifierProvider<NavProvider>(create: (_) => NavProvider()),
        ChangeNotifierProvider<ConnectivityProvider>(create: (_) => ConnectivityProvider()),
      ],
      child: MaterialApp(
        title: 'Lockerfy',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(Palette.light, Brightness.light),
        darkTheme: AppTheme.build(Palette.dark, Brightness.dark),
        themeMode: ThemeMode.system, // follows the phone setting
        initialRoute: Routes.splash,
        routes: appRoutes,
        builder: (context, child) {
          // Limit the system text size so layouts do not overflow on large-font phones.
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(
              textScaler: mq.textScaler.clamp(minScaleFactor: 1.0, maxScaleFactor: 1.25),
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}

/// Shown only when Firebase cannot start (for example, setup was not finished).
class _SetupErrorApp extends StatelessWidget {
  const _SetupErrorApp(this.message);
  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Text(
                'Firebase is not set up yet.\n\n$message\n\n'
                'Run "flutterfire configure" in the project folder, then restart the app.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}