// Data models for locker points and their compartments.

// Compartment rows: A is small, B is medium, C is large.
const _rowLetters = 'ABC';

/// Compartment sizes with their hourly price in NPR.
enum SizeKind {
  small('Small', 'phone, wallet', 40),
  medium('Medium', 'backpack, laptop', 60),
  large('Large', 'suitcase, travel bag', 80);

  const SizeKind(this.label, this.examples, this.rate);
  final String label;
  final String examples;
  final int rate;
}

enum CompartmentStatus { free, booked, out }

/// Converts a layout letter (F, B or O) into a status.
CompartmentStatus _parseChar(String c) {
  switch (c) {
    case 'F':
      return CompartmentStatus.free;
    case 'B':
      return CompartmentStatus.booked;
    default:
      return CompartmentStatus.out;
  }
}

String _statusChar(CompartmentStatus s) {
  switch (s) {
    case CompartmentStatus.free:
      return 'F';
    case CompartmentStatus.booked:
      return 'B';
    case CompartmentStatus.out:
      return 'O';
  }
}

/// One locker compartment, for example A01 (small) or C04 (large).
class Compartment {
  Compartment({required this.id, required this.size, required this.status});
  final String id;
  final SizeKind size;
  CompartmentStatus status;
}

/// A locker point such as "Thamel Storage Point" with 12 compartments.
class LockerLocation {
  LockerLocation({
    required this.id,
    required this.name,
    required this.address,
    required this.distanceKm,
    required this.openHour,
    required this.closeHour,
    required this.lat,
    required this.lng,
    String layout = 'OOOOOOOOOOOO',
  }) : compartments = _build(layout);

  final String id;
  String name;
  String address;
  double distanceKm;
  int openHour;
  int closeHour;
  double lat;
  double lng;
  final List<Compartment> compartments;

  /// A01 .. C04 (row A small, row B medium, row C large).
  static final List<String> compartmentIds = [
    for (var i = 0; i < 12; i++) '${_rowLetters[i ~/ 4]}0${i % 4 + 1}',
  ];

  /// The size of a compartment follows from its row letter.
  static SizeKind sizeForId(String id) {
    final i = _rowLetters.indexOf(id[0]);
    return SizeKind.values[i < 0 ? 0 : i];
  }

  /// Creates the 12 compartments from a layout string such as "FBFOFBBFOFFB".
  static List<Compartment> _build(String layout) {
    final list = <Compartment>[];
    for (var i = 0; i < 12; i++) {
      list.add(Compartment(
        id: compartmentIds[i],
        size: SizeKind.values[i ~/ 4],
        status: _parseChar(i < layout.length ? layout[i] : 'O'),
      ));
    }
    return list;
  }

  /// Twelve letters (F free, B booked, O out) describing every compartment.
  String get layout => compartments.map((c) => _statusChar(c.status)).join();

  /// Updates the compartments from live data. Missing ones stay out of service.
  void applyStatuses(Map<String, CompartmentStatus> statuses) {
    for (final c in compartments) {
      c.status = statuses[c.id] ?? CompartmentStatus.out;
    }
  }

  /// Copies changed fields from a Firestore document into this object.
  void updateFromMap(Map<String, dynamic> d) {
    name = (d['name'] as String?) ?? name;
    address = (d['address'] as String?) ?? address;
    distanceKm = (d['distanceKm'] as num?)?.toDouble() ?? distanceKm;
    openHour = (d['openHour'] as num?)?.toInt() ?? openHour;
    closeHour = (d['closeHour'] as num?)?.toInt() ?? closeHour;
    lat = (d['lat'] as num?)?.toDouble() ?? lat;
    lng = (d['lng'] as num?)?.toDouble() ?? lng;
  }

  factory LockerLocation.fromMap(String id, Map<String, dynamic> d) {
    // Start with safe defaults, then fill in what the document contains.
    final loc = LockerLocation(
      id: id,
      name: 'Locker point',
      address: '',
      distanceKm: 0,
      openHour: 7,
      closeHour: 22,
      lat: 0,
      lng: 0,
    );
    loc.updateFromMap(d);
    return loc;
  }

  /// Fields stored in the Firestore document (compartments are stored separately).
  Map<String, dynamic> toMap() => {
        'name': name,
        'address': address,
        'distanceKm': distanceKm,
        'openHour': openHour,
        'closeHour': closeHour,
        'lat': lat,
        'lng': lng,
      };

  /// Number of free compartments, optionally for one size only.
  int freeCount([SizeKind? size]) => compartments
      .where((c) => c.status == CompartmentStatus.free && (size == null || c.size == size))
      .length;

  int get bookedCount => compartments.where((c) => c.status == CompartmentStatus.booked).length;
  int get outCount => compartments.where((c) => c.status == CompartmentStatus.out).length;

  int get minRate => SizeKind.small.rate;
  bool isOpenAt(DateTime t) => t.hour >= openHour && t.hour < closeHour;
  String get openLabel => '${openHour.toString().padLeft(2, '0')}:00';
  String get closeLabel => '${closeHour.toString().padLeft(2, '0')}:00';
  String get openLine => 'Open until $closeLabel';
  String get distanceLabel => '${distanceKm.toStringAsFixed(1)} km';
  String get coordinates => '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';

  Compartment? compartment(String id) {
    for (final c in compartments) {
      if (c.id == id) return c;
    }
    return null;
  }
}

/// Demo locker points loaded by the admin ("Load demo locker points").
/// Booked compartments (B) are saved as free because no bookings exist yet.
List<LockerLocation> seedLocations() => [
      LockerLocation(
        id: 'thamel',
        name: 'Thamel Storage Point',
        address: 'Chhetrapati Marg, Thamel',
        distanceKm: 0.8,
        openHour: 7,
        closeHour: 22,
        lat: 27.7154,
        lng: 85.3123,
        layout: 'FBFOFBBFOFFB',
      ),
      LockerLocation(
        id: 'baneshwor',
        name: 'New Baneshwor Locker Hub',
        address: 'Mid Baneshwor Road, New Baneshwor',
        distanceKm: 2.4,
        openHour: 7,
        closeHour: 20,
        lat: 27.6915,
        lng: 85.3420,
        layout: 'BFBOFBFOBFBB',
      ),
      LockerLocation(
        id: 'mall',
        name: 'Kathmandu Mall Locker Zone',
        address: 'Sundhara, Kathmandu',
        distanceKm: 3.1,
        openHour: 8,
        closeHour: 21,
        lat: 27.7006,
        lng: 85.3136,
        layout: 'FFBFFFOFFFFO',
      ),
    ];