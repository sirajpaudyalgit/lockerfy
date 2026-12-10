// Staff "Locker Desk": all bookings in one list, with search and filters.
// Staff open a booking to confirm arrival and cash payment, or to mark the bag collected.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:lockerfy/models/booking.dart';
import 'package:lockerfy/providers/auth_provider.dart';
import 'package:lockerfy/providers/booking_provider.dart';
import 'package:lockerfy/providers/locker_provider.dart';
import 'package:lockerfy/routes.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/utils/format.dart';
import 'package:lockerfy/widgets/app_buttons.dart';
import 'package:lockerfy/widgets/app_inputs.dart';
import 'package:lockerfy/widgets/app_surfaces.dart';
import 'package:lockerfy/widgets/booking_card.dart';
import 'package:lockerfy/widgets/nav_widgets.dart';
import 'package:lockerfy/widgets/sheets.dart';
import 'package:lockerfy/widgets/state_views.dart';

/// Status pill for the desk. A reserved booking is shown as "Awaiting arrival",
/// because staff are waiting for the customer.
Widget _deskPill(BuildContext context, Booking b) {
  final p = context.pal;
  if (b.status == BookingStatus.reserved) {
    return StatusPill(text: 'Awaiting arrival', bg: p.amberBg, fg: p.amber);
  }
  return BookingStatusPill(booking: b);
}

/// Sort order of the list: bookings that need action come first.
int _order(BookingStatus s) {
  switch (s) {
    case BookingStatus.reserved:
      return 0;
    case BookingStatus.active:
      return 1;
    case BookingStatus.completed:
      return 2;
    case BookingStatus.cancelled:
      return 3;
  }
}

class StaffDeskScreen extends StatefulWidget {
  const StaffDeskScreen({super.key});

  @override
  State<StaffDeskScreen> createState() => _StaffDeskScreenState();
}

class _StaffDeskScreenState extends State<StaffDeskScreen> {
  final _search = TextEditingController();
  int _filter = 0;

  // Filter chips and the booking status that each one shows (null = all).
  static const _labels = ['All', 'Awaiting', 'Active', 'Done', 'Cancelled'];
  static const List<BookingStatus?> _statuses = [
    null,
    BookingStatus.reserved,
    BookingStatus.active,
    BookingStatus.completed,
    BookingStatus.cancelled,
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Asks for confirmation, then signs the staff member out.
  Future<void> _logout() async {
    final ok = await confirmLogout(context,
        message: 'You will need to sign in again to use the Locker Desk.');
    if (!ok || !mounted) return;
    context.read<AuthProvider>().logout();
    Navigator.of(context).pushNamedAndRemoveUntil(Routes.auth, (r) => false);
  }

  void _open(Booking b) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => _DeskDetailPage(bookingId: b.id)));
  }

  /// A small summary tile (Awaiting, Active, Cash in).
  Widget _tile(BuildContext context, String label, String value, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: ts(context, 22, w: FontWeight.w800, color: fg)),
          ),
          const SizedBox(height: 2),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(context, 13, color: fg)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final auth = context.watch<AuthProvider>();

    // Safety net: only staff may see this screen.
    if (!auth.isStaff) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: EmptyState(
              icon: Icons.lock_outline,
              title: 'Staff only',
              message: 'Sign in with a staff account to open the Locker Desk.',
              actionLabel: 'Go to sign in',
              onAction: () => Navigator.of(context).pushNamedAndRemoveUntil(Routes.auth, (r) => false),
            ),
          ),
        ),
      );
    }

    // Numbers for the summary tiles.
    final all = context.watch<BookingProvider>().all;
    final awaiting = all.where((b) => b.status == BookingStatus.reserved).length;
    final active = all.where((b) => b.status == BookingStatus.active).length;
    final cash = all.where((b) => b.cashPaid).fold<int>(0, (sum, b) => sum + b.total);

    // Apply the search text and the selected filter, then sort the result.
    final q = _search.text.trim().toLowerCase();
    final status = _statuses[_filter];
    final items = all.where((b) {
      if (status != null && b.status != status) return false;
      if (q.isEmpty) return true;
      return b.ref.toLowerCase().contains(q) ||
          b.customerName.toLowerCase().contains(q) ||
          b.locationName.toLowerCase().contains(q) ||
          b.compartmentId.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) {
        final byStatus = _order(a.status).compareTo(_order(b.status));
        if (byStatus != 0) return byStatus;
        // Open bookings: soonest first. Finished bookings: most recent first.
        return _order(a.status) <= 1 ? a.start.compareTo(b.start) : b.start.compareTo(a.start);
      });

    // Decide what the list area shows: no bookings at all, no match, or the cards.
    Widget list;
    if (all.isEmpty) {
      list = const EmptyState(
        icon: Icons.inbox_outlined,
        title: 'No bookings yet',
        message: 'Customer reservations will appear here as soon as they are made.',
      );
    } else if (items.isEmpty) {
      list = EmptyState(
        icon: Icons.search_off,
        title: 'No matching bookings',
        message: 'Try another search or filter.',
        actionLabel: (q.isNotEmpty || _filter != 0) ? 'Clear filters' : null,
        onAction: (q.isNotEmpty || _filter != 0)
            ? () => setState(() {
                  _search.clear();
                  _filter = 0;
                })
            : null,
      );
    } else {
      list = Column(
        children: [
          for (final b in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                onTap: () => _open(b),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(b.ref,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ts(context, 17, w: FontWeight.w800)),
                          ),
                          const SizedBox(width: 8),
                          _deskPill(context, b),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('${b.customerName} · ${b.locationName}',
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(context, 15, color: p.muted)),
                      Text('${b.lockerLabel} · ${dayLabel(b.start)} ${fmtRangeCompact(b.start, b.end)}',
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(context, 15, color: p.muted)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              b.status == BookingStatus.cancelled
                                  ? 'No payment'
                                  : (b.cashPaid ? 'Cash received NPR ${b.total}' : 'Cash due NPR ${b.total}'),
                              style: ts(context, 15, w: FontWeight.w700),
                            ),
                          ),
                          Icon(Icons.chevron_right, color: p.muted),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            Row(
              children: [
                Expanded(child: Text('Locker Desk', style: ts(context, 28, w: FontWeight.w800))),
                StatusPill(text: 'Staff only', bg: p.primaryTint, fg: p.primaryTintText, size: 14),
                IconButton(
                  tooltip: 'Log out',
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: Icon(Icons.logout, color: p.red),
                  onPressed: _logout,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _tile(context, 'Awaiting', '$awaiting', p.amberBg, p.amber)),
                const SizedBox(width: 10),
                Expanded(child: _tile(context, 'Active', '$active', p.greenBg, p.green)),
                const SizedBox(width: 10),
                Expanded(child: _tile(context, 'Cash in', 'NPR $cash', p.primaryTint, p.primaryTintText)),
              ],
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _search,
              hint: 'Search reference, customer or locker',
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              prefix: Icon(Icons.search, color: p.muted),
              suffix: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: Icon(Icons.close, color: p.muted),
                      onPressed: () => setState(_search.clear),
                    ),
            ),
            const SizedBox(height: 14),
            ChipRow(
              labels: _labels,
              isSelected: (i) => _filter == i,
              onTap: (i) => setState(() => _filter = i),
            ),
            const SizedBox(height: 16),
            Text('${items.length} ${items.length == 1 ? 'booking' : 'bookings'}',
                style: ts(context, 15, color: p.muted, w: FontWeight.w600)),
            const SizedBox(height: 10),
            list,
          ],
        ),
      ),
    );
  }
}

/// Detail page of one booking for staff. It contains the actions that change the booking.
/// The page keeps only the booking id and reads the live booking each time it builds,
/// so it always shows the latest status.
class _DeskDetailPage extends StatelessWidget {
  const _DeskDetailPage({required this.bookingId});
  final String bookingId;

  /// Staff confirm that the customer arrived and that the cash was received.
  /// The booking becomes active after the confirmation.
  Future<void> _arrivedAndPaid(BuildContext context, Booking b) async {
    final ok = await showAppSheet<bool>(
      context,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Confirm arrival and payment?', style: ts(ctx, 26, w: FontWeight.w800)),
          const SizedBox(height: 10),
          Text(
            'Check ${b.customerName}\'s identity and the reference ${b.ref}. '
            'Confirm only after you have received NPR ${b.total} in cash. The locker ${b.compartmentId} will become active.',
            style: ts(ctx, 17, color: ctx.pal.muted, height: 1.45),
          ),
          const SizedBox(height: 24),
          PrimaryButton(label: 'Yes, NPR ${b.total} received', onPressed: () => Navigator.of(ctx).pop(true)),
          const SizedBox(height: 12),
          SecondaryButton(label: 'Not yet', onPressed: () => Navigator.of(ctx).pop(false)),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final err = await context.read<BookingProvider>().arrivedAndPaid(b.id);
    if (!context.mounted) return;
    toast(context, err ?? 'Arrival verified and NPR ${b.total} recorded. Locker is now active.');
  }

  /// Staff confirm that the bag was collected. The booking completes
  /// and the compartment can be booked again.
  Future<void> _collected(BuildContext context, Booking b) async {
    final ok = await showAppSheet<bool>(
      context,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Bag collected?', style: ts(ctx, 26, w: FontWeight.w800)),
          const SizedBox(height: 10),
          Text('Confirm that ${b.customerName} has taken their belongings. Locker ${b.compartmentId} will be released for new bookings.',
              style: ts(ctx, 17, color: ctx.pal.muted, height: 1.45)),
          const SizedBox(height: 24),
          PrimaryButton(label: 'Yes, mark collected', onPressed: () => Navigator.of(ctx).pop(true)),
          const SizedBox(height: 12),
          SecondaryButton(label: 'Not yet', onPressed: () => Navigator.of(ctx).pop(false)),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final err = await context.read<BookingProvider>().markCollected(b.id, context.read<LockerProvider>());
    if (!context.mounted) return;
    toast(context, err ?? 'Booking completed. Locker released.');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final b = context.watch<BookingProvider>().byId(bookingId);

    if (b == null) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const Padding(padding: EdgeInsets.all(20), child: BackHeader(title: 'Booking')),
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

    // Payment text for the details card.
    final String paymentLabel;
    switch (b.status) {
      case BookingStatus.cancelled:
        paymentLabel = 'None';
      default:
        paymentLabel = b.cashPaid ? 'Received' : 'Pending';
    }

    // The available action depends on the booking status.
    Widget action;
    switch (b.status) {
      case BookingStatus.reserved:
        action = PrimaryButton(
            label: 'Arrived & Payment Received', onPressed: () => _arrivedAndPaid(context, b));
      case BookingStatus.active:
        action = PrimaryButton(label: 'Mark bag collected', onPressed: () => _collected(context, b));
      case BookingStatus.completed:
        action = Text('This booking is completed. Nothing more to do.',
            style: ts(context, 15, color: p.muted, height: 1.4));
      case BookingStatus.cancelled:
        action = Text('This booking was cancelled. No payment is due.',
            style: ts(context, 15, color: p.red, w: FontWeight.w600, height: 1.4));
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            BackHeader(title: 'Booking', trailing: _deskPill(context, b)),
            const SizedBox(height: 20),
            Text(b.ref, style: ts(context, 30, w: FontWeight.w800, ls: 0.5)),
            const SizedBox(height: 14),
            RowsCard(rows: [
              KV('Customer', b.customerName),
              KV('Location', b.locationName),
              KV('Locker', b.lockerLabel),
              KV('Window', '${dayLabel(b.start)} ${fmtRangeCompact(b.start, b.end)}'),
              KV('Duration', fmtDuration(b.hours)),
              KV('Payment', paymentLabel),
              KV(b.cashPaid ? 'Cash received' : 'Cash due', 'NPR ${b.total}', big: true),
            ]),
            const SizedBox(height: 16),
            action,
            const SizedBox(height: 12),
            Text('Only staff can mark cash as paid. Customers cannot change payment status.',
                style: ts(context, 15, color: p.muted, height: 1.4)),
            const SizedBox(height: 16),
            // Activity record: every step of the booking with its time.
            AppCard(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Activity record', style: ts(context, 17, w: FontWeight.w800)),
                    const SizedBox(height: 6),
                    if (b.log.isEmpty)
                      Text('No activity yet.', style: ts(context, 15, color: p.muted))
                    else
                      for (final e in b.log)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text('${fmtTime(e.at)} · ${e.text}', style: ts(context, 15, color: p.muted)),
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