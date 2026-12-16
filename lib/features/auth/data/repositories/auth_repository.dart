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

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  String get _authRedirect =>
      kIsWeb ? Uri.base.origin : 'io.supabase.flutter://login-callback/';

  AppException _mapAuthError(AuthException error) {
    final message = error.message.toLowerCase();
    if (message.contains('invalid login credentials')) {
      return const AppException('Invalid email/username or password.');
    }
    if (message.contains('already registered') ||
        message.contains('already been registered')) {
      return const AppException('An account already exists with that email.');
    }
    if (message.contains('password should be at least') ||
        message.contains('weak password')) {
      return const AppException('Password must be at least 6 characters.');
    }
    if (message.contains('otp_expired') || message.contains('expired')) {
      return const AppException(
        'This verification code has expired. Please request a new code.',
      );
    }
    if (message.contains('invalid') &&
        (message.contains('otp') || message.contains('token'))) {
      return const AppException(
        'Invalid verification code. Please check the 6-digit code and try again.',
      );
    }
    if (message.contains('rate limit') ||
        message.contains('too many requests') ||
        message.contains('over_email_send_rate_limit')) {
      return const AppException(
        'Too many requests. Please wait a moment before trying again.',
      );
    }
    if (message.contains('email')) {
      return const AppException(
        'Please check the email address and try again.',
      );
    }
    return AppException(error.message);
  }

  Future<String> _resolveEmail(String identifier) async {
    final value = identifier.trim();
    if (value.contains('@')) return value;
    final email = await _client.rpc(
      'resolve_username_email',
      params: {'p_username': value},
    );
    if (email is String && email.isNotEmpty) return email;
    throw AppException('No account found for username "$value".');
  }

  Future<AuthResponse> _responseForSession(Session? session) async {
    final authUser = session?.user;
    if (session == null || authUser == null) {
      throw const AppException('Authentication did not return a session.');
    }
    return AuthResponse(
      token: session.accessToken,
      user: await _profileForUser(authUser),
    );
  }

  UserModel _fallbackUserFromAuthUser(User authUser) {
    final metadata = authUser.userMetadata ?? const <String, dynamic>{};
    final rawName = metadata['name'] as String?;
    return UserModel(
      id: authUser.id,
      name: (rawName != null && rawName.trim().isNotEmpty)
          ? rawName.trim()
          : (authUser.email?.split('@').first ?? 'Campus Student'),
      email: authUser.email ?? '',
      username: metadata['username'] as String?,
      studentId: metadata['student_id'] as String?,
      avatarUrl: metadata['avatar_url'] as String?,
      role: (metadata['role'] as String?) ?? 'reporter',
      accountStatus: (metadata['account_status'] as String?) ?? 'Active',
    );
  }

  Future<UserModel> _profileForUser(User authUser) async {
    final profile = await _client
        .from('profiles')
        .select()
        .eq('id', authUser.id)
        .maybeSingle();
    if (profile == null) {
      throw const AppException(
        'Your account profile is not available. Please contact support.',
      );
    }
    return UserModel(
      id: authUser.id,
      name: (profile['name'] as String?)?.trim().isNotEmpty == true
          ? (profile['name'] as String).trim()
          : (authUser.email?.split('@').first ?? 'Campus Student'),
      email: authUser.email ?? profile['email'] as String? ?? '',
      username: profile['username'] as String?,
      studentId: profile['student_id'] as String?,
      avatarUrl: profile['avatar_url'] as String?,
      itemsReportedCount: profile['items_reported_count'] as int? ?? 0,
      itemsFoundCount: profile['items_found_count'] as int? ?? 0,
      role: (profile['role'] as String?) ?? 'reporter',
      accountStatus: (profile['account_status'] as String?) ?? 'Active',
    );
  }

  @override
  Future<AuthResponse> login({
    required String identifier,
    required String password,
  }) async {
    try {
      final email = await _resolveEmail(identifier);
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      return await _responseForSession(response.session);
    } on AuthException catch (error) {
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
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        emailRedirectTo: _authRedirect,
        data: {
          'name': name.trim(),
          if (username?.trim().isNotEmpty == true) 'username': username!.trim(),
          if (studentId?.trim().isNotEmpty == true)
            'student_id': studentId!.trim(),
        },
      );
      if (response.session == null) {
        return const RegistrationResult(requireEmailVerification: true);
      }
      return RegistrationResult(
        session: await _responseForSession(response.session),
      );
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<void> signInWithGoogle() async {
    try {
      final launched = await _client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: _authRedirect,
      );
      if (!launched) {
        throw const AppException(
          'Google Sign-In was cancelled or could not start.',
        );
      }
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<AuthResponse> verifyEmail({required String email}) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AppException(
        'Open the verification link in your email, then return to this app.',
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
    return _responseForSession(_client.auth.currentSession);
  }

  @override
  Future<AuthResponse> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    try {
      final response = await _client.auth.verifyOTP(
        email: email.trim(),
        token: token.trim(),
        type: OtpType.signup,
      );
      return await _responseForSession(
        response.session ?? _client.auth.currentSession,
      );
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<void> resendVerificationEmail({required String email}) async {
    try {
      await _client.auth.resend(
        type: OtpType.signup,
        email: email.trim(),
        emailRedirectTo: _authRedirect,
      );
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    try {
      // Uses Supabase's Recovery OTP template ({{ .Token }}) without a reset link.
      await _client.auth.resetPasswordForEmail(email.trim());
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<void> verifyPasswordResetOtp({
    required String email,
    required String token,
  }) async {
    try {
      final response = await _client.auth.verifyOTP(
        email: email.trim(),
        token: token.trim(),
        type: OtpType.recovery,
      );
      if (response.session == null && _client.auth.currentSession == null) {
        throw const AppException(
          'Unable to verify the code. Please request a new verification code.',
        );
      }
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<void> updatePassword({required String password}) async {
    try {
      if (_client.auth.currentSession == null) {
        throw const AppException(
          'Verify your 6-digit recovery code before choosing a new password.',
        );
      }
      await _client.auth.updateUser(UserAttributes(password: password));
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<void> syncUserProfile(UserModel user) async {
    await _client
        .from('profiles')
        .update({
          'name': user.name,
          'email': user.email,
          'username': user.username,
          'student_id': user.studentId,
          'avatar_url': user.avatarUrl,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', user.id);
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    try {
      return await _profileForUser(user).timeout(const Duration(seconds: 8));
    } catch (_) {
      return _fallbackUserFromAuthUser(user);
    }
  }

  @override
  Stream<UserModel?> authStateChanges() {
    return _client.auth.onAuthStateChange.asyncExpand((state) async* {
      final user = state.session?.user;
      if (user == null) {
        yield null;
        return;
      }
      yield _fallbackUserFromAuthUser(user);
      try {
        yield await _profileForUser(user).timeout(const Duration(seconds: 8));
      } catch (_) {
        // Keep the session-derived user if profile fetch fails or times out.
      }
    });
  }

  @override
  Future<void> logout() => _client.auth.signOut();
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
