enum ItemType { lost, found }

class ItemModel {
  final String id;
  final String title;
  final String description;
  final String category; // Pets, Electronics, Keys, Wallets, Bags, Other
  final ItemType type;
  final String? imageUrl;
  final String locationName; // Snapped to nearest intersection/landmark
  final double latitude;
  final double longitude;
  final double distanceMiles;
  final DateTime reportedAt;
  final String userId;
  final String userName;
  final bool isResolved;
  final String approvalStatus;
  final DateTime? dateLost;
  final String additionalDetails;
  final String? adminRemarks;
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final DateTime? updatedAt;

  const ItemModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.type,
    this.imageUrl,
    required this.locationName,
    required this.latitude,
    required this.longitude,
    this.distanceMiles = 0.4,
    required this.reportedAt,
    required this.userId,
    this.userName = 'Community Member',
    this.isResolved = false,
    this.approvalStatus = 'pending',
    this.dateLost,
    this.additionalDetails = '',
    this.adminRemarks,
    this.reviewedBy,
    this.reviewedAt,
    this.updatedAt,
  });

  String get approvalStatusLabel => switch (approvalStatus) {
    'pending' => 'Pending Verification',
    'under_review' => 'Under Review',
    'approved' => 'Approved',
    'rejected' => 'Rejected',
    'needs_revision' => 'Needs Revision',
    'removed' => 'Removed',
    _ => approvalStatus,
  };

  bool get needsRevision => approvalStatus == 'needs_revision';

  factory ItemModel.fromJson(Map<String, dynamic> json) {
    final rawType = json['type'] as String?;
    final type = rawType != null
        ? (rawType == 'lost' ? ItemType.lost : ItemType.found)
        : ((json['is_lost'] as bool? ?? true) ? ItemType.lost : ItemType.found);

    return ItemModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Untitled Item',
      description: json['description'] as String? ?? '',
      category: json['category'] as String? ?? 'Other',
      type: type,
      imageUrl: json['imageUrl'] as String? ?? json['image_url'] as String?,
      locationName:
          json['locationName'] as String? ??
          json['location_name'] as String? ??
          json['location'] as String? ??
          'Campus',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      distanceMiles:
          (json['distanceMiles'] as num?)?.toDouble() ??
          (json['distance_miles'] as num?)?.toDouble() ??
          0.5,
      reportedAt: _parseDateTime(
        json['reportedAt'] ?? json['reported_at'] ?? json['created_at'],
      ),
      userId: json['userId'] as String? ?? json['user_id'] as String? ?? '',
      userName:
          json['userName'] as String? ??
          json['user_name'] as String? ??
          json['full_name'] as String? ??
          'Community Member',
      isResolved:
          json['isResolved'] as bool? ??
          json['is_resolved'] as bool? ??
          (json['status'] == 'resolved'),
      approvalStatus:
          json['approvalStatus'] as String? ??
          json['approval_status'] as String? ??
          'pending',
      dateLost: _parseNullableDateTime(json['dateLost'] ?? json['date_lost']),
      additionalDetails:
          json['additionalDetails'] as String? ??
          json['additional_details'] as String? ??
          '',
      adminRemarks:
          json['adminRemarks'] as String? ??
          json['admin_remarks'] as String? ??
          json['moderation_reason'] as String?,
      reviewedBy:
          json['reviewedBy'] as String? ??
          json['reviewed_by'] as String? ??
          json['moderated_by'] as String?,
      reviewedAt: _parseNullableDateTime(
        json['reviewedAt'] ?? json['reviewed_at'] ?? json['moderated_at'],
      ),
      updatedAt: _parseNullableDateTime(
        json['updatedAt'] ?? json['updated_at'],
      ),
    );
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }

  static DateTime? _parseNullableDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'type': type == ItemType.lost ? 'lost' : 'found',
      'imageUrl': imageUrl,
      'locationName': locationName,
      'latitude': latitude,
      'longitude': longitude,
      'distanceMiles': distanceMiles,
      'reportedAt': reportedAt.toIso8601String(),
      'userId': userId,
      'userName': userName,
      'isResolved': isResolved,
      'approvalStatus': approvalStatus,
      'dateLost': dateLost?.toIso8601String(),
      'additionalDetails': additionalDetails,
      'adminRemarks': adminRemarks,
      'reviewedBy': reviewedBy,
      'reviewedAt': reviewedAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }
}
