import 'package:cloud_firestore/cloud_firestore.dart';

import '../../feed/data/models/item_model.dart';

class AdminItemRecord {
  const AdminItemRecord({
    required this.item,
    required this.identityStatus,
    required this.studentIdName,
    required this.studentIdImageUrl,
    required this.studentIdImageKey,
    required this.reporterEmail,
    required this.approvalStatus,
  });

  final ItemModel item;
  final String identityStatus;
  final String studentIdName;
  final String? studentIdImageUrl;
  final String? studentIdImageKey;
  final String reporterEmail;
  final String approvalStatus;

  factory AdminItemRecord.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document, [
    Map<String, dynamic>? identityData,
  ]) {
    final data = document.data() ?? const <String, dynamic>{};
    final identity = identityData ?? const <String, dynamic>{};
    return AdminItemRecord(
      item: ItemModel.fromFirestore(document),
      identityStatus: _string(
        identity['status'] ?? data['identity_status'],
        'Not submitted',
      ),
      studentIdName: _string(
        identity['studentIdName'] ?? data['student_id_name'],
        '',
      ),
      studentIdImageUrl:
          identity['studentIdImageUrl'] as String? ??
          data['student_id_image_url'] as String?,
      studentIdImageKey:
          identity['studentIdImageKey'] as String? ??
          data['student_id_image_key'] as String?,
      reporterEmail: _string(identity['email'] ?? data['gmail_address'], ''),
      approvalStatus: _string(data['approvalStatus'], 'pending'),
    );
  }

  static String _string(Object? value, String fallback) =>
      value is String && value.trim().isNotEmpty ? value.trim() : fallback;
}
