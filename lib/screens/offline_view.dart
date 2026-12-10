// Shown in the Bookings tab when the phone has no internet connection.
// Bookings that are already saved on the phone stay visible.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:lockerfy/models/booking.dart';
import 'package:lockerfy/providers/booking_provider.dart';
import 'package:lockerfy/providers/connectivity_provider.dart';
import 'package:lockerfy/routes.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/utils/format.dart';
import 'package:lockerfy/widgets/app_buttons.dart';
import 'package:lockerfy/widgets/app_surfaces.dart';
import 'package:lockerfy/widgets/booking_card.dart';

class OfflineView extends StatelessWidget {
  const OfflineView({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final conn = context.watch<ConnectivityProvider>();
    final bookings = context.watch<BookingProvider>();

    // Active bookings first, then upcoming ones.
    final saved = [
      ...bookings.withStatus(BookingStatus.active),
      ...bookings.withStatus(BookingStatus.reserved),
    ];

    return Column(
      children: [
        // Dark banner at the top. The top padding keeps it below the status bar.
        Container(
          width: double.infinity,
          color: p.navy,
          padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 12, 16, 12),
          child: Text('You are offline. Showing saved information.',
              textAlign: TextAlign.center, style: ts(context, 15, color: Colors.white)),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
            children: [
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(color: p.slate, shape: BoxShape.circle),
                  child: Icon(Icons.wifi_off_rounded, size: 32, color: p.slateText),
                ),
              ),
              const SizedBox(height: 18),
              Text('No connection',
                  textAlign: TextAlign.center, style: ts(context, 28, w: FontWeight.w800)),
              const SizedBox(height: 10),
              Text('New reservations need internet. Your saved bookings are still available.',
                  textAlign: TextAlign.center, style: ts(context, 17, color: p.muted, height: 1.4)),
              const SizedBox(height: 22),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: PrimaryButton(
                  label: 'Try again',
                  loading: conn.checking, // spinner while the check runs
                  onPressed: () => context.read<ConnectivityProvider>().check(),
                ),
              ),
              const SizedBox(height: 28),
              Text('Saved booking', style: ts(context, 20, w: FontWeight.w800)),
              const SizedBox(height: 12),
              if (saved.isEmpty)
                Text('You have no saved bookings on this device.', style: ts(context, 15, color: p.muted))
              else
                for (final b in saved)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppCard(
                      onTap: () => Navigator.of(context).pushNamed(Routes.booking, arguments: b.id),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(b.locationName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: ts(context, 18, w: FontWeight.w800)),
                              ),
                              const SizedBox(width: 8),
                              BookingStatusPill(booking: b),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${b.lockerLabel} · ${dayLabel(b.start)} ${fmtRangeFull(b.start, b.end)} · Ref ${b.ref}',
                            style: ts(context, 15, color: p.muted, height: 1.35),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}