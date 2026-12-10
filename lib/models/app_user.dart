/// A signed-in person. The profile is stored in Firestore under users/{uid}.
class AppUser {
  const AppUser({required this.uid, required this.name, required this.email, required this.role});

  /// Firebase Authentication user id.
  final String uid;
  final String name;
  final String email;

  /// One of 'customer', 'staff' or 'admin'.
  final String role;

  /// Text shown under the name on the profile screen.
  String get contact => email;
}