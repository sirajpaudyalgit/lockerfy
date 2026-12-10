// Bookings tab: the customer's bookings in four groups
// (Upcoming, Active, Done, Cancelled) with a cancel action.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:lockerfy/models/booking.dart';
import 'package:lockerfy/providers/booking_provider.dart';
import 'package:lockerfy/providers/connectivity_provider.dart';
import 'package:lockerfy/providers/locker_provider.dart';
import 'package:lockerfy/providers/nav_provider.dart';
import 'package:lockerfy/routes.dart';
import 'package:lockerfy/screens/offline_view.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/utils/format.dart';
import 'package:lockerfy/widgets/app_buttons.dart';
import 'package:lockerfy/widgets/app_inputs.dart';
import 'package:lockerfy/widgets/app_surfaces.dart';
import 'package:lockerfy/widgets/booking_card.dart';
import 'package:lockerfy/widgets/sheets.dart';
import 'package:lockerfy/widgets/state_views.dart';

class BookingsTab extends StatefulWidget {
  const BookingsTab({super.key});

  @override
  State<BookingsTab> createState() => _BookingsTabState();
}

class _BookingsTabState extends State<BookingsTab> {
  int _tab = 0;

  // The four tabs and the booking status that each tab shows.
  static const _labels = ['Upcoming', 'Active', 'Done', 'Cancelled'];
  static const _statuses = [
    BookingStatus.reserved,
    BookingStatus.active,
    BookingStatus.completed,
    BookingStatus.cancelled,
  ];

  // Title and message of the empty view for each tab.
  static const _emptyText = [
    ('No upcoming bookings', 'Reserve a locker and it will show up here.'),
    ('No active lockers', 'Your locker becomes active once staff record your cash payment.'),
    ('Nothing finished yet', 'Completed bookings will appear here.'),
    ('No cancelled bookings', 'Bookings you cancel will appear here.'),
  ];

  /// Asks for confirmation, then cancels the booking and frees the compartment.
  Future<void> _cancel(Booking b) async {
    final p = context.pal;
    final started = DateTime.now().isAfter(b.start);
    final confirmed = await showAppSheet<bool>(
      context,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Cancel this booking?', style: ts(ctx, 26, w: FontWeight.w800)),
          const SizedBox(height: 10),
          Text(
            // The message changes if the start time has already passed.
            started
                ? 'Locker ${b.compartmentId} at ${b.locationName} will be released. The start time has passed, so staff may note this as a late cancellation. You have not paid anything yet.'
                : 'Locker ${b.compartmentId} at ${b.locationName} will be released. Cancelling before ${fmtTime(b.start)} is free. You have not paid anything yet.',
            style: ts(ctx, 17, color: p.muted, height: 1.45),
          ),
          const SizedBox(height: 24),
          PrimaryButton(label: 'Keep booking', onPressed: () => Navigator.of(ctx).pop(false)),
          const SizedBox(height: 12),
          SecondaryButton(label: 'Cancel booking', color: p.red, onPressed: () => Navigator.of(ctx).pop(true)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final err = await context.read<BookingProvider>().cancel(b.id, context.read<LockerProvider>());
    if (!mounted) return;
    toast(context, err ?? 'Booking cancelled. Locker ${b.compartmentId} released.');
  }

  @override
  Widget build(BuildContext context) {
    // Without internet the tab shows the offline view with the saved bookings.
    final conn = context.watch<ConnectivityProvider>();
    if (!conn.online) return const OfflineView();

    final bookings = context.watch<BookingProvider>();
    final items = bookings.withStatus(_statuses[_tab]);

    Widget body;
    if (bookings.error != null) {
      body = ErrorState(message: bookings.error!, onRetry: bookings.reseed);
    } else if (items.isEmpty) {
      body = EmptyState(
        icon: Icons.calendar_today_outlined,
        title: _emptyText[_tab].$1,
        message: _emptyText[_tab].$2,
        // Only the "Upcoming" tab offers a shortcut to the Home tab.
        actionLabel: _tab == 0 ? 'Find a locker' : null,
        onAction: _tab == 0 ? () => context.read<NavProvider>().setTab(0) : null,
      );
    } else {
      body = Column(
        children: [
          for (final b in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: BookingCard(
                booking: b,
                onView: () => Navigator.of(context).pushNamed(Routes.booking, arguments: b.id),
                // Only upcoming bookings can be cancelled by the customer.
                onCancel: b.status == BookingStatus.reserved ? () => _cancel(b) : null,
              ),
            ),
        ],
      );
    }

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        children: [
          Text('My bookings', style: ts(context, 28, w: FontWeight.w800)),
          const SizedBox(height: 16),
          SegmentedTabs(labels: _labels, index: _tab, onChanged: (i) => setState(() => _tab = i)),
          const SizedBox(height: 16),
          body,
        ],
      ),
    );
  }
}