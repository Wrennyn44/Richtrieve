import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../shared/models/user_model.dart';
import '../models/auth_response.dart';

class PkcePair {
  final String codeVerifier;
  final String codeChallenge;

  const PkcePair({
    required this.codeVerifier,
    required this.codeChallenge,
  });

  factory PkcePair.generate() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final verifier = base64UrlEncode(bytes).replaceAll('=', '');
    final digest = sha256.convert(utf8.encode(verifier));
    final challenge = base64UrlEncode(digest.bytes).replaceAll('=', '');
    return PkcePair(codeVerifier: verifier, codeChallenge: challenge);
  }
}

class RegistrationResult {
  final AuthResponse? session;
  final bool requireEmailVerification;

  const RegistrationResult({
    this.session,
    this.requireEmailVerification = false,
  });
}

abstract class AuthRepository {
  Future<AuthResponse> login({
    required String identifier,
    required String password,
  });

  Future<RegistrationResult> register({
    required String name,
    required String email,
    required String password,
  });

  Future<AuthResponse> verifyEmail({
    required String email,
    required String code,
  });

  Future<void> resendVerificationCode({required String email});

  Future<String> getGoogleAuthUrl({
    required String redirectUri,
    required String codeChallenge,
  });

  Future<AuthResponse> exchangeOAuthCode({
    required String code,
    required String codeVerifier,
  });

  Future<void> logout();
}

class InsForgeAuthRepository implements AuthRepository {
  final ApiClient _client;

  InsForgeAuthRepository(this._client);

  String get _clientType => kIsWeb ? 'web' : 'mobile';

  @override
  Future<AuthResponse> login({
    required String identifier,
    required String password,
  }) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        ApiConstants.login,
        queryParameters: {'client_type': _clientType},
        data: {
          'method': 'password',
          'email': identifier,
          'password': password,
        },
      );
      final auth = _parseAuthResponse(response.data ?? const {});
      _client.setAccessToken(auth.token);
      return auth;
    } on DioException catch (e) {
      throw _unwrapException(e);
    }
  }

  @override
  Future<RegistrationResult> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        ApiConstants.register,
        queryParameters: {'client_type': _clientType},
        data: {
          'name': name,
          'email': email,
          'password': password,
        },
      );
      final data = response.data ?? const {};
      final requireVerification = data['requireEmailVerification'] == true;
      final accessToken = data['accessToken'] as String?;
      if (accessToken == null || accessToken.isEmpty) {
        return RegistrationResult(
          requireEmailVerification: requireVerification,
        );
      }
      final auth = _parseAuthResponse(data);
      _client.setAccessToken(auth.token);
      return RegistrationResult(
        session: auth,
        requireEmailVerification: requireVerification,
      );
    } on DioException catch (e) {
      throw _unwrapException(e);
    }
  }

  @override
  Future<AuthResponse> verifyEmail({
    required String email,
    required String code,
  }) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        ApiConstants.verifyEmail,
        queryParameters: {'client_type': _clientType},
        data: {
          'email': email,
          'otp': code,
        },
      );
      final auth = _parseAuthResponse(response.data ?? const {});
      _client.setAccessToken(auth.token);
      return auth;
    } on DioException catch (e) {
      throw _unwrapException(e);
    }
  }

  @override
  Future<void> resendVerificationCode({required String email}) async {
    try {
      await _client.post<Map<String, dynamic>>(
        ApiConstants.sendVerification,
        data: {'email': email},
      );
    } on DioException catch (e) {
      throw _unwrapException(e);
    }
  }

  @override
  Future<String> getGoogleAuthUrl({
    required String redirectUri,
    required String codeChallenge,
  }) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        ApiConstants.googleOAuth,
        queryParameters: {
          'redirect_uri': redirectUri,
          'code_challenge': codeChallenge,
          'prompt': 'select_account',
        },
      );
      final authUrl = response.data?['authUrl'] as String?;
      if (authUrl == null || authUrl.isEmpty) {
        throw const ServerException('Missing authUrl from InsForge OAuth');
      }
      return authUrl;
    } on DioException catch (e) {
      throw _unwrapException(e);
    }
  }

  @override
  Future<AuthResponse> exchangeOAuthCode({
    required String code,
    required String codeVerifier,
  }) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        ApiConstants.oauthExchange,
        queryParameters: {'client_type': _clientType},
        data: {
          'code': code,
          'code_verifier': codeVerifier,
        },
      );
      final auth = _parseAuthResponse(response.data ?? const {});
      _client.setAccessToken(auth.token);
      return auth;
    } on DioException catch (e) {
      throw _unwrapException(e);
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _client.post<void>(ApiConstants.logout);
    } on DioException {
      // Clear local token even if server logout fails.
    } finally {
      _client.setAccessToken(null);
    }
  }

  AuthResponse _parseAuthResponse(Map<String, dynamic> data) {
    final token = (data['accessToken'] ?? data['token']) as String?;
    final rawUser = data['user'] as Map<String, dynamic>?;
    if (token == null || rawUser == null) {
      throw const ServerException('Invalid authentication response from server');
    }
    final profile = rawUser['profile'] as Map<String, dynamic>?;
    final email = (rawUser['email'] as String?) ?? '';
    final name = (profile?['name'] as String?) ??
        (rawUser['name'] as String?) ??
        (email.contains('@') ? email.split('@').first : 'User');
    final avatarUrl =
        (profile?['avatar_url'] as String?) ?? (rawUser['avatarUrl'] as String?);

    return AuthResponse(
      token: token,
      user: UserModel(
        id: (rawUser['id'] as String?) ?? '',
        name: name,
        email: email,
        avatarUrl: avatarUrl,
      ),
    );
  }

  AppException _unwrapException(DioException e) {
    if (e.error is AppException) {
      return e.error! as AppException;
    }
    return AppException(e.message ?? 'Authentication failed');
  }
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
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return RegistrationResult(
      session: AuthResponse(
        token: 'fake_jwt_token',
        user: UserModel(id: 'user_2', name: name, email: email),
      ),
    );
  }

  @override
  Future<AuthResponse> verifyEmail({
    required String email,
    required String code,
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
  Future<void> resendVerificationCode({required String email}) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }

  @override
  Future<String> getGoogleAuthUrl({
    required String redirectUri,
    required String codeChallenge,
  }) async {
    return 'https://accounts.google.com/o/oauth2/v2/auth';
  }

  @override
  Future<AuthResponse> exchangeOAuthCode({
    required String code,
    required String codeVerifier,
  }) async {
    return const AuthResponse(
      token: 'fake_google_jwt_token',
      user: UserModel(
        id: 'user_google',
        name: 'Google User',
        email: 'user@gmail.com',
      ),
    );
  }

  @override
  Future<void> logout() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
}
