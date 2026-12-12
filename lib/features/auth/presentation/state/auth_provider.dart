import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../shared/models/user_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/services/oauth_platform_helper.dart' as oauth_helper;

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (Firebase.apps.isEmpty) {
    return FakeAuthRepository();
  }
  return FirebaseAuthRepository();
});

class AuthState {
  final bool isLoading;
  final UserModel? user;
  final String? error;
  final String? infoMessage;

  const AuthState({
    this.isLoading = false,
    this.user,
    this.error,
    this.infoMessage,
  });

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    bool? isLoading,
    UserModel? user,
    String? error,
    String? infoMessage,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      user: user ?? this.user,
      error: error,
      infoMessage: infoMessage,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;
  StreamSubscription<UserModel?>? _authSub;

  AuthNotifier(this._repository) : super(const AuthState()) {
    _authSub = _repository.authStateChanges().listen((user) async {
      if (state.isLoading) return;
      if (user == null) {
        if (state.user != null) {
          state = const AuthState();
        }
        return;
      }
      final hydrated = await _hydrateUserMeta(user);
      if (state.isLoading) return;
      state = state.copyWith(user: hydrated, error: state.error);
    });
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
    state = state.copyWith(isLoading: true, error: null, infoMessage: null);
    try {
      final response = await _repository.login(
        identifier: identifier,
        password: password,
      );
      final user = await _hydrateUserMeta(response.user);
      state = state.copyWith(isLoading: false, user: user);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _formatError(e));
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    String? username,
    String? studentId,
  }) async {
    state = state.copyWith(isLoading: true, error: null, infoMessage: null);
    try {
      await _saveUserMeta(
        email: email,
        username: username,
        studentId: studentId,
      );
      final result = await _repository.register(
        name: name,
        email: email,
        password: password,
        username: username,
        studentId: studentId,
      );
      if (result.session != null) {
        final user = await _hydrateUserMeta(result.session!.user);
        state = state.copyWith(isLoading: false, user: user);
      } else {
        state = state.copyWith(
          isLoading: false,
          infoMessage:
              'Account created! Enter the 6-digit code sent to your email.',
        );
      }
    } catch (e) {
      try {
        final currentUser = await _repository.getCurrentUser();
        if (currentUser != null &&
            currentUser.email.trim().toLowerCase() ==
                email.trim().toLowerCase()) {
          final user = await _hydrateUserMeta(currentUser);
          state = state.copyWith(isLoading: false, user: user);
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
    }
  }

  Future<bool> verifyEmail({
    required String email,
    required String code,
  }) async {
    state = state.copyWith(isLoading: true, error: null, infoMessage: null);
    try {
      final response = await _repository.verifyEmail(email: email, code: code);
      final user = await _hydrateUserMeta(response.user);
      state = state.copyWith(isLoading: false, user: user);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _formatError(e));
      return false;
    }
  }

  Future<bool> resendVerificationCode({required String email}) async {
    state = state.copyWith(isLoading: true, error: null, infoMessage: null);
    try {
      await _repository.resendVerificationCode(email: email);
      state = state.copyWith(
        isLoading: false,
        infoMessage: 'Verification code sent to $email.',
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _formatError(e));
      return false;
    }
  }

  Future<void> signInWithGoogle() async {
    state = state.copyWith(isLoading: true, error: null, infoMessage: null);
    try {
      final response = await _repository.signInWithGoogle();
      final user = await _hydrateUserMeta(response.user);
      state = state.copyWith(isLoading: false, user: user);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _formatError(e));
    }
  }

  Future<bool> handleOAuthCallbackIfPresent() async {
    final oauthError = oauth_helper.readOAuthErrorFromUrl();
    if (oauthError != null && oauthError.isNotEmpty) {
      oauth_helper.takeCodeVerifier();
      oauth_helper.clearOAuthParamsFromUrl();
      state = state.copyWith(
        isLoading: false,
        error: 'Google Sign-In failed: $oauthError',
      );
      return false;
    }

    final code = oauth_helper.readOAuthCodeFromUrl();
    if (code == null || code.isEmpty) return false;

    final verifier = oauth_helper.takeCodeVerifier();
    oauth_helper.clearOAuthParamsFromUrl();
    if (verifier == null || verifier.isEmpty) {
      state = state.copyWith(
        isLoading: false,
        error: 'Google Sign-In session expired. Please try again.',
      );
      return false;
    }

    state = state.copyWith(isLoading: true, error: null, infoMessage: null);
    try {
      final response = await _repository.exchangeOAuthCode(
        code: code,
        codeVerifier: verifier,
      );
      state = state.copyWith(isLoading: false, user: response.user);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _formatError(e));
      return false;
    }
  }

  Future<void> logout() async {
    await _repository.logout();
    state = const AuthState();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(authRepositoryProvider));
});
