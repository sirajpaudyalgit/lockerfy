// Loads locker points and compartments from Firestore in real time
// and contains the admin actions that change them.

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'package:lockerfy/models/locker_location.dart';

typedef _Json = Map<String, dynamic>;

class LockerProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String? _uid;
  String? _role;
  StreamSubscription<QuerySnapshot<_Json>>? _locSub;
  StreamSubscription<QuerySnapshot<_Json>>? _compSub;
  StreamSubscription<DocumentSnapshot<_Json>>? _userSub;

  // Raw data from the two live streams, merged by _rebuild().
  final Map<String, _Json> _locDocs = {};
  final Map<String, Map<String, CompartmentStatus>> _comp = {};
  final Map<String, LockerLocation> _byId = {};
  List<LockerLocation> _locations = [];
  Set<String> _saved = {};
  bool _gotLocs = false;
  bool _gotComps = false;
  bool _loading = false;
  String? _error;

  List<LockerLocation> get locations => List.unmodifiable(_locations);
  bool get loading => _loading;
  String? get error => _error;

  // ---------- connecting to Firestore ----------

  /// Called by main.dart when the signed-in person changes.
  void bindAuth(String? uid, String? role) {
    if (uid == _uid && role == _role) return; // nothing changed
    _uid = uid;
    _role = role;
    _restart();
  }

  void _stop() {
    _locSub?.cancel();
    _compSub?.cancel();
    _userSub?.cancel();
    _locSub = null;
    _compSub = null;
    _userSub = null;
  }

  /// Clears old data and starts the live streams again.
  void _restart() {
    _stop();
    _locDocs.clear();
    _comp.clear();
    _byId.clear();
    _locations = [];
    _saved = {};
    _gotLocs = false;
    _gotComps = false;
    _error = null;
    if (_uid == null) {
      _loading = false;
      notifyListeners();
      return;
    }
    _loading = true;
    notifyListeners();

    // Stream 1: locker points.
    _locSub = _db.collection('locations').snapshots().listen((snap) {
      _locDocs
        ..clear()
        ..addAll({for (final d in snap.docs) d.id: d.data()});
      _gotLocs = true;
      _rebuild();
    }, onError: _onError);

    // Stream 2: all compartments of all locker points in one query.
    _compSub = _db.collectionGroup('compartments').snapshots().listen((snap) {
      _comp.clear();
      for (final d in snap.docs) {
        final data = d.data();
        final locId = data['locationId'];
        if (locId is! String) continue;
        (_comp[locId] ??= {})[d.id] = _parseStatus(data['status']);
      }
      _gotComps = true;
      _rebuild();
    }, onError: _onError);

    // Stream 3 (customers only): the list of saved locations.
    if (_role == 'customer') {
      _userSub = _db.collection('users').doc(_uid).snapshots().listen((snap) {
        final list = snap.data()?['savedLocations'];
        _saved = list is List ? list.whereType<String>().toSet() : <String>{};
        notifyListeners();
      }, onError: (Object _) {});
    }
  }

  void _onError(Object error) {
    _error = 'Could not load locker points. Check your connection.';
    _loading = false;
    notifyListeners();
  }

  static CompartmentStatus _parseStatus(Object? v) {
    switch (v) {
      case 'free':
        return CompartmentStatus.free;
      case 'booked':
        return CompartmentStatus.booked;
      default:
        return CompartmentStatus.out;
    }
  }

  /// Merges locations and compartments. Existing objects are updated in place so
  /// screens (and a booking in progress) always see live data.
  void _rebuild() {
    if (!(_gotLocs && _gotComps)) return; // wait until both streams delivered data
    _byId.removeWhere((id, _) => !_locDocs.containsKey(id)); // drop deleted locker points
    for (final e in _locDocs.entries) {
      final statuses = _comp[e.key] ?? const <String, CompartmentStatus>{};
      final existing = _byId[e.key];
      if (existing == null) {
        _byId[e.key] = LockerLocation.fromMap(e.key, e.value)..applyStatuses(statuses);
      } else {
        existing
          ..updateFromMap(e.value)
          ..applyStatuses(statuses);
      }
    }
    _locations = _byId.values.toList()..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    _loading = false;
    _error = null;
    notifyListeners();
  }

  /// Called when a screen opens. Only retries after an error.
  Future<void> load() async {
    if (_error != null) _restart();
  }

  /// Used by the "Try again" buttons.
  Future<void> resetData() async => _restart();

  LockerLocation? byId(String id) => _byId[id];

  // ---------- admin: manage locker points ----------

  /// Two locker points may not share a name (case ignored).
  bool _nameTaken(String name, String? exceptId) {
    final n = name.trim().toLowerCase();
    return _locations.any((l) => l.id != exceptId && l.name.toLowerCase() == n);
  }

  /// Turns an exception into a short message for the screen.
  static String _fail(Object e) {
    if (e is FirebaseException && e.code == 'permission-denied') {
      return 'You do not have permission to do that.';
    }
    return 'Could not save. Check your connection and try again.';
  }

  /// Writes a locker point and its 12 compartments in one batch (all or nothing).
  Future<void> _create(DocumentReference<_Json> ref, _Json data, String layout) async {
    final batch = _db.batch();
    batch.set(ref, {...data, 'createdAt': FieldValue.serverTimestamp()});
    final ids = LockerLocation.compartmentIds;
    for (var i = 0; i < ids.length; i++) {
      batch.set(ref.collection('compartments').doc(ids[i]), {
        'locationId': ref.id,
        'size': LockerLocation.sizeForId(ids[i]).name,
        'status': layout[i] == 'O' ? 'out' : 'free',
        'bookingId': null,
      });
    }
    await batch.commit();
  }

  /// Returns an error message, or null when the locker point was added.
  Future<String?> addLocation({
    required String name,
    required String address,
    required double distanceKm,
    required int openHour,
    required int closeHour,
    required double lat,
    required double lng,
  }) async {
    if (_nameTaken(name, null)) return 'A locker point with this name already exists.';
    try {
      await _create(
        _db.collection('locations').doc(),
        {
          'name': name.trim(),
          'address': address.trim(),
          'distanceKm': distanceKm,
          'openHour': openHour,
          'closeHour': closeHour,
          'lat': lat,
          'lng': lng,
        },
        'FFFFFFFFFFFF', // a new locker point starts with 12 free compartments
      );
      return null;
    } catch (e) {
      return _fail(e);
    }
  }

  /// Returns an error message, or null when the locker point was updated.
  Future<String?> updateLocation(
    String id, {
    required String name,
    required String address,
    required double distanceKm,
    required int openHour,
    required int closeHour,
    required double lat,
    required double lng,
  }) async {
    if (_byId[id] == null) return 'Locker point not found.';
    if (_nameTaken(name, id)) return 'A locker point with this name already exists.';
    try {
      await _db.collection('locations').doc(id).update({
        'name': name.trim(),
        'address': address.trim(),
        'distanceKm': distanceKm,
        'openHour': openHour,
        'closeHour': closeHour,
        'lat': lat,
        'lng': lng,
      });
      return null;
    } catch (e) {
      return _fail(e);
    }
  }

  /// Deletes a locker point and its compartments. Returns an error message, or null.
  Future<String?> deleteLocation(String id) async {
    try {
      final ref = _db.collection('locations').doc(id);
      final batch = _db.batch();
      for (final cid in LockerLocation.compartmentIds) {
        batch.delete(ref.collection('compartments').doc(cid));
      }
      batch.delete(ref);
      await batch.commit();
      return null;
    } catch (e) {
      return _fail(e);
    }
  }

  /// Switches a compartment between free and out of service.
  Future<String?> toggleOutOfService(String locationId, String compartmentId) async {
    final c = _byId[locationId]?.compartment(compartmentId);
    if (c == null) return 'Compartment not found.';
    if (c.status == CompartmentStatus.booked) {
      return '${c.id} is booked right now. You can change it after the booking ends.';
    }
    final next = c.status == CompartmentStatus.out ? 'free' : 'out';
    try {
      await _db
          .collection('locations')
          .doc(locationId)
          .collection('compartments')
          .doc(compartmentId)
          .update({'status': next});
      return null;
    } catch (e) {
      return _fail(e);
    }
  }

  /// Adds the three demo locker points. Only works while there are none.
  Future<String?> seedDemo() async {
    if (_byId.isNotEmpty) return 'Locker points already exist.';
    try {
      for (final l in seedLocations()) {
        await _create(_db.collection('locations').doc(l.id), l.toMap(), l.layout);
      }
      return null;
    } catch (e) {
      return _fail(e);
    }
  }

  // ---------- saved locations ----------
  bool isSaved(String id) => _saved.contains(id);

  List<LockerLocation> get savedLocations =>
      _locations.where((l) => _saved.contains(l.id)).toList();

  /// Saves or removes a location. Returns true when it is now saved.
  /// The screen updates at once; the cloud update runs in the background.
  bool toggleSaved(String id) {
    final nowSaved = !_saved.contains(id);
    if (nowSaved) {
      _saved.add(id);
    } else {
      _saved.remove(id);
    }
    notifyListeners();
    final uid = _uid;
    if (uid != null && _role == 'customer') {
      _db.collection('users').doc(uid).update({
        'savedLocations': nowSaved ? FieldValue.arrayUnion([id]) : FieldValue.arrayRemove([id]),
      }).catchError((Object _) {});
    }
    return nowSaved;
  }

  // ---------- search ----------

  /// Filters the locker points. [byDistance] true sorts nearest first; false sorts A to Z.
  List<LockerLocation> search({
    String query = '',
    bool openNow = false,
    bool largeBags = false,
    bool byDistance = true,
    SizeKind? size,
  }) {
    final q = query.trim().toLowerCase();
    final now = DateTime.now();
    final result = _locations.where((l) {
      if (q.isNotEmpty && !(l.name.toLowerCase().contains(q) || l.address.toLowerCase().contains(q))) {
        return false;
      }
      if (openNow && !l.isOpenAt(now)) return false;
      if (largeBags && l.freeCount(SizeKind.large) == 0) return false;
      if (size != null && l.freeCount(size) == 0) return false;
      return true;
    }).toList();
    if (byDistance) {
      result.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    } else {
      result.sort((a, b) => a.name.compareTo(b.name));
    }
    return result;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }
}