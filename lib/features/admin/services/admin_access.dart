import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum AdminAccess { signedOut, denied, allowed }

bool isAdminProfileRole(String? role) {
  final normalized = role?.trim().toLowerCase();
  return normalized == 'admin' || normalized == 'administrator';
}

final adminAccessProvider = StreamProvider<AdminAccess>((ref) {
  final client = Supabase.instance.client;
  return client.auth.onAuthStateChange.asyncMap((state) async {
    final user = state.session?.user;
    if (user == null) return AdminAccess.signedOut;
    final profile = await client
        .from('profiles')
        .select('role, account_status')
        .eq('id', user.id)
        .maybeSingle()
        .timeout(const Duration(seconds: 8));
    return isAdminProfileRole(profile?['role'] as String?) &&
            profile?['account_status'] == 'Active'
        ? AdminAccess.allowed
        : AdminAccess.denied;
  });
});
