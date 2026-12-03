class UserModel {
  final String id;
  final String name;
  final String email;
  final String? avatarUrl;
  final int itemsReportedCount;
  final int itemsFoundCount;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.avatarUrl,
    this.itemsReportedCount = 0,
    this.itemsFoundCount = 0,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      avatarUrl: json['avatarUrl'] as String?,
      itemsReportedCount: json['itemsReportedCount'] as int? ?? 0,
      itemsFoundCount: json['itemsFoundCount'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'avatarUrl': avatarUrl,
      'itemsReportedCount': itemsReportedCount,
      'itemsFoundCount': itemsFoundCount,
    };
  }
}
