import 'package:cloud_firestore/cloud_firestore.dart';

import '../../feed/data/models/item_model.dart';

class AdminItemRecord {
  const AdminItemRecord({
    required this.item,
    required this.identityStatus,
    required this.studentIdName,
    required this.studentIdImageUrl,
    required this.reporterEmail,
  });

  final ItemModel item;
  final String identityStatus;
  final String studentIdName;
  final String? studentIdImageUrl;
  final String reporterEmail;

  factory AdminItemRecord.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? const <String, dynamic>{};
    return AdminItemRecord(
      item: ItemModel.fromFirestore(document),
      identityStatus: _string(data['identity_status'], 'Not submitted'),
      studentIdName: _string(data['student_id_name'], ''),
      studentIdImageUrl: data['student_id_image_url'] as String?,
      reporterEmail: _string(data['gmail_address'], ''),
    );
  }

  static String _string(Object? value, String fallback) =>
      value is String && value.trim().isNotEmpty ? value.trim() : fallback;
}
