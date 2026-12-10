// Saves and loads customer feedback and issue reports (Firestore).

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'package:lockerfy/models/feedback_entry.dart';

class FeedbackProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String? _uid;
  String? _role;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _fbSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _issueSub;
  List<FeedbackEntry> _entries = [];
  List<IssueReport> _issues = [];

  List<FeedbackEntry> get entries => List.unmodifiable(_entries);
  List<IssueReport> get issues => List.unmodifiable(_issues);

  /// Customers see their own feedback. The admin sees everyone's. Staff see none.
  void bindAuth(String? uid, String? role) {
    if (uid == _uid && role == _role) return;
    _uid = uid;
    _role = role;
    _fbSub?.cancel();
    _issueSub?.cancel();
    _fbSub = null;
    _issueSub = null;
    _entries = [];
    _issues = [];
    if (uid != null && (role == 'customer' || role == 'admin')) {
      // The admin reads a whole collection; a customer only reads documents with their uid.
      Query<Map<String, dynamic>> scope(String name) {
        final col = _db.collection(name);
        return role == 'admin' ? col : col.where('uid', isEqualTo: uid);
      }

      _fbSub = scope('feedback').snapshots().listen((snap) {
        _entries = [for (final d in snap.docs) FeedbackEntry.fromMap(d.id, d.data())]
          ..sort((a, b) => b.at.compareTo(a.at)); // newest first
        notifyListeners();
      }, onError: (Object _) {});

      _issueSub = scope('issues').snapshots().listen((snap) {
        _issues = [for (final d in snap.docs) IssueReport.fromMap(d.data())]
          ..sort((a, b) => b.at.compareTo(a.at));
        notifyListeners();
      }, onError: (Object _) {});
    }
    notifyListeners();
  }

  /// Saves a rating and comment. Errors are only logged, so the screen never freezes
  /// (Firestore also keeps writes made offline and sends them later).
  Future<void> add(int rating, String comment) async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await _db.collection('feedback').add({
        'uid': uid,
        'rating': rating,
        'comment': comment.trim(),
        'at': Timestamp.now(),
      });
    } catch (e) {
      debugPrint('Could not save feedback: $e');
    }
  }

  Future<void> remove(String id) async {
    try {
      await _db.collection('feedback').doc(id).delete();
    } catch (e) {
      debugPrint('Could not delete feedback: $e');
    }
  }

  Future<void> addIssue(String category, String details, String ref) async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await _db.collection('issues').add({
        'uid': uid,
        'category': category,
        'details': details.trim(),
        'ref': ref.trim(),
        'at': Timestamp.now(),
      });
    } catch (e) {
      debugPrint('Could not save the report: $e');
    }
  }

  @override
  void dispose() {
    _fbSub?.cancel();
    _issueSub?.cancel();
    super.dispose();
  }
}