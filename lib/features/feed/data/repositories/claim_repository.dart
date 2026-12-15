import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/item_model.dart';

abstract interface class ClaimRepository {
  Future<void> submitClaim({
    required ItemModel item,
    required String ownershipDetails,
  });
}

class SupabaseClaimRepository implements ClaimRepository {
  SupabaseClaimRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  @override
  Future<void> submitClaim({
    required ItemModel item,
    required String ownershipDetails,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('Sign in before submitting an ownership claim.');
    }
    if (user.id == item.userId) {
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

    await _client.rpc(
      'submit_claim',
      params: {'p_item_id': item.id, 'p_ownership_details': details},
    );
  }
}

class UnavailableClaimRepository implements ClaimRepository {
  const UnavailableClaimRepository();

  @override
  Future<void> submitClaim({
    required ItemModel item,
    required String ownershipDetails,
  }) => Future<void>.error(StateError('Supabase is not configured.'));
}

final claimRepositoryProvider = Provider<ClaimRepository>((ref) {
  return SupabaseClaimRepository(client: Supabase.instance.client);
});
