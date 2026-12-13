import 'package:cloud_firestore/cloud_firestore.dart';

class AdminClaim {
  const AdminClaim({
    required this.id,
    required this.itemId,
    required this.itemTitle,
    required this.claimantId,
    required this.claimantName,
    required this.claimantEmail,
    required this.ownershipDetails,
    required this.status,
    this.submittedAt,
  });

  final String id;
  final String itemId;
  final String itemTitle;
  final String claimantId;
  final String claimantName;
  final String claimantEmail;
  final String ownershipDetails;
  final String status;
  final DateTime? submittedAt;

  factory AdminClaim.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? const <String, dynamic>{};
    final submittedAt = data['submittedAt'];
    return AdminClaim(
      id: document.id,
      itemId: _string(data['itemId']),
      itemTitle: _string(data['itemTitle'], fallback: 'Untitled item'),
      claimantId: _string(data['claimantId']),
      claimantName: _string(data['claimantName'], fallback: 'Unknown user'),
      claimantEmail: _string(data['claimantEmail']),
      ownershipDetails: _string(data['ownershipDetails']),
      status: _string(data['status'], fallback: 'Pending'),
      submittedAt: submittedAt is Timestamp
          ? submittedAt.toDate()
          : submittedAt is DateTime
          ? submittedAt
          : null,
    );
  }

  static String _string(Object? value, {String fallback = ''}) =>
      value is String && value.trim().isNotEmpty ? value.trim() : fallback;
}
