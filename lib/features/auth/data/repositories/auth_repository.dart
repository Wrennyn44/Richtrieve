import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../../../../core/error/exceptions.dart';
import '../../../../shared/models/user_model.dart';
import '../models/auth_response.dart';

class PkcePair {
  final String codeVerifier;
  final String codeChallenge;

  const PkcePair({required this.codeVerifier, required this.codeChallenge});

  factory PkcePair.generate() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final verifier = base64UrlEncode(bytes).replaceAll('=', '');
    final digest = sha256.convert(utf8.encode(verifier));
    final challenge = base64UrlEncode(digest.bytes).replaceAll('=', '');
    return PkcePair(codeVerifier: verifier, codeChallenge: challenge);
  }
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
    String? username,
    String? studentId,
  });

  Future<AuthResponse> verifyEmail({required String email});

  Future<void> resendVerificationEmail({required String email});

  Future<void> sendPasswordResetEmail({required String email});

  Future<void> syncUserProfile(UserModel user);

  Future<String> getGoogleAuthUrl({
    required String redirectUri,
    required String codeChallenge,
  });

  Future<AuthResponse> exchangeOAuthCode({
    required String code,
    required String codeVerifier,
  });

  Future<AuthResponse> signInWithGoogle();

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
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  Future<void> _writeUserProfile(
    String userId,
    Map<String, dynamic> profile, {
    String? oldUsernameLower,
  }) async {
    final batch = _firestore.batch();
    batch.set(_users.doc(userId), profile, SetOptions(merge: true));

    final username = profile['usernameLower'];
    final email = profile['email'];
    if (username is String && username.isNotEmpty && email is String) {
      batch.set(_firestore.collection('username_directory').doc(username), {
        'uid': userId,
        'email': email,
      }, SetOptions(merge: true));
      if (oldUsernameLower != null && oldUsernameLower != username) {
        batch.delete(
          _firestore.collection('username_directory').doc(oldUsernameLower),
        );
      }
    }

    await batch.commit().timeout(const Duration(seconds: 5));
  }

  AppException _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return AppException('Invalid email/username or password.');
      case 'invalid-email':
        return AppException('Please enter a valid email address.');
      case 'email-already-in-use':
        return AppException('An account already exists with that email.');
      case 'weak-password':
        return AppException('Password must be at least 6 characters.');
      case 'too-many-requests':
        return AppException('Too many attempts. Please try again shortly.');
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
        return AppException('Google Sign-In was cancelled.');
      default:
        return AppException(e.message ?? 'Authentication failed.');
    }
  }

  Future<String> _resolveEmail(String identifier) async {
    final trimmed = identifier.trim();
    if (trimmed.contains('@')) return trimmed;

    final username = await _firestore
        .collection('username_directory')
        .doc(trimmed.toLowerCase())
        .get();
    final email = username.data()?['email'] as String?;
    if (email != null && email.isNotEmpty) return email;

    throw AppException('No account found for username "$trimmed".');
  }

  Future<UserModel> _syncUserDoc(
    User firebaseUser, {
    String? nameOverride,
    String? username,
    String? studentId,
  }) async {
    final docRef = _users.doc(firebaseUser.uid);
    Map<String, dynamic>? existingData;
    var docExists = false;
    try {
      final existing = await docRef.get().timeout(const Duration(seconds: 3));
      docExists = existing.exists;
      existingData = existing.data();
    } catch (_) {
      // Firestore may be unavailable or restricted; fall back to FirebaseAuth data.
    }

    final resolvedName = (nameOverride?.trim().isNotEmpty ?? false)
        ? nameOverride!.trim()
        : (existingData?['name'] as String?) ??
              (firebaseUser.displayName?.trim().isNotEmpty == true
                  ? firebaseUser.displayName!.trim()
                  : (firebaseUser.email?.split('@').first ?? 'Campus Student'));
    final resolvedEmail =
        firebaseUser.email ?? (existingData?['email'] as String? ?? '');
    final resolvedUsername = (username?.trim().isNotEmpty ?? false)
        ? username!.trim()
        : existingData?['username'] as String?;
    final resolvedStudentId = (studentId?.trim().isNotEmpty ?? false)
        ? studentId!.trim()
        : existingData?['studentId'] as String?;

    final payload = <String, dynamic>{
      'id': firebaseUser.uid,
      'name': resolvedName,
      'email': resolvedEmail,
      if (!docExists && existingData?['role'] == null) 'role': 'Student',
      if (resolvedUsername != null && resolvedUsername.isNotEmpty) ...{
        'username': resolvedUsername,
        'usernameLower': resolvedUsername.toLowerCase(),
      },
      if (resolvedStudentId != null && resolvedStudentId.isNotEmpty)
        'studentId': resolvedStudentId,
      if (firebaseUser.photoURL != null) 'avatarUrl': firebaseUser.photoURL,
      if (!docExists) ...{
        'itemsReportedCount': 0,
        'itemsFoundCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
      },
      'updatedAt': FieldValue.serverTimestamp(),
    };

    try {
      await _writeUserProfile(
        firebaseUser.uid,
        payload,
        oldUsernameLower: existingData?['usernameLower'] as String?,
      );
    } catch (_) {
      // Allow Firebase Auth session to succeed even if Firestore rules/db
      // are not yet provisioned for client writes.
    }

    return UserModel(
      id: firebaseUser.uid,
      name: resolvedName,
      email: resolvedEmail,
      username: resolvedUsername,
      studentId: resolvedStudentId,
      avatarUrl: firebaseUser.photoURL ?? existingData?['avatarUrl'] as String?,
      itemsReportedCount: existingData?['itemsReportedCount'] as int? ?? 0,
      itemsFoundCount: existingData?['itemsFoundCount'] as int? ?? 0,
    );
  }

  @override
  Future<AuthResponse> login({
    required String identifier,
    required String password,
  }) async {
    try {
      final email = await _resolveEmail(identifier);
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw AppException('Unable to sign in. Please try again.');
      }
      final token = await firebaseUser.getIdToken() ?? '';
      final userModel = await _syncUserDoc(firebaseUser);
      return AuthResponse(token: token, user: userModel);
    } on FirebaseAuthException catch (e) {
      throw _mapAuthError(e);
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
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw AppException('Unable to create account. Please try again.');
      }
      final resolvedName = name.trim();
      final resolvedUsername = username?.trim();
      final resolvedStudentId = studentId?.trim();
      final userModel = UserModel(
        id: firebaseUser.uid,
        name: resolvedName,
        email: firebaseUser.email ?? email.trim(),
        username: resolvedUsername?.isNotEmpty == true
            ? resolvedUsername
            : null,
        studentId: resolvedStudentId?.isNotEmpty == true
            ? resolvedStudentId
            : null,
        avatarUrl: firebaseUser.photoURL,
      );
      final token =
          await firebaseUser.getIdToken().timeout(
            const Duration(seconds: 3),
            onTimeout: () => null,
          ) ??
          '';
      var profileSyncPending = false;
      try {
        await _writeUserProfile(firebaseUser.uid, {
          'id': firebaseUser.uid,
          'name': resolvedName,
          'email': userModel.email,
          'role': 'Student',
          if (userModel.username != null) ...{
            'username': userModel.username,
            'usernameLower': userModel.username!.toLowerCase(),
          },
          if (userModel.studentId != null) 'studentId': userModel.studentId,
          if (userModel.avatarUrl != null) 'avatarUrl': userModel.avatarUrl,
          'itemsReportedCount': 0,
          'itemsFoundCount': 0,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {
        profileSyncPending = true;
      }

      return RegistrationResult(
        session: AuthResponse(token: token, user: userModel),
        profileSyncPending: profileSyncPending,
      );
    } on FirebaseAuthException catch (e) {
      throw _mapAuthError(e);
    }
  }

  @override
  Future<AuthResponse> signInWithGoogle() async {
    try {
      final provider = GoogleAuthProvider();
      final credential = kIsWeb
          ? await _auth.signInWithPopup(provider)
          : await _auth.signInWithProvider(provider);
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw AppException('Google Sign-In did not return a user.');
      }
      final token = await firebaseUser.getIdToken() ?? '';
      final userModel = await _syncUserDoc(firebaseUser);
      return AuthResponse(token: token, user: userModel);
    } on FirebaseAuthException catch (e) {
      throw _mapAuthError(e);
    }
  }

  @override
  Future<AuthResponse> verifyEmail({required String email}) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw AppException('Sign in first to verify your email.');
    }
    try {
      await user.reload();
      final refreshed = _auth.currentUser ?? user;
      if (refreshed.email?.trim().toLowerCase() != email.trim().toLowerCase()) {
        throw AppException('The signed-in account does not match this email.');
      }
      if (!refreshed.emailVerified) {
        throw AppException(
          'Email is not verified yet. Open the verification link in your inbox '
          'and try again.',
        );
      }
      final token = await refreshed.getIdToken() ?? '';
      final model = await _syncUserDoc(refreshed);
      return AuthResponse(token: token, user: model);
    } on FirebaseAuthException catch (e) {
      throw _mapAuthError(e);
    }
  }

  @override
  Future<void> resendVerificationEmail({required String email}) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw AppException('Sign in first to request a verification email.');
    }
    if (user.email?.trim().toLowerCase() != email.trim().toLowerCase()) {
      throw AppException('The signed-in account does not match this email.');
    }
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw _mapAuthError(e);
    }
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') return;
      throw _mapAuthError(e);
    }
  }

  @override
  Future<void> syncUserProfile(UserModel user) async {
    await _writeUserProfile(user.id, {
      'id': user.id,
      'name': user.name,
      'email': user.email,
      if (user.username != null && user.username!.isNotEmpty) ...{
        'username': user.username,
        'usernameLower': user.username!.toLowerCase(),
      },
      if (user.studentId != null && user.studentId!.isNotEmpty)
        'studentId': user.studentId,
      if (user.avatarUrl != null) 'avatarUrl': user.avatarUrl,
      'itemsReportedCount': FieldValue.increment(0),
      'itemsFoundCount': FieldValue.increment(0),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<String> getGoogleAuthUrl({
    required String redirectUri,
    required String codeChallenge,
  }) async {
    return '';
  }

  @override
  Future<AuthResponse> exchangeOAuthCode({
    required String code,
    required String codeVerifier,
  }) async {
    return signInWithGoogle();
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    return UserModel(
      id: user.uid,
      name: user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : (user.email?.split('@').first ?? 'Campus Student'),
      email: user.email ?? '',
      avatarUrl: user.photoURL,
    );
  }

  @override
  Stream<UserModel?> authStateChanges() {
    return _auth.authStateChanges().asyncMap((firebaseUser) async {
      if (firebaseUser == null) return null;
      return _syncUserDoc(firebaseUser);
    });
  }

  @override
  Future<void> logout() async {
    await _auth.signOut();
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
  Future<void> resendVerificationEmail({required String email}) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }

  @override
  Future<void> syncUserProfile(UserModel user) async {}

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
  Future<AuthResponse> signInWithGoogle() async {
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
  Future<UserModel?> getCurrentUser() async => null;

  @override
  Stream<UserModel?> authStateChanges() => const Stream.empty();

  @override
  Future<void> logout() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
}
