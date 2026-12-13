import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/item_model.dart';

abstract interface class ClaimRepository {
  Future<void> submitClaim({
    required ItemModel item,
    required String ownershipDetails,
  });
}

class FirebaseClaimRepository implements ClaimRepository {
  FirebaseClaimRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  @override
  Future<void> submitClaim({
    required ItemModel item,
    required String ownershipDetails,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in before submitting an ownership claim.');
    }
    if (user.uid == item.userId) {
      throw StateError('You cannot submit a claim for your own report.');
    }
    final details = ownershipDetails.trim();
    if (details.length < 8) {
      throw ArgumentError.value(
        ownershipDetails,
        'ownershipDetails',
        'Provide at least 8 characters.',
      );
    }

    await _firestore.collection('claims').add({
      'itemId': item.id,
      'itemTitle': item.title,
      'claimantId': user.uid,
      'claimantName': user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : (user.email?.split('@').first ?? 'Community member'),
      'claimantEmail': user.email ?? '',
      'ownershipDetails': details,
      'status': 'Pending',
      'submittedAt': FieldValue.serverTimestamp(),
    });
  }
}

class UnavailableClaimRepository implements ClaimRepository {
  const UnavailableClaimRepository();

  @override
  Future<void> submitClaim({
    required ItemModel item,
    required String ownershipDetails,
  }) => Future<void>.error(StateError('Firebase is not configured.'));
}

final claimRepositoryProvider = Provider<ClaimRepository>((ref) {
  if (Firebase.apps.isEmpty) return const UnavailableClaimRepository();
  return FirebaseClaimRepository();
});
