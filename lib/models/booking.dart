// Data model for a booking. Stored in Firestore under bookings/{reference}.

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:lockerfy/models/locker_location.dart';

/// Life cycle of a booking:
/// reserved (waiting for the customer) -> active (cash paid) -> completed.
/// A reserved booking can also be cancelled.
enum BookingStatus { reserved, active, completed, cancelled }

/// Reads a Firestore timestamp. Falls back to "now" while the server time is pending.
DateTime _dt(Object? v) => v is Timestamp ? v.toDate() : DateTime.now();

/// One line of the activity record, for example "Reservation created".
class LogEntry {
  LogEntry(this.at, this.text);
  final DateTime at;
  final String text;

  factory LogEntry.fromMap(Map<String, dynamic> m) =>
      LogEntry(_dt(m['at']), (m['text'] as String?) ?? '');
}

class Booking {
  Booking({
    required this.id,
    required this.ref,
    required this.locationId,
    required this.locationName,
    required this.compartmentId,
    required this.size,
    required this.start,
    required this.end,
    required this.customerId,
    required this.customerName,
    this.status = BookingStatus.reserved,
    this.verified = false,
    this.cashPaid = false,
    List<LogEntry>? log,
  }) : log = log ?? [];

  /// The document id. It is the same as [ref].
  final String id;

  /// Booking reference shown to the customer, for example OL-KTM-2864.
  final String ref;
  final String locationId;
  final String locationName;
  final String compartmentId;
  final SizeKind size;
  final DateTime start;

  /// Not final: extending a booking moves the end time.
  DateTime end;
  final String customerId;
  final String customerName;
  BookingStatus status;

  /// Staff confirmed that the customer arrived.
  bool verified;

  /// Staff recorded the cash payment.
  bool cashPaid;
  final List<LogEntry> log;

  // Values calculated from the booking times and the compartment size.
  int get hours => (end.difference(start).inMinutes / 60).round();
  int get total => hours * size.rate;
  String get lockerLabel => '$compartmentId · ${size.label}';

  /// Builds a booking from a Firestore document.
  factory Booking.fromMap(String id, Map<String, dynamic> d) {
    final raw = d['log'];
    return Booking(
      id: id,
      ref: (d['ref'] as String?) ?? id,
      locationId: d['locationId'] as String,
      locationName: (d['locationName'] as String?) ?? 'Locker point',
      compartmentId: d['compartmentId'] as String,
      size: SizeKind.values.firstWhere((s) => s.name == d['size'], orElse: () => SizeKind.small),
      start: _dt(d['start']),
      end: _dt(d['end']),
      customerId: (d['customerId'] as String?) ?? '',
      customerName: (d['customerName'] as String?) ?? 'Customer',
      status: BookingStatus.values
          .firstWhere((s) => s.name == d['status'], orElse: () => BookingStatus.reserved),
      verified: d['verified'] == true,
      cashPaid: d['cashPaid'] == true,
      log: raw is List
          ? [
              for (final e in raw)
                if (e is Map) LogEntry.fromMap(Map<String, dynamic>.from(e)),
            ]
          : [],
    );
  }
}