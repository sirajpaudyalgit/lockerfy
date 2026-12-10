// Booking status pill and the booking card used in the Bookings list.

import 'package:material_ui/material_ui.dart';

import 'package:lockerfy/models/booking.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/utils/format.dart';
import 'package:lockerfy/widgets/app_buttons.dart';
import 'package:lockerfy/widgets/app_surfaces.dart';

/// Coloured pill that names the booking status.
class BookingStatusPill extends StatelessWidget {
  const BookingStatusPill({super.key, required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    switch (booking.status) {
      case BookingStatus.reserved:
        return StatusPill(text: 'Payment pending', bg: p.amberBg, fg: p.amber);
      case BookingStatus.active:
        return StatusPill(text: 'Active', bg: p.greenBg, fg: p.green);
      case BookingStatus.completed:
        return StatusPill(text: 'Completed', bg: p.slate, fg: p.slateText);
      case BookingStatus.cancelled:
        return StatusPill(text: 'Cancelled', bg: p.redBg, fg: p.red);
    }
  }
}

/// Summary card of one booking with "View details" and an optional "Cancel" button.
class BookingCard extends StatelessWidget {
  const BookingCard({super.key, required this.booking, required this.onView, this.onCancel});
  final Booking booking;
  final VoidCallback onView;

  /// Only given for upcoming bookings. When null, the Cancel button is hidden.
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final b = booking;
    final paid = b.cashPaid ? 'Paid' : 'Cash';
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${dayLabel(b.start)} · ${fmtRangeCompact(b.start, b.end)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(context, 15, color: p.muted),
                ),
              ),
              const SizedBox(width: 8),
              BookingStatusPill(booking: b),
            ],
          ),
          const SizedBox(height: 8),
          Text(b.locationName,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(context, 18, w: FontWeight.w800)),
          const SizedBox(height: 2),
          Text('${b.lockerLabel} · $paid NPR ${b.total}', style: ts(context, 15, color: p.muted)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: SecondaryButton(label: 'View details', onPressed: onView, height: 48)),
              if (onCancel != null) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: SecondaryButton(label: 'Cancel', onPressed: onCancel, color: p.red, height: 48),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}