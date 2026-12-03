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
  });

  factory ItemModel.fromJson(Map<String, dynamic> json) {
    return ItemModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      category: json['category'] as String,
      type: (json['type'] as String) == 'lost' ? ItemType.lost : ItemType.found,
      imageUrl: json['imageUrl'] as String?,
      locationName: json['locationName'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      distanceMiles: (json['distanceMiles'] as num?)?.toDouble() ?? 0.5,
      reportedAt: DateTime.parse(json['reportedAt'] as String),
      userId: json['userId'] as String,
      userName: json['userName'] as String? ?? 'Community Member',
      isResolved: json['isResolved'] as bool? ?? false,
    );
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
    };
  }
}
