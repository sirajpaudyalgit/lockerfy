import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:lockerfy/models/locker_location.dart';

enum BookingStatus { reserved, active, completed, cancelled }

DateTime _dt(Object? v) => v is Timestamp ? v.toDate() : DateTime.now();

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

  final String id;
  final String ref;
  final String locationId;
  final String locationName;
  final String compartmentId;
  final SizeKind size;
  final DateTime start;
  DateTime end;
  final String customerId;
  final String customerName;
  BookingStatus status;
  bool verified;
  bool cashPaid;
  final List<LogEntry> log;

  int get hours => (end.difference(start).inMinutes / 60).round();
  int get total => hours * size.rate;
  String get lockerLabel => '$compartmentId · ${size.label}';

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