import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthResponse;

import '../../../../core/error/exceptions.dart';
import '../../../../shared/models/user_model.dart';
import '../models/auth_response.dart';

abstract class AuthRepository {
  Future<AuthResponse> login({
    required String identifier,
    required String password,
  });

  Future<RegistrationResult> register({
    required String name,
    required String email,
    required String password,
    String? username,
    String? studentId,
  });

  Future<AuthResponse> verifyEmail({required String email});

  Future<AuthResponse> verifyEmailOtp({
    required String email,
    required String token,
  });

  Future<void> resendVerificationEmail({required String email});

  Future<void> sendPasswordResetEmail({required String email});

  Future<void> verifyPasswordResetOtp({
    required String email,
    required String token,
  });

  Future<void> updatePassword({required String password});

  Future<void> syncUserProfile(UserModel user);

  Future<void> signInWithGoogle();

  Future<UserModel?> getCurrentUser();

  Stream<UserModel?> authStateChanges();

  Future<void> logout();
}

class RegistrationResult {
  final AuthResponse? session;
  final bool requireEmailVerification;
  final bool profileSyncPending;

  const RegistrationResult({
    this.session,
    this.requireEmailVerification = false,
    this.profileSyncPending = false,
  });
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    fb.FirebaseAuth? firebaseAuth,
    SupabaseClient? supabaseClient,
  }) : _firebaseAuth = firebaseAuth ?? fb.FirebaseAuth.instance,
       _supabase = supabaseClient ?? Supabase.instance.client;

  final fb.FirebaseAuth _firebaseAuth;
  final SupabaseClient _supabase;

  AppException _mapFirebaseAuthError(fb.FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return const AppException('Invalid email/username or password.');
      case 'email-already-in-use':
        return const AppException('An account already exists with that email.');
      case 'weak-password':
        return const AppException('Password is too weak.');
      case 'invalid-email':
        return const AppException('Please enter a valid email address.');
      case 'too-many-requests':
        return const AppException(
          'Too many requests. Please wait a moment before trying again.',
        );
      case 'user-disabled':
        return const AppException(
          'This account has been disabled. Please contact support.',
        );
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
        return const AppException('Google Sign-In was cancelled.');
      case 'network-request-failed':
        return const AppException(
          'Network error. Check your internet connection and try again.',
        );
      default:
        return AppException(error.message ?? 'Authentication failed.');
    }
  }

  Future<String> _resolveEmail(String identifier) async {
    final value = identifier.trim();
    if (value.contains('@')) return value;
    final email = await _supabase.rpc(
      'resolve_username_email',
      params: {'p_username': value},
    );
    if (email is String && email.isNotEmpty) return email;
    throw AppException('No account found for username "$value".');
  }

  UserModel _fallbackUserFromFirebase(fb.User fbUser) {
    final displayName = fbUser.displayName?.trim();
    return UserModel(
      id: fbUser.uid,
      name: (displayName != null && displayName.isNotEmpty)
          ? displayName
          : (fbUser.email?.split('@').first ?? 'Campus Student'),
      email: fbUser.email ?? '',
      avatarUrl: fbUser.photoURL,
    );
  }

  Future<UserModel> _syncAndFetchProfile(
    fb.User fbUser, {
    String? name,
    String? username,
    String? studentId,
  }) async {
    // Ensure fresh Firebase ID token is available for Supabase Third-Party Auth.
    await fbUser.getIdToken(true);

    final row = await _supabase.rpc(
      'sync_firebase_profile',
      params: {
        'p_name': name ?? fbUser.displayName,
        'p_email': fbUser.email,
        'p_username': username,
        'p_student_id': studentId,
        'p_avatar_url': fbUser.photoURL,
      },
    );

    if (row is! Map<String, dynamic>) {
      throw const AppException(
        'Your account profile is not available. Please contact support.',
      );
    }

    return UserModel(
      id: (row['id'] as String?) ?? fbUser.uid,
      name: (row['name'] as String?)?.trim().isNotEmpty == true
          ? (row['name'] as String).trim()
          : (fbUser.displayName?.trim().isNotEmpty == true
                ? fbUser.displayName!.trim()
                : (fbUser.email?.split('@').first ?? 'Campus Student')),
      email: fbUser.email ?? (row['email'] as String?) ?? '',
      username: row['username'] as String?,
      studentId: row['student_id'] as String?,
      avatarUrl: (row['avatar_url'] as String?) ?? fbUser.photoURL,
      itemsReportedCount: row['items_reported_count'] as int? ?? 0,
      itemsFoundCount: row['items_found_count'] as int? ?? 0,
      role: (row['role'] as String?) ?? 'reporter',
      accountStatus: (row['account_status'] as String?) ?? 'Active',
    );
  }

  @override
  Future<AuthResponse> login({
    required String identifier,
    required String password,
  }) async {
    try {
      final email = await _resolveEmail(identifier);
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final fbUser = credential.user;
      if (fbUser == null) {
        throw const AppException('Authentication did not return a user.');
      }
      await fbUser.reload();
      final refreshedUser = _firebaseAuth.currentUser ?? fbUser;
      if (!refreshedUser.emailVerified) {
        await _firebaseAuth.signOut();
        throw const AppException(
          'Please verify your email address before signing in.',
        );
      }
      final token = await refreshedUser.getIdToken() ?? '';
      final profile = await _syncAndFetchProfile(refreshedUser);
      return AuthResponse(token: token, user: profile);
    } on fb.FirebaseAuthException catch (error) {
      throw _mapFirebaseAuthError(error);
    }
  }

  @override
  Future<RegistrationResult> register({
    required String name,
    required String email,
    required String password,
    String? username,
    String? studentId,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final fbUser = credential.user;
      if (fbUser == null) {
        throw const AppException('Registration did not return a user.');
      }

      if (name.trim().isNotEmpty) {
        await fbUser.updateDisplayName(name.trim());
      }
      await fbUser.sendEmailVerification();

      var profileSyncPending = false;
      try {
        await _syncAndFetchProfile(
          fbUser,
          name: name.trim(),
          username: username,
          studentId: studentId,
        );
      } catch (_) {
        profileSyncPending = true;
      }

      return RegistrationResult(
        requireEmailVerification: true,
        profileSyncPending: profileSyncPending,
      );
    } on fb.FirebaseAuthException catch (error) {
      throw _mapFirebaseAuthError(error);
    }
  }

  @override
  Future<void> signInWithGoogle() async {
    try {
      final provider = fb.GoogleAuthProvider();
      if (kIsWeb) {
        await _firebaseAuth.signInWithPopup(provider);
      } else {
        await _firebaseAuth.signInWithProvider(provider);
      }
    } on fb.FirebaseAuthException catch (error) {
      throw _mapFirebaseAuthError(error);
    }
  }

  @override
  Future<AuthResponse> verifyEmail({required String email}) async {
    final current = _firebaseAuth.currentUser;
    if (current == null) {
      throw const AppException(
        'Sign in or open the verification link sent to your email first.',
      );
    }
    await current.reload();
    final refreshed = _firebaseAuth.currentUser;
    if (refreshed == null) {
      throw const AppException('Session expired. Please sign in again.');
    }
    if (refreshed.email?.trim().toLowerCase() != email.trim().toLowerCase()) {
      throw const AppException(
        'The signed-in account does not match this email.',
      );
    }
    if (!refreshed.emailVerified) {
      throw const AppException(
        'Email is not verified yet. Open the link in your inbox and try again.',
      );
    }
    final token = await refreshed.getIdToken(true) ?? '';
    final profile = await _syncAndFetchProfile(refreshed);
    return AuthResponse(token: token, user: profile);
  }

  @override
  Future<AuthResponse> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    throw const AppException(
      'Firebase email verification uses a link; a 6-digit OTP is not supported.',
    );
  }

  @override
  Future<void> resendVerificationEmail({required String email}) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) {
        throw const AppException(
          'Sign in with your email and password to resend the verification link.',
        );
      }
      await user.sendEmailVerification();
    } on fb.FirebaseAuthException catch (error) {
      throw _mapFirebaseAuthError(error);
    }
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
    } on fb.FirebaseAuthException catch (error) {
      throw _mapFirebaseAuthError(error);
    }
  }

  @override
  Future<void> verifyPasswordResetOtp({
    required String email,
    required String token,
  }) async {
    throw const AppException(
      'Firebase password recovery uses a reset link; a 6-digit OTP is not supported.',
    );
  }

  @override
  Future<void> updatePassword({required String password}) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) {
        throw const AppException('Sign in before updating your password.');
      }
      await user.updatePassword(password);
    } on fb.FirebaseAuthException catch (error) {
      throw _mapFirebaseAuthError(error);
    }
  }

  @override
  Future<void> syncUserProfile(UserModel user) async {
    final fbUser = _firebaseAuth.currentUser;
    if (fbUser == null) return;
    await _syncAndFetchProfile(
      fbUser,
      name: user.name,
      username: user.username,
      studentId: user.studentId,
    );
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    final fbUser = _firebaseAuth.currentUser;
    if (fbUser == null || !fbUser.emailVerified) return null;
    try {
      return await _syncAndFetchProfile(fbUser)
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      return _fallbackUserFromFirebase(fbUser);
    }
  }

  @override
  Stream<UserModel?> authStateChanges() {
    return _firebaseAuth.authStateChanges().asyncExpand((fbUser) async* {
      if (fbUser == null || !fbUser.emailVerified) {
        yield null;
        return;
      }
      yield _fallbackUserFromFirebase(fbUser);
      try {
        yield await _syncAndFetchProfile(fbUser)
            .timeout(const Duration(seconds: 8));
      } catch (_) {
        // Keep the Firebase-derived user if Supabase profile sync fails.
      }
    });
  }

  @override
  Future<void> logout() => _firebaseAuth.signOut();
}

class FakeAuthRepository implements AuthRepository {
  @override
  Future<AuthResponse> login({
    required String identifier,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return AuthResponse(
      token: 'fake_jwt_token',
      user: UserModel(
        id: 'user_1',
        name: 'Jane Doe',
        email: identifier,
        itemsReportedCount: 3,
        itemsFoundCount: 1,
      ),
    );
  }

  @override
  Future<RegistrationResult> register({
    required String name,
    required String email,
    required String password,
    String? username,
    String? studentId,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return RegistrationResult(
      session: AuthResponse(
        token: 'fake_jwt_token',
        user: UserModel(
          id: 'user_2',
          name: name,
          email: email,
          username: username,
          studentId: studentId,
        ),
      ),
    );
  }

  @override
  Future<AuthResponse> verifyEmail({required String email}) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return AuthResponse(
      token: 'fake_verified_jwt_token',
      user: UserModel(
        id: 'user_verified',
        name: email.split('@').first,
        email: email,
      ),
    );
  }

  @override
  Future<AuthResponse> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return AuthResponse(
      token: 'fake_verified_jwt_token',
      user: UserModel(
        id: 'user_verified',
        name: email.split('@').first,
        email: email,
      ),
    );
  }

  @override
  Future<void> resendVerificationEmail({required String email}) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }

  @override
  Future<void> verifyPasswordResetOtp({
    required String email,
    required String token,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }

  @override
  Future<void> updatePassword({required String password}) async {}

  @override
  Future<void> syncUserProfile(UserModel user) async {}

  @override
  Future<void> signInWithGoogle() async {}

  @override
  Future<UserModel?> getCurrentUser() async => null;

  @override
  Stream<UserModel?> authStateChanges() => const Stream.empty();

  @override
  Future<void> logout() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
}
