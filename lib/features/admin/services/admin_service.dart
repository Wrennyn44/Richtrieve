import 'package:cloud_firestore/cloud_firestore.dart';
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
}

class FirebaseAdminService implements AdminService {
  FirebaseAdminService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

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
        .map(
          (snapshot) =>
              snapshot.docs.map(AdminItemRecord.fromFirestore).toList(),
        );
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
      'status': resolved ? 'resolved' : 'pending',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> setIdentityStatus(String itemId, String status) {
    return _firestore.collection('items').doc(itemId).update({
      'identity_status': status,
      'identity_reviewed_at': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> setClaimStatus(String claimId, String status) {
    return _firestore.collection('claims').doc(claimId).update({
      'status': status,
      'reviewedAt': FieldValue.serverTimestamp(),
    });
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
