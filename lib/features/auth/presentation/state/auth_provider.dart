import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../shared/models/user_model.dart';
import '../../data/repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return SupabaseAuthRepository();
});

class AuthState {
  final bool isLoading;
  final UserModel? user;
  final String? error;
  final String? infoMessage;
  final bool profileSyncPending;
  final bool recoveryVerified;
  final bool recoverySessionValid;
  final String? recoveryEmail;
  final String? recoveryUserId;
  final String? pendingVerificationEmail;

  const AuthState({
    this.isLoading = false,
    this.user,
    this.error,
    this.infoMessage,
    this.profileSyncPending = false,
    this.recoveryVerified = false,
    this.recoverySessionValid = false,
    this.recoveryEmail,
    this.recoveryUserId,
    this.pendingVerificationEmail,
  });

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    bool? isLoading,
    UserModel? user,
    String? error,
    String? infoMessage,
    bool? profileSyncPending,
    bool? recoveryVerified,
    bool? recoverySessionValid,
    String? recoveryEmail,
    String? recoveryUserId,
    String? pendingVerificationEmail,
    bool clearRecoveryEmail = false,
    bool clearRecovery = false,
    bool clearRecoveryAuthorization = false,
    bool clearPendingVerificationEmail = false,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      user: user ?? this.user,
      error: error,
      infoMessage: infoMessage,
      profileSyncPending: profileSyncPending ?? this.profileSyncPending,
      recoveryVerified: (clearRecovery || clearRecoveryAuthorization)
          ? false
          : (recoveryVerified ?? this.recoveryVerified),
      recoverySessionValid: (clearRecovery || clearRecoveryAuthorization)
          ? false
          : (recoverySessionValid ?? this.recoverySessionValid),
      recoveryEmail: clearRecovery
          ? null
          : (clearRecoveryEmail ? null : (recoveryEmail ?? this.recoveryEmail)),
      recoveryUserId: (clearRecovery || clearRecoveryAuthorization)
          ? null
          : (recoveryUserId ?? this.recoveryUserId),
      pendingVerificationEmail: clearPendingVerificationEmail
          ? null
          : (pendingVerificationEmail ?? this.pendingVerificationEmail),
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;
  StreamSubscription<UserModel?>? _authSub;

  AuthNotifier(this._repository) : super(const AuthState()) {
    _authSub = _repository.authStateChanges().listen(
      (user) async {
        if (state.isLoading) return;
        if (user == null) {
          if (state.recoveryVerified && !_repository.isRecoverySessionValid) {
            state = state.copyWith(clearRecovery: true);
          }
          if (state.user != null) {
            state = const AuthState();
          }
          return;
        }
        if (state.recoveryUserId != null &&
            !_repository.isRecoverySessionValid) {
          state = state.copyWith(clearRecovery: true);
        }
        final hydrated = await _hydrateUserMeta(user);
        if (state.isLoading) return;
        state = state.copyWith(user: hydrated, error: state.error);
        unawaited(_syncPendingProfileInBackground(hydrated));
      },
      onError: (Object error, StackTrace stackTrace) {
        state = state.copyWith(isLoading: false, error: _formatError(error));
      },
    );
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  String _formatError(Object e) {
    if (e is AppException) return e.message;
    return e.toString().replaceFirst('Exception: ', '');
  }

  Future<void> _saveUserMeta({
    required String email,
    String? username,
    String? studentId,
  }) async {
    final cleanUsername = username?.trim();
    final cleanStudentId = studentId?.trim();
    if ((cleanUsername == null || cleanUsername.isEmpty) &&
        (cleanStudentId == null || cleanStudentId.isEmpty)) {
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'user_meta_${email.trim().toLowerCase()}',
        jsonEncode({
          if (cleanUsername != null && cleanUsername.isNotEmpty)
            'username': cleanUsername,
          if (cleanStudentId != null && cleanStudentId.isNotEmpty)
            'studentId': cleanStudentId,
        }),
      );
    } catch (_) {}
  }

  String _profileSyncKey(String email) =>
      'profile_sync_pending_${email.trim().toLowerCase()}';

  Future<void> _setProfileSyncPending(String email, bool pending) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _profileSyncKey(email);
      if (pending) {
        await prefs.setBool(key, true);
      } else {
        await prefs.remove(key);
      }
    } catch (_) {}
  }

  Future<bool> _hasPendingProfileSync(String email) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_profileSyncKey(email)) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _retryPendingProfileSync(UserModel user) async {
    if (!await _hasPendingProfileSync(user.email)) return false;
    try {
      await _repository
          .syncUserProfile(user)
          .timeout(const Duration(seconds: 8));
      await _setProfileSyncPending(user.email, false);
      return false;
    } catch (_) {
      return true;
    }
  }

  Future<void> _syncPendingProfileInBackground(UserModel user) async {
    final profileSyncPending = await _retryPendingProfileSync(user);
    if (!mounted || state.isLoading || state.user?.id != user.id) return;
    if (profileSyncPending) {
      state = state.copyWith(
        profileSyncPending: true,
        infoMessage:
            'Your profile is still waiting to sync. We will retry when you '
            'sign in again.',
        error: state.error,
      );
    }
  }

  Future<UserModel> _hydrateUserMeta(UserModel user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(
        'user_meta_${user.email.trim().toLowerCase()}',
      );
      if (raw == null || raw.isEmpty) return user;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return user.copyWith(
        username: (user.username?.isNotEmpty ?? false)
            ? user.username
            : map['username'] as String?,
        studentId: (user.studentId?.isNotEmpty ?? false)
            ? user.studentId
            : map['studentId'] as String?,
      );
    } catch (_) {
      return user;
    }
  }

  Future<void> login(String identifier, String password) async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, error: null, infoMessage: null);
    try {
      final response = await _repository.login(
        identifier: identifier,
        password: password,
      );
      final user = await _hydrateUserMeta(response.user);
      final profileSyncPending = await _retryPendingProfileSync(user);
      state = state.copyWith(
        isLoading: false,
        user: user,
        profileSyncPending: profileSyncPending,
        infoMessage: profileSyncPending
            ? 'You are signed in, but your profile is still waiting to sync. '
                  'Please try signing in again later.'
            : null,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _formatError(e));
    } finally {
      if (state.isLoading) {
        state = state.copyWith(
          isLoading: false,
          error: state.error,
          infoMessage: state.infoMessage,
        );
      }
    }
  }

  Future<bool> sendPasswordResetEmail({required String email}) async {
    if (state.isLoading) return false;
    final cleanEmail = email.trim();
    state = state.copyWith(
      isLoading: true,
      error: null,
      infoMessage: null,
      clearRecoveryAuthorization: true,
      recoveryEmail: cleanEmail,
    );
    try {
      await _repository.sendPasswordResetEmail(email: cleanEmail);
      state = state.copyWith(
        recoveryEmail: cleanEmail,
        recoveryVerified: false,
        recoverySessionValid: false,
        recoveryUserId: null,
        infoMessage:
            'If an account exists for this email, a 6-digit password reset code '
            'request was accepted.',
      );
      return true;
    } catch (e) {
      state = state.copyWith(error: _formatError(e));
      return false;
    } finally {
      if (state.isLoading) {
        state = state.copyWith(
          isLoading: false,
          error: state.error,
          infoMessage: state.infoMessage,
        );
      }
    }
  }

  Future<bool> verifyPasswordResetOtp({
    required String email,
    required String token,
  }) async {
    if (state.isLoading) return false;
    final cleanEmail = email.trim();
    state = state.copyWith(
      isLoading: true,
      error: null,
      clearRecoveryAuthorization: true,
      recoveryEmail: cleanEmail,
    );
    try {
      await _repository.verifyPasswordResetOtp(
        email: cleanEmail,
        token: token.trim(),
      );
      final recoveryUserId = _repository.recoveryUserId;
      if (recoveryUserId == null || !_repository.isRecoverySessionValid) {
        state = state.copyWith(
          isLoading: false,
          clearRecovery: true,
          error: 'The recovery session is no longer valid.',
        );
        return false;
      }
      state = state.copyWith(
        isLoading: false,
        recoveryVerified: true,
        recoverySessionValid: true,
        recoveryEmail: cleanEmail,
        recoveryUserId: recoveryUserId,
        infoMessage: 'Recovery code verified.',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        recoveryVerified: false,
        recoverySessionValid: false,
        recoveryUserId: null,
        error: _formatError(e),
      );
      return false;
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    String? username,
    String? studentId,
  }) async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, error: null, infoMessage: null);
    try {
      final result = await _repository.register(
        name: name,
        email: email,
        password: password,
        username: username,
        studentId: studentId,
      );
      if (result.session != null) {
        final user = await _hydrateUserMeta(result.session!.user);
        await _saveUserMeta(
          email: email,
          username: username,
          studentId: studentId,
        );
        await _setProfileSyncPending(email, result.profileSyncPending);
        state = state.copyWith(
          isLoading: false,
          user: user,
          profileSyncPending: result.profileSyncPending,
          infoMessage: result.profileSyncPending
              ? 'Your account was created, but its profile could not be saved. '
                    'We will retry when you sign in again.'
              : 'Your account was created successfully.',
        );
      } else if (result.requireEmailVerification) {
        await _saveUserMeta(
          email: email,
          username: username,
          studentId: studentId,
        );
        await _setProfileSyncPending(email, result.profileSyncPending);
        state = state.copyWith(
          isLoading: false,
          pendingVerificationEmail: email.trim(),
          infoMessage: 'Account created! Enter the verification code sent to your email.',
        );
      } else {
        await _saveUserMeta(
          email: email,
          username: username,
          studentId: studentId,
        );
        await _setProfileSyncPending(email, result.profileSyncPending);
        state = state.copyWith(
          isLoading: false,
          profileSyncPending: result.profileSyncPending,
          infoMessage:
              'Account created! Open the verification link sent to your email.',
        );
      }
    } catch (e) {
      try {
        final currentUser = await _repository.getCurrentUser();
        if (currentUser != null &&
            currentUser.email.trim().toLowerCase() ==
                email.trim().toLowerCase()) {
          final user = await _hydrateUserMeta(
            currentUser.copyWith(
              name: name.trim(),
              username: username?.trim(),
              studentId: studentId?.trim(),
            ),
          );
          await _saveUserMeta(
            email: email,
            username: username,
            studentId: studentId,
          );
          await _setProfileSyncPending(email, true);
          state = state.copyWith(
            isLoading: false,
            user: user,
            profileSyncPending: true,
            infoMessage:
                'Your account was created, but its profile could not be '
                'confirmed. We will retry when you sign in again.',
          );
          return;
        }
      } catch (recoveryError) {
        state = state.copyWith(
          isLoading: false,
          error:
              '${_formatError(e)} Unable to confirm the signed-in account: '
              '${_formatError(recoveryError)}',
        );
        return;
      }
      state = state.copyWith(isLoading: false, error: _formatError(e));
    } finally {
      if (state.isLoading) {
        state = state.copyWith(
          isLoading: false,
          error: state.error,
          infoMessage: state.infoMessage,
        );
      }
    }
  }

  Future<bool> verifyEmail({required String email}) async {
    if (state.isLoading) return false;
    state = state.copyWith(isLoading: true, error: null, infoMessage: null);
    try {
      final response = await _repository.verifyEmail(email: email);
      final user = await _hydrateUserMeta(response.user);
      state = state.copyWith(isLoading: false, user: user);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _formatError(e));
      return false;
    } finally {
      if (state.isLoading) {
        state = state.copyWith(
          isLoading: false,
          error: state.error,
          infoMessage: state.infoMessage,
        );
      }
    }
  }

  Future<bool> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    if (state.isLoading) return false;
    state = state.copyWith(isLoading: true, error: null, infoMessage: null);
    try {
      final response = await _repository.verifyEmailOtp(
        email: email,
        token: token,
      );
      final user = await _hydrateUserMeta(response.user);
      state = state.copyWith(isLoading: false, user: user);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _formatError(e));
      return false;
    }
  }

  Future<bool> resendVerificationEmail({required String email}) async {
    if (state.isLoading) return false;
    state = state.copyWith(isLoading: true, error: null, infoMessage: null);
    try {
      await _repository.resendVerificationEmail(email: email);
      state = state.copyWith(
        isLoading: false,
        infoMessage: 'Verification link sent to $email.',
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _formatError(e));
      return false;
    } finally {
      if (state.isLoading) {
        state = state.copyWith(
          isLoading: false,
          error: state.error,
          infoMessage: state.infoMessage,
        );
      }
    }
  }

  Future<void> signInWithGoogle() async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, error: null, infoMessage: null);
    try {
      await _repository.signInWithGoogle();
      final currentUser = await _repository.getCurrentUser();
      if (currentUser == null) {
        state = state.copyWith(isLoading: false);
      } else {
        final user = await _hydrateUserMeta(currentUser);
        state = state.copyWith(isLoading: false, user: user);
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _formatError(e));
    } finally {
      if (state.isLoading) {
        state = state.copyWith(
          isLoading: false,
          error: state.error,
          infoMessage: state.infoMessage,
        );
      }
    }
  }

  Future<bool> updatePassword({required String password}) async {
    if (state.isLoading) return false;
    state = state.copyWith(isLoading: true, error: null, infoMessage: null);
    try {
      await _repository.updatePassword(password: password);
      state = state.copyWith(
        isLoading: false,
        clearRecovery: true,
        infoMessage: 'Your password has been updated.',
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _formatError(e));
      return false;
    }
  }

  Future<void> clearRecoverySession() async {
    try {
      await _repository.logout();
    } catch (_) {
      // Ignore signOut errors after password reset; state is cleared below.
    }
    state = const AuthState();
  }

  Future<bool> handleOAuthCallbackIfPresent() async {
    try {
      final currentUser = await _repository.getCurrentUser();
      if (currentUser == null) return false;
      final user = await _hydrateUserMeta(currentUser);
      state = state.copyWith(isLoading: false, user: user, error: null);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _formatError(e));
      return false;
    }
  }

  Future<void> logout() async {
    try {
      await _repository.logout();
      state = const AuthState();
    } catch (e) {
      state = state.copyWith(error: _formatError(e));
      rethrow;
    }
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(authRepositoryProvider));
});
