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

  factory AdminUser.fromJson(Map<String, dynamic> data) {
    final name = data['name'] is String ? data['name'] as String : '';
    final email = data['email'] is String ? data['email'] as String : '';

    return AdminUser(
      user: UserModel(
        id: data['id'] as String,
        name: name.isEmpty ? 'Unnamed user' : name,
        email: email,
        username: data['username'] as String?,
        studentId: data['student_id'] as String?,
        avatarUrl: data['avatar_url'] as String?,
        itemsReportedCount:
            data['items_reported_count'] as int? ??
            data['itemsReportedCount'] as int? ??
            0,
        itemsFoundCount:
            data['items_found_count'] as int? ??
            data['itemsFoundCount'] as int? ??
            0,
      ),
      role: _roleLabel(data['role']),
      status: data['account_status'] as String? ?? 'Active',
      createdAt: _dateTime(data['created_at']),
    );
  }

  static String _roleLabel(Object? value) => switch (value) {
    'student' => 'Student',
    'teacher' => 'Teacher',
    'admin' || 'administrator' => 'Administrator',
    String role => role,
    _ => 'Student',
  };

  static DateTime? _dateTime(Object? value) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
