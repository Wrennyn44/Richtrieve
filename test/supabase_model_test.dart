import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/features/admin/models/admin_claim.dart';
import 'package:my_app/features/admin/models/admin_item_record.dart';
import 'package:my_app/features/admin/models/admin_user.dart';
import 'package:my_app/features/feed/data/models/item_model.dart';
import 'package:my_app/shared/models/user_model.dart';

void main() {
  test('user profiles default to the reporter role', () {
    const user = UserModel(
      id: 'user_1',
      name: 'Jane Doe',
      email: 'jane@example.edu',
    );
    final parsed = UserModel.fromJson({
      'id': 'user_2',
      'name': 'Alex Doe',
      'email': 'alex@example.edu',
    });

    expect(user.role, 'reporter');
    expect(parsed.role, 'reporter');
    expect(parsed.isActiveAdmin, isFalse);
  });

  test('item model reads Supabase report columns', () {
    final reportedAt = DateTime.utc(2026, 12, 12, 18, 30);
    final item = ItemModel.fromJson({
      'id': 'item_123',
      'title': 'Blue Backpack',
      'description': 'Left near library entrance',
      'category': 'Bags',
      'type': 'lost',
      'image_url': 'https://storage.example/item.jpg',
      'location_name': 'Richwell Colleges Library',
      'latitude': 14.8833,
      'longitude': 120.8667,
      'reported_at': reportedAt.toIso8601String(),
      'user_id': 'user_1',
      'user_name': 'Jane Doe',
      'is_resolved': false,
      'approval_status': 'approved',
    });

    expect(item.id, 'item_123');
    expect(item.type, ItemType.lost);
    expect(item.imageUrl, 'https://storage.example/item.jpg');
    expect(item.locationName, 'Richwell Colleges Library');
    expect(item.userName, 'Jane Doe');
    expect(item.reportedAt, reportedAt);
    expect(item.approvalStatus, 'approved');
  });

  test('admin models read role, private identity, and claim records', () {
    final user = AdminUser.fromJson({
      'id': 'user_1',
      'name': 'Jane Doe',
      'email': 'jane@example.edu',
      'username': 'jane_doe',
      'student_id': '12345',
      'items_reported_count': 2,
      'items_found_count': 1,
      'role': 'admin',
      'account_status': 'Active',
      'created_at': '2026-12-12T18:30:00Z',
    });
    final report = AdminItemRecord.fromJson(
      {
        'id': 'item_1',
        'title': 'Blue Backpack',
        'description': '',
        'category': 'Bags',
        'type': 'found',
        'location_name': 'Library',
        'latitude': 14.8,
        'longitude': 120.8,
        'reported_at': '2026-12-12T18:30:00Z',
        'user_id': 'user_1',
        'user_name': 'Jane Doe',
        'approval_status': 'pending',
      },
      {
        'item_id': 'item_1',
        'email': 'jane@example.edu',
        'student_id_name': 'Jane Doe',
        'student_id_image_key': 'student-ids/user_1/id.jpg',
        'status': 'pending',
      },
    );
    final claim = AdminClaim.fromJson({
      'id': 'claim_1',
      'item_id': 'item_1',
      'item_title': 'Blue Backpack',
      'claimant_id': 'user_2',
      'claimant_name': 'Alex',
      'claimant_email': 'alex@example.edu',
      'ownership_details': 'I left a keychain in the bag.',
      'status': 'Pending',
      'submitted_at': '2026-12-12T18:30:00Z',
    });

    expect(user.role, 'Administrator');
    expect(user.user.itemsReportedCount, 2);
    expect(report.studentIdName, 'Jane Doe');
    expect(report.studentIdImageKey, 'student-ids/user_1/id.jpg');
    expect(report.reporterEmail, 'jane@example.edu');
    expect(claim.itemId, 'item_1');
    expect(claim.claimantEmail, 'alex@example.edu');
    expect(claim.submittedAt, DateTime.utc(2026, 12, 12, 18, 30));
  });
}
