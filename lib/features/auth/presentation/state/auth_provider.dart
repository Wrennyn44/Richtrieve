import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../shared/models/user_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/services/oauth_platform_helper.dart' as oauth_helper;

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return InsForgeAuthRepository(ref.watch(apiClientProvider));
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

  AuthNotifier(this._repository) : super(const AuthState());

  String _formatError(Object e) {
    if (e is AppException) return e.message;
    return e.toString().replaceFirst('Exception: ', '');
  }

  Future<void> login(String identifier, String password) async {
    state = state.copyWith(isLoading: true, error: null, infoMessage: null);
    try {
      final response = await _repository.login(
        identifier: identifier,
        password: password,
      );
      state = state.copyWith(isLoading: false, user: response.user);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _formatError(e));
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, error: null, infoMessage: null);
    try {
      final result = await _repository.register(
        name: name,
        email: email,
        password: password,
      );
      if (result.session != null) {
        state = state.copyWith(isLoading: false, user: result.session!.user);
      } else {
        state = state.copyWith(
          isLoading: false,
          infoMessage:
              'Account created! Enter the 6-digit code sent to your email.',
        );
      }
    } catch (e) {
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
      state = state.copyWith(isLoading: false, user: response.user);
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
      final pkce = PkcePair.generate();
      oauth_helper.saveCodeVerifier(pkce.codeVerifier);
      final authUrl = await _repository.getGoogleAuthUrl(
        redirectUri: oauth_helper.getOAuthRedirectUri(),
        codeChallenge: pkce.codeChallenge,
      );
      final launched = oauth_helper.launchOAuthUrl(authUrl);
      if (!launched) {
        state = state.copyWith(
          isLoading: false,
          error: 'Google Sign-In redirect is only supported in web browsers in this build.',
        );
      }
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
