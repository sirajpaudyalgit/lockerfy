// Privacy and terms: short text sections in cards.

import 'package:material_ui/material_ui.dart';

import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/widgets/app_surfaces.dart';
import 'package:lockerfy/widgets/nav_widgets.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  // Each entry is a section title and its text.
  static const _sections = [
    ('Your data',
        'Your account and bookings are stored securely in Google Firebase. Lockerfy has no analytics and no ads. Deleting your account cancels your upcoming bookings and removes your profile.'),
    ('Cash payments',
        'Payment is only made in cash at the locker. A booking is not paid until staff record your cash. The reference code is not a receipt.'),
    ('Cancellations',
        'You can cancel an upcoming booking before its start time at no cost. Once staff verify your arrival, the booking can no longer be cancelled in the app.'),
    ('Prototype notice',
        'This is a university prototype with demo locations in Kathmandu. Prices, availability and staff actions are simulated.'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const BackHeader(title: 'Privacy and terms'),
            const SizedBox(height: 24),
            Text('How Lockerfy works', style: ts(context, 28, w: FontWeight.w800)),
            const SizedBox(height: 16),
            for (final s in _sections)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.$1, style: ts(context, 18, w: FontWeight.w800)),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: Text(s.$2, style: ts(context, 15, color: p.muted, height: 1.45)),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}