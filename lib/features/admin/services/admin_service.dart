import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

class FirebaseAdminService implements AdminService {
  FirebaseAdminService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  @override
  Stream<List<AdminUser>> watchUsers() {
    return _firestore
        .collection('users')
        .limit(500)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(AdminUser.fromFirestore).toList());
  }

  @override
  Stream<List<AdminItemRecord>> watchItems() {
    return _firestore
        .collection('items')
        .orderBy('reportedAt', descending: true)
        .limit(200)
        .snapshots()
        .asyncMap(_addIdentityData);
  }

  Future<List<AdminItemRecord>> _addIdentityData(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) async {
    final identityByItemId = <String, Map<String, dynamic>>{};
    final itemIds = snapshot.docs.map((document) => document.id).toList();
    for (var start = 0; start < itemIds.length; start += 30) {
      final batchIds = itemIds.skip(start).take(30).toList();
      final identitySnapshot = await _firestore
          .collection('identity_verifications')
          .where(FieldPath.documentId, whereIn: batchIds)
          .get();
      for (final identity in identitySnapshot.docs) {
        identityByItemId[identity.id] = identity.data();
      }
    }

    return snapshot.docs
        .map(
          (document) => AdminItemRecord.fromFirestore(
            document,
            identityByItemId[document.id],
          ),
        )
        .toList();
  }

  @override
  Stream<List<AdminClaim>> watchClaims() {
    return _firestore
        .collection('claims')
        .orderBy('submittedAt', descending: true)
        .limit(200)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map(AdminClaim.fromFirestore).toList(),
        );
  }

  @override
  Future<void> setItemResolved(String itemId, bool resolved) {
    return _firestore.collection('items').doc(itemId).update({
      'isResolved': resolved,
      'status': resolved ? 'resolved' : 'open',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> setIdentityStatus(String itemId, String status) {
    final reviewerId = _requireAdminUserId();
    return _firestore.collection('identity_verifications').doc(itemId).set({
      'itemId': itemId,
      'status': status,
      'reviewedBy': reviewerId,
      'reviewedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> setClaimStatus(String claimId, String status) {
    return _firestore.collection('claims').doc(claimId).update({
      'status': status,
      'reviewedAt': FieldValue.serverTimestamp(),
    });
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
      changes: {
        'locationName': locationName.trim(),
        'latitude': latitude,
        'longitude': longitude,
      },
    );
  }

  Future<void> _moderateMapReport(
    String itemId,
    String action, {
    String? reason,
    Map<String, Object?> changes = const {},
  }) async {
    final adminId = _requireAdminUserId();
    final itemRef = _firestore.collection('items').doc(itemId);
    final identityRef = _firestore
        .collection('identity_verifications')
        .doc(itemId);
    final existing = await itemRef.get();
    if (!existing.exists) {
      throw StateError('The report no longer exists.');
    }
    final itemData = existing.data() ?? const <String, dynamic>{};
    final eventRef = itemRef.collection('moderationEvents').doc();
    final batch = _firestore.batch();
    final patch = <String, Object?>{
      ...changes,
      if (action == 'approve') 'approvalStatus': 'approved',
      if (action == 'reject') 'approvalStatus': 'rejected',
      if (action == 'remove') 'approvalStatus': 'removed',
      'moderatedBy': adminId,
      'moderatedAt': FieldValue.serverTimestamp(),
      'moderationAction': action,
      'moderationEventId': eventRef.id,
      if (reason?.trim().isNotEmpty == true) 'moderationReason': reason!.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    final legacyIdentity = <String, Object?>{
      'itemId': itemId,
      if (itemData['userId'] != null) 'userId': itemData['userId'],
      if (itemData['full_name'] != null) 'fullName': itemData['full_name'],
      if (itemData['gmail_address'] != null) 'email': itemData['gmail_address'],
      if (itemData['student_id_name'] != null)
        'studentIdName': itemData['student_id_name'],
      if (itemData['student_id_image_url'] != null)
        'studentIdImageUrl': itemData['student_id_image_url'],
      if (itemData['student_id_image_key'] != null)
        'studentIdImageKey': itemData['student_id_image_key'],
      if (itemData['identity_status'] != null)
        'status': itemData['identity_status'],
    };
    batch.set(identityRef, legacyIdentity, SetOptions(merge: true));
    for (final field in const [
      'full_name',
      'gmail_address',
      'student_id_name',
      'student_id_image_url',
      'student_id_image_key',
      'identity_status',
    ]) {
      if (itemData.containsKey(field)) {
        patch[field] = FieldValue.delete();
      }
    }
    batch.update(itemRef, patch);
    batch.set(eventRef, {
      'itemId': itemId,
      'actorUid': adminId,
      'action': action,
      'changes': changes,
      if (reason?.trim().isNotEmpty == true) 'reason': reason!.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  String _requireAdminUserId() {
    final userId = _auth.currentUser?.uid;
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
      Future<void>.error(StateError('Firebase is not configured.'));
}

final adminServiceProvider = Provider<AdminService>((ref) {
  if (Firebase.apps.isEmpty) return const EmptyAdminService();
  return FirebaseAdminService();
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
