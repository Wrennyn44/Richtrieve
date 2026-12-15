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

  factory AdminClaim.fromJson(Map<String, dynamic> data) {
    return AdminClaim(
      id: _string(data['id']),
      itemId: _string(data['item_id'] ?? data['itemId']),
      itemTitle: _string(
        data['item_title'] ?? data['itemTitle'],
        fallback: 'Untitled item',
      ),
      claimantId: _string(data['claimant_id'] ?? data['claimantId']),
      claimantName: _string(
        data['claimant_name'] ?? data['claimantName'],
        fallback: 'Unknown user',
      ),
      claimantEmail: _string(data['claimant_email'] ?? data['claimantEmail']),
      ownershipDetails: _string(
        data['ownership_details'] ?? data['ownershipDetails'],
      ),
      status: _string(data['status'], fallback: 'Pending'),
      submittedAt: _dateTime(data['submitted_at'] ?? data['submittedAt']),
    );
  }

  static DateTime? _dateTime(Object? value) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  static String _string(Object? value, {String fallback = ''}) =>
      value is String && value.trim().isNotEmpty ? value.trim() : fallback;
}
