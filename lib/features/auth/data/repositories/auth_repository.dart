import 'dart:async';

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
  bool get isRecoverySessionValid;
  String? get recoveryUserId;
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

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({SupabaseClient? supabaseClient})
    : _supabase = supabaseClient ?? Supabase.instance.client;

  final SupabaseClient _supabase;
  bool _recoveryVerified = false;
  String? _recoveryUserId;

  @override
  String? get recoveryUserId => _recoveryUserId;

  @override
  bool get isRecoverySessionValid {
    final session = _supabase.auth.currentSession;
    if (!_recoveryVerified ||
        _recoveryUserId == null ||
        session == null ||
        session.isExpired) {
      return false;
    }
    return session.user.id == _recoveryUserId;
  }

  AppException _mapAuthError(Object error) {
    if (error is AppException) return error;
    if (error is TimeoutException) {
      return const AppException(
        'The request timed out. Check your connection and try again.',
      );
    }
    if (error is AuthException) {
      final message = error.message.toLowerCase();
      if (message.contains('network') ||
          message.contains('socket') ||
          message.contains('failed to fetch')) {
        return const AppException(
          'Network error. Check your internet connection and try again.',
        );
      }
      if (message.contains('otp_expired') ||
          message.contains('token has expired') ||
          message.contains('expired')) {
        return const AppException(
          'This verification code has expired. Request a new code.',
        );
      }
      if (message.contains('token') &&
          (message.contains('invalid') ||
              message.contains('expired') ||
              message.contains('otp'))) {
        return const AppException(
          'The verification code is invalid or has expired.',
        );
      }
      switch (error.statusCode) {
        case '400':
          if (error.message.toLowerCase().contains('invalid login')) {
            return const AppException('Invalid email/username or password.');
          }
          if (error.message.toLowerCase().contains('already registered')) {
            return const AppException(
              'An account already exists with that email.',
            );
          }
          if (error.message.toLowerCase().contains('weak password')) {
            return const AppException('Password is too weak.');
          }
          break;
        case '429':
          return const AppException(
            'Too many requests. Please wait a moment before trying again.',
          );
      }
      if (error.statusCode == '500' &&
          (message.contains('error sending') ||
              message.contains('unexpected_failure'))) {
        return const AppException(
          'The email could not be sent. Please try again.',
        );
      }
      return AppException(error.message);
    }
    if (error is PostgrestException) {
      return AppException(error.message);
    }
    return AppException(error.toString().replaceFirst('Exception: ', ''));
  }

  Future<String> _resolveEmail(String identifier) async {
    final value = identifier.trim();
    if (value.contains('@')) return value;
    final email = await _supabase.rpc(
      'resolve_username_email',
      params: {'p_username': value},
    );
    if (email is String && email.isNotEmpty) return email;
    throw const AppException('No account found for that username.');
  }

  UserModel _fallbackUser(User user) {
    final metadata = user.userMetadata ?? const <String, dynamic>{};
    final name = (metadata['name'] as String?)?.trim();
    return UserModel(
      id: user.id,
      name: name?.isNotEmpty == true
          ? name!
          : (user.email?.split('@').first ?? 'Campus Student'),
      email: user.email ?? '',
      username: metadata['username'] as String?,
      studentId: metadata['student_id'] as String?,
      avatarUrl: metadata['avatar_url'] as String?,
    );
  }

  Future<UserModel> _syncAndFetchProfile(
    User user, {
    String? name,
    String? username,
    String? studentId,
  }) async {
    final row = await _supabase.rpc(
      'sync_supabase_profile',
      params: {
        'p_name': name ?? (user.userMetadata?['name'] as String?),
        'p_email': user.email,
        'p_username': username,
        'p_student_id': studentId,
        'p_avatar_url': user.userMetadata?['avatar_url'] as String?,
      },
    );

    if (row is! Map<String, dynamic>) {
      throw const AppException(
        'Your account profile is not available. Please contact support.',
      );
    }

    final fallback = _fallbackUser(user);
    return UserModel(
      id: (row['id'] as String?) ?? fallback.id,
      name: (row['name'] as String?)?.trim().isNotEmpty == true
          ? (row['name'] as String).trim()
          : fallback.name,
      email: (row['email'] as String?)?.isNotEmpty == true
          ? row['email'] as String
          : fallback.email,
      username: row['username'] as String?,
      studentId: row['student_id'] as String?,
      avatarUrl: (row['avatar_url'] as String?) ?? fallback.avatarUrl,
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
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      final user = response.user;
      if (user == null) {
        throw const AppException('Authentication did not return a user.');
      }
      if (user.emailConfirmedAt == null) {
        await _supabase.auth.signOut();
        throw const AppException(
          'Please verify your email address before signing in.',
        );
      }
      final profile = await _syncAndFetchProfile(user);
      return AuthResponse(
        token: response.session?.accessToken ?? '',
        user: profile,
      );
    } catch (error) {
      throw _mapAuthError(error);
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
      final response = await _supabase.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'name': name.trim(),
          'username': username?.trim(),
          'student_id': studentId?.trim(),
        },
      );
      final user = response.user;
      if (user == null) {
        throw const AppException('Registration did not return a user.');
      }
      if (response.session == null) {
        return const RegistrationResult(requireEmailVerification: true);
      }
      if (user.emailConfirmedAt == null) {
        await _supabase.auth.signOut();
        return const RegistrationResult(requireEmailVerification: true);
      }
      var profileSyncPending = false;
      try {
        await _syncAndFetchProfile(
          user,
          name: name,
          username: username,
          studentId: studentId,
        );
      } catch (_) {
        profileSyncPending = true;
      }
      return RegistrationResult(
        session: await _buildAuthResponse(user),
        profileSyncPending: profileSyncPending,
      );
    } catch (error) {
      throw _mapAuthError(error);
    }
  }

  Future<AuthResponse> _buildAuthResponse(User user) async {
    final profile = await _syncAndFetchProfile(user);
    return AuthResponse(
      token: _supabase.auth.currentSession?.accessToken ?? '',
      user: profile,
    );
  }

  @override
  Future<void> signInWithGoogle() async {
    try {
      await _supabase.auth.signInWithOAuth(OAuthProvider.google);
    } catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<AuthResponse> verifyEmail({required String email}) async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      throw const AppException(
        'Sign in or open the verification link sent to your email first.',
      );
    }
    if (user.email?.trim().toLowerCase() != email.trim().toLowerCase()) {
      throw const AppException(
        'The signed-in account does not match this email.',
      );
    }
    if (user.emailConfirmedAt == null) {
      throw const AppException(
        'Email is not verified yet. Open the link in your inbox and try again.',
      );
    }
    return await _buildAuthResponse(user);
  }

  @override
  Future<AuthResponse> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    try {
      final response = await _supabase.auth.verifyOTP(
        email: email,
        token: token,
        type: OtpType.signup,
      );
      final user = response.user;
      if (user == null) {
        throw const AppException('Email verification did not return a user.');
      }
      return await _buildAuthResponse(user);
    } catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<void> resendVerificationEmail({required String email}) async {
    try {
      await _supabase.auth.resend(type: OtpType.signup, email: email.trim());
    } catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    try {
      await _supabase.auth.resetPasswordForEmail(email.trim());
    } catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<void> verifyPasswordResetOtp({
    required String email,
    required String token,
  }) async {
    try {
      final response = await _supabase.auth.verifyOTP(
        email: email,
        token: token,
        type: OtpType.recovery,
      );
      if (response.session == null) {
        _recoveryVerified = false;
        _recoveryVerified = false;
        _recoveryUserId = null;
        throw const AppException(
          'The recovery session could not be established. Request a new code.',
        );
      }
      final session = response.session!;
      _recoveryVerified =
          session.user.email?.trim().toLowerCase() ==
          email.trim().toLowerCase();
      if (!_recoveryVerified) {
        _recoveryUserId = null;
        throw const AppException(
          'The recovery session does not match this email.',
        );
      }
      _recoveryUserId = session.user.id;
    } catch (error) {
      _recoveryVerified = false;
      _recoveryUserId = null;
      throw _mapAuthError(error);
    }
  }

  @override
  Future<void> updatePassword({required String password}) async {
    if (!isRecoverySessionValid) {
      throw const AppException(
        'Verify a password recovery code before updating the password.',
      );
    }
    try {
      await _supabase.auth.updateUser(UserAttributes(password: password));
      _recoveryVerified = false;
      _recoveryUserId = null;
    } catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<void> syncUserProfile(UserModel user) async {
    final supabaseUser = _supabase.auth.currentUser;
    if (supabaseUser == null) return;
    await _syncAndFetchProfile(
      supabaseUser,
      name: user.name,
      username: user.username,
      studentId: user.studentId,
    );
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    final user = _supabase.auth.currentUser;
    if (user == null || user.emailConfirmedAt == null) return null;
    try {
      return await _syncAndFetchProfile(user)
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      return _fallbackUser(user);
    }
  }

  @override
  Stream<UserModel?> authStateChanges() {
    return _supabase.auth.onAuthStateChange.asyncExpand((state) async* {
      if (state.event == AuthChangeEvent.passwordRecovery) {
        _recoveryVerified = false;
        _recoveryUserId = null;
        yield null;
        return;
      }
      if (state.event == AuthChangeEvent.signedOut) {
        _recoveryVerified = false;
        _recoveryUserId = null;
        yield null;
        return;
      }
      if (_recoveryUserId != null &&
          (state.session == null ||
              state.session!.isExpired ||
              state.session!.user.id != _recoveryUserId)) {
        _recoveryVerified = false;
        _recoveryUserId = null;
      }
      final user = state.session?.user;
      if (user == null || user.emailConfirmedAt == null) {
        yield null;
        return;
      }
      yield _fallbackUser(user);
      try {
        yield await _syncAndFetchProfile(user)
            .timeout(const Duration(seconds: 8));
      } catch (_) {}
    });
  }

  @override
  Future<void> logout() {
    _recoveryVerified = false;
    _recoveryUserId = null;
    return _supabase.auth.signOut();
  }
}

class FakeAuthRepository implements AuthRepository {
  @override
  bool get isRecoverySessionValid => false;

  @override
  String? get recoveryUserId => null;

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
