import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../feed/data/models/item_model.dart';
import '../models/admin_claim.dart';
import '../models/admin_item_record.dart';
import '../models/admin_user.dart';

abstract interface class AdminService {
  Stream<List<AdminUser>> watchUsers();

  Stream<List<AdminItemRecord>> watchItems();

  Stream<List<AdminClaim>> watchClaims();

  Future<void> setItemResolved(String itemId, bool resolved);

  Future<void> setIdentityStatus(String itemId, String status);

  Future<void> setClaimStatus(String claimId, String status);

  Future<void> moderateLostReport(
    String itemId,
    String action, {
    String? reason,
  });

  Future<List<Map<String, dynamic>>> getItemModerationHistory(String itemId);

  Future<void> approveMapReport(String itemId);

  Future<void> rejectMapReport(String itemId, {String? reason});

  Future<void> updateMapReport({
    required String itemId,
    required String locationName,
    required double latitude,
    required double longitude,
  });

  Future<void> removeMapReport(String itemId, {String? reason});
}

class SupabaseAdminService implements AdminService {
  SupabaseAdminService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  @override
  Stream<List<AdminUser>> watchUsers() {
    return _client
        .from('profiles')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .limit(500)
        .map((rows) => rows.map(AdminUser.fromJson).toList());
  }

  @override
  Stream<List<AdminItemRecord>> watchItems() {
    return _client
        .from('items')
        .stream(primaryKey: ['id'])
        .order('reported_at', ascending: false)
        .limit(200)
        .asyncMap(_addIdentityData);
  }

  Future<List<AdminItemRecord>> _addIdentityData(
    List<Map<String, dynamic>> rows,
  ) async {
    if (rows.isEmpty) return const [];
    final itemIds = rows.map((row) => row['id'] as String).toList();
    final identityRows = await _client
        .from('identity_verifications')
        .select()
        .inFilter('item_id', itemIds);
    final identityByItemId = <String, Map<String, dynamic>>{
      for (final identity in identityRows)
        identity['item_id'] as String: identity,
    };
    return rows
        .map(
          (row) => AdminItemRecord.fromJson(
            row,
            identityByItemId[row['id'] as String],
          ),
        )
        .toList();
  }

  @override
  Stream<List<AdminClaim>> watchClaims() {
    return _client
        .from('claims')
        .stream(primaryKey: ['id'])
        .order('submitted_at', ascending: false)
        .limit(200)
        .map((rows) => rows.map(AdminClaim.fromJson).toList());
  }

  @override
  Future<void> setItemResolved(String itemId, bool resolved) async {
    _requireAdminUserId();
    await _client
        .from('items')
        .update({
          'is_resolved': resolved,
          'status': resolved ? 'resolved' : 'open',
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', itemId);
  }

  @override
  Future<void> setIdentityStatus(String itemId, String status) async {
    await _client
        .from('identity_verifications')
        .update({
          'status': status,
          'reviewed_by': _requireAdminUserId(),
          'reviewed_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('item_id', itemId);
  }

  @override
  Future<void> setClaimStatus(String claimId, String status) async {
    _requireAdminUserId();
    await _client
        .from('claims')
        .update({
          'status': status,
          'reviewed_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', claimId);
  }

  @override
  Future<void> moderateLostReport(
    String itemId,
    String action, {
    String? reason,
  }) => _moderateMapReport(itemId, action, reason: reason);

  @override
  Future<List<Map<String, dynamic>>> getItemModerationHistory(
    String itemId,
  ) async {
    _requireAdminUserId();
    final rows = await _client
        .from('moderation_events')
        .select('id, action, reason, changes, created_at, actor_uid')
        .eq('item_id', itemId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  @override
  Future<void> approveMapReport(String itemId) =>
      _moderateMapReport(itemId, 'approve');

  @override
  Future<void> rejectMapReport(String itemId, {String? reason}) =>
      _moderateMapReport(itemId, 'reject', reason: reason);

  @override
  Future<void> removeMapReport(String itemId, {String? reason}) =>
      _moderateMapReport(itemId, 'remove', reason: reason);

  @override
  Future<void> updateMapReport({
    required String itemId,
    required String locationName,
    required double latitude,
    required double longitude,
  }) {
    if (!latitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        !longitude.isFinite ||
        longitude < -180 ||
        longitude > 180) {
      throw ArgumentError(
        'Map coordinates are outside valid latitude/longitude ranges.',
      );
    }
    return _moderateMapReport(
      itemId,
      'edit',
      locationName: locationName,
      latitude: latitude,
      longitude: longitude,
    );
  }

  Future<void> _moderateMapReport(
    String itemId,
    String action, {
    String? reason,
    String? locationName,
    double? latitude,
    double? longitude,
  }) async {
    _requireAdminUserId();
    await _client.rpc(
      'moderate_item',
      params: {
        'p_item_id': itemId,
        'p_action': action,
        'p_reason': reason,
        'p_location_name': locationName,
        'p_latitude': latitude,
        'p_longitude': longitude,
      },
    );
  }

  String _requireAdminUserId() {
    final userId = fb.FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      throw StateError('An authenticated administrator is required.');
    }
    return userId;
  }
}

class EmptyAdminService implements AdminService {
  const EmptyAdminService();

  @override
  Stream<List<AdminUser>> watchUsers() => Stream.value(const []);

  @override
  Stream<List<AdminItemRecord>> watchItems() => Stream.value(const []);

  @override
  Stream<List<AdminClaim>> watchClaims() => Stream.value(const []);

  @override
  Future<void> setItemResolved(String itemId, bool resolved) => _unavailable();

  @override
  Future<void> setIdentityStatus(String itemId, String status) =>
      _unavailable();

  @override
  Future<void> setClaimStatus(String claimId, String status) => _unavailable();

  @override
  Future<void> moderateLostReport(
    String itemId,
    String action, {
    String? reason,
  }) => _unavailable();

  @override
  Future<List<Map<String, dynamic>>> getItemModerationHistory(
    String itemId,
  ) async => const [];

  @override
  Future<void> approveMapReport(String itemId) => _unavailable();

  @override
  Future<void> rejectMapReport(String itemId, {String? reason}) =>
      _unavailable();

  @override
  Future<void> updateMapReport({
    required String itemId,
    required String locationName,
    required double latitude,
    required double longitude,
  }) => _unavailable();

  @override
  Future<void> removeMapReport(String itemId, {String? reason}) =>
      _unavailable();

  Future<void> _unavailable() =>
      Future<void>.error(StateError('Supabase is not configured.'));
}

final adminServiceProvider = Provider<AdminService>((ref) {
  return SupabaseAdminService(client: Supabase.instance.client);
});

final adminUsersProvider = StreamProvider<List<AdminUser>>((ref) {
  return ref.watch(adminServiceProvider).watchUsers();
});

final adminItemsProvider = StreamProvider<List<AdminItemRecord>>((ref) {
  return ref.watch(adminServiceProvider).watchItems();
});

final adminClaimsProvider = StreamProvider<List<AdminClaim>>((ref) {
  return ref.watch(adminServiceProvider).watchClaims();
});

String adminItemTypeLabel(ItemType type) =>
    type == ItemType.lost ? 'Lost' : 'Found';
