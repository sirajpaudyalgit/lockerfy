class AppUser {
  const AppUser({required this.uid, required this.name, required this.email, required this.role});

  final String uid;
  final String name;
  final String email;

  /// 'customer', 'staff' or 'admin'
  final String role;

  String get contact => email;
}