// Data models for customer feedback and issue reports (stored in Firestore).

import 'package:cloud_firestore/cloud_firestore.dart';

DateTime _dt(Object? v) => v is Timestamp ? v.toDate() : DateTime.now();

/// A star rating with an optional comment.
class FeedbackEntry {
  const FeedbackEntry({required this.id, required this.rating, required this.comment, required this.at});
  final String id;
  final int rating; // 1 to 5
  final String comment;
  final DateTime at;

  factory FeedbackEntry.fromMap(String id, Map<String, dynamic> d) => FeedbackEntry(
        id: id,
        rating: (d['rating'] as num?)?.toInt() ?? 0,
        comment: (d['comment'] as String?) ?? '',
        at: _dt(d['at']),
      );
}

/// A problem reported from the Help screen.
class IssueReport {
  const IssueReport({required this.category, required this.details, required this.ref, required this.at});
  final String category;
  final String details;

  /// Optional booking reference.
  final String ref;
  final DateTime at;

  factory IssueReport.fromMap(Map<String, dynamic> d) => IssueReport(
        category: (d['category'] as String?) ?? 'Other',
        details: (d['details'] as String?) ?? '',
        ref: (d['ref'] as String?) ?? '',
        at: _dt(d['at']),
      );
}