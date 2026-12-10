// Details of one booking: countdown timer, status checklist, extend and directions.

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:lockerfy/models/booking.dart';
import 'package:lockerfy/providers/booking_provider.dart';
import 'package:lockerfy/providers/locker_provider.dart';
import 'package:lockerfy/routes.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/utils/format.dart';
import 'package:lockerfy/widgets/app_buttons.dart';
import 'package:lockerfy/widgets/app_surfaces.dart';
import 'package:lockerfy/widgets/booking_card.dart';
import 'package:lockerfy/widgets/nav_widgets.dart';
import 'package:lockerfy/widgets/sheets.dart';
import 'package:lockerfy/widgets/state_views.dart';

/// State of one line in the status checklist.
enum _S { done, current, pending }

class BookingDetailScreen extends StatefulWidget {
  const BookingDetailScreen({super.key});

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  Timer? _timer;
  bool _extending = false; // blocks a second tap while the confirmation sheet is open

  @override
  void initState() {
    super.initState();
    // Rebuild every second so the countdown keeps running.
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel(); // always stop the timer, otherwise it keeps running after the screen closes
    super.dispose();
  }

  /// Asks for confirmation, then extends the booking by one hour.
  Future<void> _extend(Booking b) async {
    if (_extending) return;
    final bookings = context.read<BookingProvider>();
    final lockers = context.read<LockerProvider>();

    // Check first, so that the customer is not asked to confirm something that cannot happen.
    final blocker = bookings.canExtend(b.id, lockers);
    if (blocker != null) {
      toast(context, blocker);
      return;
    }

    _extending = true;
    final rate = b.size.rate;
    final newEnd = b.end.add(const Duration(hours: 1));
    final ok = await showAppSheet<bool>(
      context,
      builder: (ctx) {
        final p = ctx.pal;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Extend by 1 hour?', style: ts(ctx, 26, w: FontWeight.w800)),
            const SizedBox(height: 10),
            Text(
              'Locker ${b.compartmentId} will be yours until ${fmtTime(newEnd)}. '
              'This adds NPR $rate, so the cash you pay to staff becomes NPR ${b.total + rate}.',
              style: ts(ctx, 17, color: p.muted, height: 1.45),
            ),
            const SizedBox(height: 24),
            PrimaryButton(label: 'Confirm extension', onPressed: () => Navigator.of(ctx).pop(true)),
            const SizedBox(height: 12),
            SecondaryButton(label: 'Not now', onPressed: () => Navigator.of(ctx).pop(false)),
          ],
        );
      },
    );
    _extending = false;
    if (ok != true || !mounted) return;
    final err = await bookings.extend(b.id, lockers);
    if (!mounted) return;
    toast(context, err ?? 'Extended by 1 hour. New end time ${fmtTime(newEnd)}. Cash due: NPR ${b.total + rate}.');
  }

  void _directions(Booking b) {
    final loc = context.read<LockerProvider>().byId(b.locationId);
    if (loc != null) showDirectionsSheet(context, loc);
  }

  /// One line of the checklist: a dot (tick, filled or empty) and its text.
  Widget _step(BuildContext context, _S s, String text) {
    final p = context.pal;
    Widget dot;
    switch (s) {
      case _S.done:
        dot = Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(color: p.primary, shape: BoxShape.circle),
          child: const Icon(Icons.check, size: 16, color: Colors.white),
        );
      case _S.current:
        dot = Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(color: p.primary, shape: BoxShape.circle),
          child: Center(
            child: Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            ),
          ),
        );
      case _S.pending:
        dot = Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(color: p.slate, shape: BoxShape.circle),
        );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          dot,
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              text,
              style: ts(context, 18,
                  w: s == _S.current ? FontWeight.w800 : FontWeight.w400,
                  color: s == _S.pending ? p.muted : p.ink),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    // The booking id is passed as the route argument.
    final id = routeArg(context);
    final b = id == null ? null : context.watch<BookingProvider>().byId(id);

    if (b == null) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const Padding(padding: EdgeInsets.all(20), child: BackHeader(title: 'Booking details')),
              const Expanded(
                child: Center(
                  child: EmptyState(
                    icon: Icons.event_busy_outlined,
                    title: 'Booking not found',
                    message: 'This booking is no longer available.',
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Text of the dark timer card depends on the booking status.
    final now = DateTime.now();
    var label = '';
    var big = '';
    var sub = '';
    switch (b.status) {
      case BookingStatus.reserved:
        final d = b.start.difference(now);
        label = 'Starts in';
        big = fmtCountdown(d);
        sub = d.isNegative
            ? 'Show your reference to staff on arrival'
            : 'Starts ${dayLabel(b.start, lower: true)} at ${fmtTime(b.start)}';
      case BookingStatus.active:
        final d = b.end.difference(now);
        label = 'Time remaining';
        big = fmtCountdown(d);
        sub = d.isNegative
            ? 'Time is up. Staff may add extra charges.'
            : 'Ends ${dayLabel(b.end, lower: true)} at ${fmtTime(b.end)}';
      case BookingStatus.completed:
        label = 'Completed';
        big = '00:00:00';
        sub = 'Ended ${dayLabel(b.end, lower: true)} at ${fmtTime(b.end)}';
      case BookingStatus.cancelled:
        label = 'Cancelled';
        big = '--:--:--';
        sub = 'This booking was cancelled';
    }

    // Status checklist. Which of the five steps are finished?
    final done = [
      true, // Reserved
      b.verified, // Arrived
      b.cashPaid, // Cash paid
      b.status == BookingStatus.completed, // Active
      b.status == BookingStatus.completed, // Completed
    ];
    // Finished steps get a tick. Exactly one step is "current" (the filled dot).
    final states = <_S>[];
    var currentAssigned = false;
    for (var i = 0; i < 5; i++) {
      if (i == 3 && b.status == BookingStatus.active) {
        states.add(_S.current);
        currentAssigned = true;
      } else if (done[i]) {
        states.add(_S.done);
      } else if (!currentAssigned && b.status == BookingStatus.reserved) {
        states.add(_S.current);
        currentAssigned = true;
      } else {
        states.add(_S.pending);
      }
    }
    const labels = [
      'Reserved',
      'Arrived · staff verified',
      'Cash paid · staff recorded',
      'Active',
      'Completed',
    ];
    // Extending is only possible while the booking is upcoming or active.
    final canChange = b.status == BookingStatus.reserved || b.status == BookingStatus.active;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BackHeader(
                      title: b.status == BookingStatus.active ? 'Active locker' : 'Booking details',
                      trailing: BookingStatusPill(booking: b),
                    ),
                    const SizedBox(height: 16),
                    // Dark card with the countdown.
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 26),
                      decoration: BoxDecoration(color: p.navy, borderRadius: BorderRadius.circular(28)),
                      child: Column(
                        children: [
                          Text(label, style: ts(context, 17, color: const Color(0xFFCBD5E1))),
                          const SizedBox(height: 6),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(big,
                                style: ts(context, 54, w: FontWeight.w800, color: Colors.white, tabular: true)),
                          ),
                          const SizedBox(height: 6),
                          Text(sub,
                              textAlign: TextAlign.center,
                              style: ts(context, 17, color: const Color(0xFFE2E8F0))),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    RowsCard(rows: [
                      KV('Locker', b.lockerLabel),
                      KV('Location', b.locationName),
                      KV('Reference', b.ref),
                    ]),
                    const SizedBox(height: 14),
                    AppCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      child: Column(
                        children: [
                          for (var i = 0; i < 5; i++) _step(context, states[i], labels[i]),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text('Show this reference to staff when you collect your bag. The code is not a receipt.',
                        style: ts(context, 16, color: p.muted, height: 1.4)),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                children: [
                  if (canChange) ...[
                    PrimaryButton(label: 'Extend by 1 hour', onPressed: () => _extend(b)),
                    const SizedBox(height: 12),
                  ],
                  SecondaryButton(label: 'Get directions', onPressed: () => _directions(b)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}