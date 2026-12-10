// Handles sign-in, registration and roles with Firebase Authentication.
// The role (customer, staff or admin) is stored in Firestore under users/{uid}.

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'package:lockerfy/models/app_user.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  AppUser? _profile;

  // True while a login or registration is running, so the auth listener ignores
  // the temporary sign-in state changes that happen during these operations.
  bool _busy = false;
  StreamSubscription<User?>? _sub;

  /// Staff and admin IDs are turned into this e-mail domain,
  /// for example STAFF-01 becomes staff-01@lockerfy.app.
  static const staffEmailDomain = 'lockerfy.app';

  // ---------- current session ----------
  String? get uid => _profile?.uid;
  String? get role => _profile?.role;

  /// The customer profile, or null for staff, admin and signed-out users.
  AppUser? get user => _profile?.role == 'customer' ? _profile : null;

  bool get isStaff => role == 'staff';
  bool get isAdmin => role == 'admin';
  bool get isSignedIn => user != null; // true for customers only
  bool get hasSession => _profile != null;

  String get displayName => isAdmin ? 'Admin' : (isStaff ? 'Staff' : (user?.name ?? 'Guest'));
  String get firstName => user == null ? '' : user!.name.split(' ').first;

  /// Call once at start-up. Restores the previous session, if any.
  Future<void> init() async {
    final first = await _auth.authStateChanges().first;
    if (first != null) {
      try {
        _profile = await _readProfile(first) ?? _fallback(first);
      } catch (_) {
        // For example when the phone is offline and nothing is cached.
        _profile = _fallback(first);
      }
    }
    // Later changes: if the account signs out elsewhere, clear the local session.
    _sub = _auth.authStateChanges().listen((u) {
      if (u == null && !_busy && _profile != null) {
        _profile = null;
        notifyListeners();
      }
    });
  }

  /// A basic customer profile used when the Firestore profile cannot be read.
  AppUser _fallback(User u) => AppUser(
        uid: u.uid,
        name: u.displayName ?? 'Customer',
        email: u.email ?? '',
        role: 'customer',
      );

  /// Reads users/{uid}. Returns null when the document does not exist.
  Future<AppUser?> _readProfile(User u) async {
    final snap = await _db.collection('users').doc(u.uid).get();
    final d = snap.data();
    if (d == null) return null;
    return AppUser(
      uid: u.uid,
      name: (d['name'] as String?) ?? u.displayName ?? 'Customer',
      email: (d['email'] as String?) ?? u.email ?? '',
      role: (d['role'] as String?) ?? 'customer',
    );
  }

  /// Saves the profile of a new customer. The security rules only allow the
  /// role 'customer' here, so nobody can make themselves staff or admin.
  Future<void> _createCustomerDoc(User u, String name) {
    return _db.collection('users').doc(u.uid).set({
      'name': name,
      'email': (u.email ?? '').toLowerCase(),
      'role': 'customer',
      'savedLocations': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  bool _isStaffEmail(String email) => email.toLowerCase().endsWith('@$staffEmailDomain');

  /// Turns a staff or admin ID into the e-mail that Firebase knows.
  String _idToEmail(String id) {
    final t = id.trim().toLowerCase();
    return RegExp(r'^[a-z0-9_-]{3,20}$').hasMatch(t) ? '$t@$staffEmailDomain' : 'invalid';
  }

  /// Converts a Firebase error code into a message that people can understand.
  String _authMessage(FirebaseAuthException e, {String? roleLabel}) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-email':
        return roleLabel != null
            ? 'Incorrect $roleLabel ID or password.'
            : 'Incorrect email or password. Please try again.';
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'weak-password':
        return 'Choose a stronger password.';
      case 'network-request-failed':
        return 'No internet connection. Please try again.';
      case 'too-many-requests':
        return 'Too many attempts. Wait a few minutes and try again.';
      case 'user-disabled':
        return 'This account has been disabled.';
      default:
        return 'Something went wrong (${e.code}). Please try again.';
    }
  }

  /// Signs in and checks that the account has the expected role.
  /// Returns an error message, or null on success.
  Future<String?> _signIn(String email, String password,
      {required String expect, String? roleLabel}) async {
    if (_busy) return 'Please wait a moment.';
    _busy = true;
    try {
      final cred = await _auth.signInWithEmailAndPassword(email: email, password: password);
      final u = cred.user!;
      var p = await _readProfile(u);
      if (p == null && !_isStaffEmail(email)) {
        // A customer whose profile was never saved: create it now.
        await _createCustomerDoc(u, u.displayName ?? 'Customer');
        p = await _readProfile(u);
      }
      if (p == null) {
        await _auth.signOut();
        return 'This account is not set up yet. Ask the admin to finish its setup.';
      }
      if (p.role != expect) {
        // Right password but wrong login button, for example staff using customer login.
        await _auth.signOut();
        return expect == 'customer'
            ? 'This is a staff or admin account. Use the Staff login or Admin login button.'
            : 'Incorrect $roleLabel ID or password.';
      }
      _profile = p;
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return _authMessage(e, roleLabel: roleLabel);
    } on FirebaseException {
      try {
        await _auth.signOut();
      } catch (_) {}
      return 'Could not load your profile. Check your connection and try again.';
    } catch (_) {
      return 'Something went wrong. Please try again.';
    } finally {
      _busy = false;
    }
  }

  // ---------- public sign-in methods ----------
  Future<String?> login(String email, String password) =>
      _signIn(email.trim(), password, expect: 'customer');

  Future<String?> loginStaff(String id, String password) =>
      _signIn(_idToEmail(id), password, expect: 'staff', roleLabel: 'staff');

  Future<String?> loginAdmin(String id, String password) =>
      _signIn(_idToEmail(id), password, expect: 'admin', roleLabel: 'admin');

  /// Creates a customer account. Returns an error message, or null on success.
  Future<String?> register(String name, String email, String password) async {
    final e = email.trim().toLowerCase();
    // The staff domain is reserved for accounts that the admin creates by hand.
    if (_isStaffEmail(e)) return 'Please use your personal email address.';
    if (_busy) return 'Please wait a moment.';
    _busy = true;
    User? created;
    try {
      final cred = await _auth.createUserWithEmailAndPassword(email: e, password: password);
      created = cred.user!;
      await created.updateDisplayName(name.trim());
      await _createCustomerDoc(created, name.trim());
      _profile = AppUser(uid: created.uid, name: name.trim(), email: e, role: 'customer');
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (ex) {
      return _authMessage(ex);
    } on FirebaseException {
      // The profile could not be saved: remove the half-made account so they can try again.
      try {
        await created?.delete();
      } catch (_) {}
      return 'Could not save your profile. Check your connection and try again.';
    } catch (_) {
      return 'Something went wrong. Please try again.';
    } finally {
      _busy = false;
    }
  }

  /// Sends Firebase's password-reset e-mail. Returns an error message, or null.
  Future<String?> sendResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') return null; // do not reveal which e-mails exist
      return _authMessage(e);
    } catch (_) {
      return 'Could not send the email. Check your connection and try again.';
    }
  }

  Future<void> logout() async {
    _profile = null;
    notifyListeners(); // providers stop listening before the account signs out
    try {
      await _auth.signOut();
    } catch (_) {}
  }

  /// Deletes the signed-in customer's account. [cleanup] runs after the password is checked.
  /// Returns an error message, or null on success.
  Future<String?> deleteAccount(String password, Future<void> Function() cleanup) async {
    final u = _auth.currentUser;
    if (u == null || u.email == null) return 'You are not signed in.';
    try {
      // Firebase requires a fresh sign-in before an account can be deleted.
      await u.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: u.email!, password: password),
      );
      await cleanup();
      await _db.collection('users').doc(u.uid).delete();
      _profile = null;
      notifyListeners();
      await u.delete();
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'invalid-credential' || e.code == 'wrong-password') return 'Incorrect password.';
      return _authMessage(e);
    } on FirebaseException {
      return 'Could not delete the account. Check your connection and try again.';
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}