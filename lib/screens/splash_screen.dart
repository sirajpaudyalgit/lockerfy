// First screen: logo, tagline and a "Get started" button.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:lockerfy/providers/auth_provider.dart';
import 'package:lockerfy/providers/settings_provider.dart';
import 'package:lockerfy/routes.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/widgets/app_buttons.dart';
import 'package:lockerfy/widgets/logo_mark.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _going = false; // blocks a second tap while the screen is changing

  /// New users see the onboarding; returning users go straight to their start screen.
  void _start() {
    if (_going) return;
    _going = true;
    final settings = context.read<SettingsProvider>();
    final auth = context.read<AuthProvider>();
    final route = !settings.onboardingDone ? Routes.onboarding : startRoute(auth);
    Navigator.of(context).pushReplacementNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    // The splash is always dark, so these colours do not depend on the theme.
    const navy = Color(0xFF0F172A);
    const soft = Color(0xFFCBD5E1);
    return Scaffold(
      backgroundColor: navy,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              // Spacers push the logo up and the button down on every screen size.
              const Spacer(flex: 3),
              const LogoMark(size: 88),
              const SizedBox(height: 28),
              Text('Lockerfy', style: ts(context, 36, w: FontWeight.w800, color: Colors.white)),
              const SizedBox(height: 8),
              Text('Your belongings, safely stored.', style: ts(context, 17, color: soft)),
              const Spacer(flex: 4),
              PrimaryButton(label: 'Get started', onPressed: _start),
              const SizedBox(height: 56),
            ],
          ),
        ),
      ),
    );
  }
}