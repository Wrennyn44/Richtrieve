class UserModel {
  final String id;
  final String name;
  final String email;
  final String? username;
  final String? studentId;
  final String? avatarUrl;
  final int itemsReportedCount;
  final int itemsFoundCount;
  final String role;
  final String accountStatus;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.username,
    this.studentId,
    this.avatarUrl,
    this.itemsReportedCount = 0,
    this.itemsFoundCount = 0,
    this.role = 'student',
    this.accountStatus = 'Active',
  });

  bool get isActiveAdmin {
    final normalizedRole = role.trim().toLowerCase();
    return (normalizedRole == 'admin' || normalizedRole == 'administrator') &&
        accountStatus == 'Active';
  }

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? username,
    String? studentId,
    String? avatarUrl,
    int? itemsReportedCount,
    int? itemsFoundCount,
    String? role,
    String? accountStatus,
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
      role: role ?? this.role,
      accountStatus: accountStatus ?? this.accountStatus,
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
      role: json['role'] as String? ?? 'student',
      accountStatus:
          (json['accountStatus'] ?? json['account_status']) as String? ??
          'Active',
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
      'role': role,
      'accountStatus': accountStatus,
    };
  }
}
