class UserModel {
  final String id;
  final String name;
  final String email;
  final String? username;
  final String? studentId;
  final String? avatarUrl;
  final int itemsReportedCount;
  final int itemsFoundCount;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.username,
    this.studentId,
    this.avatarUrl,
    this.itemsReportedCount = 0,
    this.itemsFoundCount = 0,
  });

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? username,
    String? studentId,
    String? avatarUrl,
    int? itemsReportedCount,
    int? itemsFoundCount,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      username: username ?? this.username,
      studentId: studentId ?? this.studentId,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      itemsReportedCount: itemsReportedCount ?? this.itemsReportedCount,
      itemsFoundCount: itemsFoundCount ?? this.itemsFoundCount,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      username: json['username'] as String?,
      studentId: json['studentId'] as String?,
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
      'username': username,
      'studentId': studentId,
      'avatarUrl': avatarUrl,
      'itemsReportedCount': itemsReportedCount,
      'itemsFoundCount': itemsFoundCount,
    };
  }
}
