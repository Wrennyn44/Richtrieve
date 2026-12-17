class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
    required this.createdAt,
    this.itemId,
  });

  final String id;
  final String userId;
  final String? itemId;
  final String title;
  final String message;
  final String type;
  final bool isRead;
  final DateTime createdAt;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final created = json['created_at'] ?? json['createdAt'];
    return AppNotification(
      id: json['id'] as String? ?? '',
      userId: json['user_id'] as String? ?? json['userId'] as String? ?? '',
      itemId: json['item_id'] as String? ?? json['itemId'] as String?,
      title: json['title'] as String? ?? 'Notification',
      message: json['message'] as String? ?? '',
      type: json['type'] as String? ?? 'report_status',
      isRead: json['is_read'] as bool? ?? json['isRead'] as bool? ?? false,
      createdAt: created is String
          ? (DateTime.tryParse(created) ?? DateTime.now())
          : DateTime.now(),
    );
  }
}
