import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_app/features/admin/models/admin_claim.dart';
import 'package:my_app/features/admin/models/admin_item_record.dart';
import 'package:my_app/features/admin/models/admin_user.dart';
import 'package:my_app/features/admin/screens/admin_dashboard_screen.dart';
import 'package:my_app/features/admin/screens/admin_lost_report_verification_screen.dart';
import 'package:my_app/features/admin/services/admin_service.dart';
import 'package:my_app/features/auth/data/models/auth_response.dart';
import 'package:my_app/features/auth/data/repositories/auth_repository.dart';
import 'package:my_app/features/auth/presentation/state/auth_provider.dart';
import 'package:my_app/features/feed/data/models/item_model.dart';
import 'package:my_app/features/feed/data/repositories/item_repository.dart';
import 'package:my_app/features/feed/presentation/screens/my_reports_screen.dart';
import 'package:my_app/features/feed/presentation/state/feed_provider.dart';
import 'package:my_app/features/notifications/data/models/app_notification.dart';
import 'package:my_app/features/notifications/data/repositories/notification_repository.dart';
import 'package:my_app/features/notifications/presentation/state/notification_provider.dart';
import 'package:my_app/shared/models/user_model.dart';

void main() {
  testWidgets(
    'admin dashboard displays lost item report verification analytics',
    (tester) async {
      final records = [
        _record('1', 'pending'),
        _record('2', 'under_review'),
        _record('3', 'approved'),
        _record('4', 'rejected'),
        _record('5', 'needs_revision'),
      ];
      final service = _WorkflowAdminService(records);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [adminServiceProvider.overrideWithValue(service)],
          child: const MaterialApp(home: Scaffold(body: AdminDashboardScreen())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Total Lost Item Reports'), findsOneWidget);
      expect(find.text('Pending Verification'), findsOneWidget);
      expect(find.text('Under Review'), findsOneWidget);
      expect(find.text('Approved Reports'), findsOneWidget);
      expect(find.text('Rejected Reports'), findsOneWidget);
      expect(find.text('Reports Needing Revision'), findsOneWidget);
    },
  );

  testWidgets(
    'admin verification screen reviews and approves a pending lost report',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final service = _WorkflowAdminService([
        _record('item-1', 'pending', title: 'Lost Silver Laptop'),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [adminServiceProvider.overrideWithValue(service)],
          child: const MaterialApp(
            home: Scaffold(body: AdminLostReportVerificationScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lost Silver Laptop'), findsOneWidget);
      await tester.tap(find.text('Review'));
      await tester.pumpAndSettle();

      expect(find.text('Mark Under Review'), findsOneWidget);
      expect(find.text('Request Revision'), findsOneWidget);
      expect(find.text('Reject'), findsOneWidget);
      expect(find.text('Approve'), findsOneWidget);

      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();

      expect(find.text('Approve lost item report?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Approve').last);
      await tester.pumpAndSettle();

      expect(service.lastAction, 'approve');
      expect(service.lastItemId, 'item-1');
    },
  );

  testWidgets(
    'user MyReportsScreen shows status badges, remarks, and Edit & Resubmit',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final authRepo = _SignedInUserAuthRepository();
      final itemRepo = _UserReportsItemRepository([
        ItemModel(
          id: 'item-rev',
          title: 'Black Wallet',
          description: 'Leather wallet',
          category: 'Wallet',
          type: ItemType.lost,
          locationName: 'Main Gate',
          latitude: 14.88,
          longitude: 120.86,
          reportedAt: DateTime(2026, 12, 17, 9, 30),
          userId: 'user-1',
          userName: 'Jane Doe',
          approvalStatus: 'needs_revision',
          adminRemarks: 'Please add the brand or card slots detail.',
        ),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(authRepo),
            itemRepositoryProvider.overrideWithValue(itemRepo),
            notificationRepositoryProvider.overrideWithValue(
              _FakeNotifRepo(),
            ),
          ],
          child: const MaterialApp(home: MyReportsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Black Wallet'), findsOneWidget);
      expect(find.text('Needs Revision'), findsWidgets);
      expect(
        find.text('Please add the brand or card slots detail.'),
        findsOneWidget,
      );
      expect(find.text('Edit & Resubmit'), findsOneWidget);
    },
  );
}

AdminItemRecord _record(
  String id,
  String approvalStatus, {
  String title = 'Lost Keys',
}) {
  return AdminItemRecord(
    item: ItemModel(
      id: id,
      title: title,
      description: 'Keychain with blue tag',
      category: 'Keys',
      type: ItemType.lost,
      locationName: 'Campus Library',
      latitude: 14.88,
      longitude: 120.86,
      reportedAt: DateTime(2026, 12, 17, 8),
      userId: 'user-1',
      userName: 'Jane Doe',
      approvalStatus: approvalStatus,
    ),
    identityStatus: 'pending',
    studentIdName: 'Jane Doe',
    studentIdImageUrl: null,
    studentIdImageKey: null,
    reporterEmail: 'jane@richwell.edu.ph',
    approvalStatus: approvalStatus,
  );
}

class _WorkflowAdminService extends EmptyAdminService {
  _WorkflowAdminService(this._records);

  final List<AdminItemRecord> _records;
  String? lastItemId;
  String? lastAction;
  String? lastReason;

  @override
  Stream<List<AdminUser>> watchUsers() => Stream.value(const []);

  @override
  Stream<List<AdminClaim>> watchClaims() => Stream.value(const []);

  @override
  Stream<List<AdminItemRecord>> watchItems() => Stream.value(_records);

  @override
  Future<List<Map<String, dynamic>>> getItemModerationHistory(
    String itemId,
  ) async => const [];

  @override
  Future<void> moderateLostReport(
    String itemId,
    String action, {
    String? reason,
  }) async {
    lastItemId = itemId;
    lastAction = action;
    lastReason = reason;
  }
}

class _SignedInUserAuthRepository extends FakeAuthRepository {
  static const _user = UserModel(
    id: 'user-1',
    name: 'Jane Doe',
    email: 'jane@richwell.edu.ph',
  );

  @override
  Stream<UserModel?> authStateChanges() => Stream.value(_user);

  @override
  Future<UserModel?> getCurrentUser() async => _user;

  @override
  Future<AuthResponse> login({
    required String identifier,
    required String password,
  }) async => const AuthResponse(token: 'jwt', user: _user);
}

class _UserReportsItemRepository extends FakeItemRepository {
  _UserReportsItemRepository(this._userItems);

  final List<ItemModel> _userItems;

  @override
  Stream<List<ItemModel>> watchUserItems(String userId) =>
      Stream.value(_userItems);
}

class _FakeNotifRepo implements NotificationRepository {
  @override
  Stream<List<AppNotification>> watchNotifications(String userId) =>
      Stream.value(const []);

  @override
  Future<void> markAsRead(String notificationId) async {}

  @override
  Future<void> markAllAsRead(String userId) async {}
}
