import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AdminAccess { signedOut, denied, allowed }

final adminAccessProvider = StreamProvider<AdminAccess>((ref) {
  if (Firebase.apps.isEmpty) {
    return Stream.value(AdminAccess.signedOut);
  }

  return FirebaseAuth.instance.authStateChanges().asyncMap((user) async {
    if (user == null) return AdminAccess.signedOut;
    final token = await user.getIdTokenResult(true);
    return token.claims?['admin'] == true
        ? AdminAccess.allowed
        : AdminAccess.denied;
  });
});
