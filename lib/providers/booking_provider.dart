// Reservation flow and booking actions, backed by Firestore.
// Customers see their own bookings; staff and admin see all of them.

import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'package:lockerfy/models/booking.dart';
import 'package:lockerfy/models/locker_location.dart';
import 'package:lockerfy/providers/locker_provider.dart';
import 'package:lockerfy/utils/format.dart';

/// Result of trying to reserve a compartment.
class ConfirmResult {
  const ConfirmResult._(this.booking, this.taken, this.error);
  const ConfirmResult.success(Booking b) : this._(b, false, null);
  const ConfirmResult.taken() : this._(null, true, null); // someone else booked it first
  const ConfirmResult.invalid() : this._(null, false, null);
  const ConfirmResult.failed(String message) : this._(null, false, message);
  final Booking? booking;
  final bool taken;
  final String? error;
}

/// Used inside transactions to stop with a readable message.
class _Fail implements Exception {
  const _Fail(this.message);
  final String message;
}

class BookingProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final Random _rand = Random();

  String? _uid;
  String? _role;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  final Map<String, Booking> _bookings = {};
  String? _error;

  // The reservation that the customer is currently preparing.
  // It stays on the phone until the customer confirms.
  LockerLocation? _draftLocation;
  Compartment? _draftCompartment;
  int _draftHours = 4;
  bool _customHours = false;
  DateTime _draftStart = DateTime.now();

  String? get error => _error;
  LockerLocation? get draftLocation => _draftLocation;
  Compartment? get draftCompartment => _draftCompartment;
  int get draftHours => _draftHours;
  bool get customHours => _customHours;
  DateTime get draftStart => _draftStart;
  DateTime get draftEnd => _draftStart.add(Duration(hours: _draftHours));
  int get draftTotal => _draftHours * (_draftCompartment?.size.rate ?? 0);

  // ---------- connecting to Firestore ----------

  /// Called by main.dart when the signed-in person changes.
  void bindAuth(String? uid, String? role) {
    if (uid == _uid && role == _role) return;
    _uid = uid;
    _role = role;
    _sub?.cancel();
    _sub = null;
    _bookings.clear();
    _error = null;
    if (uid == null) {
      _draftLocation = null;
      _draftCompartment = null;
      notifyListeners();
      return;
    }
    _listen();
  }

  void _listen() {
    final col = _db.collection('bookings');
    // Customers only ask for their own bookings. Staff and admin read all of them.
    final Query<Map<String, dynamic>> q =
        _role == 'customer' ? col.where('customerId', isEqualTo: _uid) : col;
    _sub = q.snapshots().listen((snap) {
      _bookings.clear();
      for (final d in snap.docs) {
        try {
          _bookings[d.id] = Booking.fromMap(d.id, d.data());
        } catch (_) {
          // Skip a damaged document instead of crashing the whole list.
        }
      }
      _error = null;
      notifyListeners();
    }, onError: (Object e) {
      _error = 'Your bookings could not be loaded. Check your connection.';
      notifyListeners();
    });
    notifyListeners();
  }

  /// Re-connects after an error ("Try again").
  void retry() {
    _sub?.cancel();
    _sub = null;
    _error = null;
    if (_uid != null) _listen();
  }

  /// Same as [retry]; kept because the Bookings screen uses this name.
  void reseed() => retry();

  // ---------- queries ----------
  Booking? byId(String id) => _bookings[id];

  Booking? byRef(String ref) {
    final r = ref.trim().toUpperCase();
    for (final b in _bookings.values) {
      if (b.ref.toUpperCase() == r) return b;
    }
    return null;
  }

  /// Bookings with one status. Open bookings are sorted soonest first,
  /// finished ones most recent first.
  List<Booking> withStatus(BookingStatus s) {
    final list = _bookings.values.where((b) => b.status == s).toList();
    if (s == BookingStatus.completed || s == BookingStatus.cancelled) {
      list.sort((a, b) => b.start.compareTo(a.start));
    } else {
      list.sort((a, b) => a.start.compareTo(b.start));
    }
    return list;
  }

  /// Every booking, newest first (staff desk and admin panel).
  List<Booking> get all {
    final list = _bookings.values.toList();
    list.sort((a, b) => b.start.compareTo(a.start));
    return list;
  }

  /// Reserved or active bookings at a location. These block deleting that locker point.
  int openCountAt(String locationId) => _bookings.values
      .where((b) =>
          b.locationId == locationId &&
          (b.status == BookingStatus.reserved || b.status == BookingStatus.active))
      .length;

  // ---------- draft flow (stays on the phone until confirmed) ----------

  /// The next full hour, used as the default start time.
  static DateTime nextHour() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day, n.hour + 1);
  }

  /// Starts a new reservation. No compartment is pre-selected.
  void startDraft(LockerLocation loc) {
    _draftLocation = loc;
    _draftCompartment = null;
    _draftHours = 4;
    _customHours = false;
    _draftStart = nextHour();
    notifyListeners();
  }

  void selectCompartment(Compartment c) {
    _draftCompartment = c;
    notifyListeners();
  }

  /// Sets the duration. Values are limited to 1 to 24 hours.
  void setHours(int h, {bool custom = false}) {
    _draftHours = h.clamp(1, 24);
    _customHours = custom;
    notifyListeners();
  }

  void setStart(DateTime d) {
    _draftStart = d;
    notifyListeners();
  }

  /// Creates a booking reference such as OL-KTM-2864.
  String _newRef() {
    String r;
    do {
      r = 'OL-KTM-${1000 + _rand.nextInt(9000)}';
    } while (_bookings.containsKey(r));
    return r;
  }

  static String _message(FirebaseException e) {
    if (e.code == 'permission-denied') return 'You do not have permission to do that.';
    return 'Could not reach the server. Check your connection and try again.';
  }

  static Map<String, dynamic> _logMap(String text) => {'at': Timestamp.now(), 'text': text};

  DocumentReference<Map<String, dynamic>> _bookingRef(String id) => _db.collection('bookings').doc(id);

  DocumentReference<Map<String, dynamic>> _compRef(String locationId, String compartmentId) =>
      _db.collection('locations').doc(locationId).collection('compartments').doc(compartmentId);

  // ---------- reserve ----------

  /// Reserves the chosen compartment. The compartment check and the booking are one
  /// all-or-nothing transaction, so two people can never get the same locker.
  Future<ConfirmResult> confirm(LockerProvider lockers, String customerName) async {
    final loc = _draftLocation;
    final comp = _draftCompartment;
    final uid = _uid;
    if (loc == null || comp == null || uid == null) return const ConfirmResult.invalid();
    // Quick local check using the live data before contacting the server.
    if (comp.status != CompartmentStatus.free) return const ConfirmResult.taken();

    final start = _draftStart;
    final end = draftEnd;
    final shortCustomer = shortName(customerName);

    // Try a few times in case a randomly chosen reference already exists.
    for (var attempt = 0; attempt < 6; attempt++) {
      final ref = _newRef();
      final now = DateTime.now();
      final bookingRef = _bookingRef(ref);
      final compRef = _compRef(loc.id, comp.id);
      try {
        await _db.runTransaction<void>((tx) async {
          // All reads must happen before the writes in a transaction.
          final compSnap = await tx.get(compRef);
          final existing = await tx.get(bookingRef);
          if (existing.exists) throw const _Fail('ref');
          if (compSnap.data()?['status'] != 'free') throw const _Fail('taken');
          tx.update(compRef, {'status': 'booked', 'bookingId': ref});
          tx.set(bookingRef, {
            'ref': ref,
            'locationId': loc.id,
            'locationName': loc.name,
            'compartmentId': comp.id,
            'size': comp.size.name,
            'start': Timestamp.fromDate(start),
            'end': Timestamp.fromDate(end),
            'customerId': uid,
            'customerName': shortCustomer,
            'status': 'reserved',
            'verified': false,
            'cashPaid': false,
            'log': [
              {'at': Timestamp.fromDate(now), 'text': 'Reservation created'},
            ],
            'createdAt': FieldValue.serverTimestamp(),
          });
        });
        // Keep a local copy so the confirmation screen can show it immediately.
        final b = Booking(
          id: ref,
          ref: ref,
          locationId: loc.id,
          locationName: loc.name,
          compartmentId: comp.id,
          size: comp.size,
          start: start,
          end: end,
          customerId: uid,
          customerName: shortCustomer,
          log: [LogEntry(now, 'Reservation created')],
        );
        _bookings[b.id] = b;
        _draftLocation = null;
        _draftCompartment = null;
        notifyListeners();
        return ConfirmResult.success(b);
      } on _Fail catch (f) {
        if (f.message == 'taken') return const ConfirmResult.taken();
        // 'ref': that reference already exists, so loop and try a new one.
      } on FirebaseException catch (e) {
        return ConfirmResult.failed(_message(e));
      }
    }
    return const ConfirmResult.failed('Could not create a booking reference. Please try again.');
  }

  // ---------- booking actions ----------

  /// Cancels an upcoming booking and frees its compartment. Returns an error message, or null.
  Future<String?> cancel(String id, LockerProvider lockers) async {
    final b = byId(id);
    if (b == null) return 'Booking not found.';
    final bRef = _bookingRef(id);
    final cRef = _compRef(b.locationId, b.compartmentId);
    final who = _role == 'admin' ? 'Cancelled by admin' : 'Cancelled by customer';
    try {
      await _db.runTransaction<void>((tx) async {
        final snap = await tx.get(bRef);
        if (snap.data()?['status'] != 'reserved') {
          throw const _Fail('Only upcoming bookings can be cancelled.');
        }
        final cSnap = await tx.get(cRef);
        tx.update(bRef, {
          'status': 'cancelled',
          'log': FieldValue.arrayUnion([_logMap(who)]),
        });
        // Only free the compartment if it still belongs to this booking.
        if (cSnap.exists && cSnap.data()?['bookingId'] == id) {
          tx.update(cRef, {'status': 'free', 'bookingId': null});
        }
      });
      return null;
    } on _Fail catch (f) {
      return f.message;
    } on FirebaseException catch (e) {
      return _message(e);
    }
  }

  /// Cancels every upcoming booking (used before deleting an account).
  Future<void> cancelAllUpcoming(LockerProvider lockers) async {
    for (final b in withStatus(BookingStatus.reserved)) {
      await cancel(b.id, lockers);
    }
  }

  /// Returns an error message when the booking cannot be extended by 1 hour, or null if it can.
  String? canExtend(String id, LockerProvider lockers) {
    final b = byId(id);
    if (b == null) return 'Booking not found.';
    if (b.status != BookingStatus.reserved && b.status != BookingStatus.active) {
      return 'Only upcoming or active bookings can be extended.';
    }
    if (b.hours >= 24) return 'The maximum booking length is 24 hours.';
    final loc = lockers.byId(b.locationId);
    final newEnd = b.end.add(const Duration(hours: 1));
    if (loc != null) {
      // The new end time may not be after the closing time of the locker point.
      final closes = DateTime(b.end.year, b.end.month, b.end.day, loc.closeHour);
      if (newEnd.isAfter(closes)) return '${loc.name} closes at ${loc.closeLabel}.';
    }
    return null;
  }

  /// Returns an error message, or null when the booking was extended.
  Future<String?> extend(String id, LockerProvider lockers) async {
    final err = canExtend(id, lockers);
    if (err != null) return err;
    final b = byId(id)!;
    final newEnd = b.end.add(const Duration(hours: 1));
    try {
      await _bookingRef(id).update({
        'end': Timestamp.fromDate(newEnd),
        'log': FieldValue.arrayUnion([_logMap('Extended by 1 hour')]),
      });
      return null;
    } on FirebaseException catch (e) {
      return _message(e);
    }
  }

  /// Staff action: arrival verified and cash received in one step. The booking becomes active.
  Future<String?> arrivedAndPaid(String id) async {
    final b = byId(id);
    if (b == null) return 'Booking not found.';
    final bRef = _bookingRef(id);
    final total = b.total;
    try {
      await _db.runTransaction<void>((tx) async {
        final snap = await tx.get(bRef);
        if (snap.data()?['status'] != 'reserved') {
          throw const _Fail('This booking can no longer be updated.');
        }
        tx.update(bRef, {
          'status': 'active',
          'verified': true,
          'cashPaid': true,
          'log': FieldValue.arrayUnion([
            _logMap('Arrival verified by staff'),
            _logMap('Cash NPR $total received'),
          ]),
        });
      });
      return null;
    } on _Fail catch (f) {
      return f.message;
    } on FirebaseException catch (e) {
      return _message(e);
    }
  }

  /// Staff action: the bag was collected. The booking completes and the compartment frees up.
  Future<String?> markCollected(String id, LockerProvider lockers) async {
    final b = byId(id);
    if (b == null) return 'Booking not found.';
    final bRef = _bookingRef(id);
    final cRef = _compRef(b.locationId, b.compartmentId);
    try {
      await _db.runTransaction<void>((tx) async {
        final snap = await tx.get(bRef);
        if (snap.data()?['status'] != 'active') {
          throw const _Fail('Only active bookings can be completed.');
        }
        final cSnap = await tx.get(cRef);
        tx.update(bRef, {
          'status': 'completed',
          'log': FieldValue.arrayUnion([_logMap('Bag collected')]),
        });
        if (cSnap.exists && cSnap.data()?['bookingId'] == id) {
          tx.update(cRef, {'status': 'free', 'bookingId': null});
        }
      });
      return null;
    } on _Fail catch (f) {
      return f.message;
    } on FirebaseException catch (e) {
      return _message(e);
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}