import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../shared/models/user_model.dart';

class AdminUser {
  const AdminUser({
    required this.user,
    required this.role,
    required this.status,
    this.createdAt,
  });

  final UserModel user;
  final String role;
  final String status;
  final DateTime? createdAt;

  factory AdminUser.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? const <String, dynamic>{};
    final name = data['name'] is String ? data['name'] as String : '';
    final email = data['email'] is String ? data['email'] as String : '';
    final createdAtValue = data['createdAt'];

    return AdminUser(
      user: UserModel(
        id: document.id,
        name: name.isEmpty ? 'Unnamed user' : name,
        email: email,
        username: data['username'] as String?,
        studentId: data['studentId'] as String?,
        avatarUrl: data['avatarUrl'] as String?,
        itemsReportedCount: data['itemsReportedCount'] is int
            ? data['itemsReportedCount'] as int
            : 0,
        itemsFoundCount: data['itemsFoundCount'] is int
            ? data['itemsFoundCount'] as int
            : 0,
      ),
      role: data['role'] is String ? data['role'] as String : 'Student',
      status: data['accountStatus'] is String
          ? data['accountStatus'] as String
          : 'Active',
      createdAt: createdAtValue is Timestamp
          ? createdAtValue.toDate()
          : createdAtValue is DateTime
          ? createdAtValue
          : null,
    );
  }
}
