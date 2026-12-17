import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_app/features/auth/data/models/auth_response.dart';
import 'package:my_app/features/auth/data/repositories/auth_repository.dart';
import 'package:my_app/features/auth/presentation/screens/login_screen.dart';
import 'package:my_app/features/auth/presentation/screens/register_screen.dart';
import 'package:my_app/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:my_app/features/auth/presentation/screens/verify_email_screen.dart';
import 'package:my_app/features/auth/presentation/state/auth_provider.dart';
import 'package:my_app/features/auth/presentation/widgets/forgot_password_otp_dialog.dart';
import 'package:my_app/shared/models/user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('login screen renders on a phone-sized viewport', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        ],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.text('Report as Guest'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('registration screen renders on a narrow viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        ],
        child: const MaterialApp(home: RegisterScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Student ID'), findsOneWidget);
    expect(find.textContaining('Create Account'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('create account shows loading and navigates after completion', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final repository = _DelayedRegistrationRepository();
    final router = GoRouter(
      initialLocation: '/register',
      routes: [
        GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('Home')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Jane');
    await tester.enterText(fields.at(1), 'Doe');
    await tester.enterText(fields.at(2), '12345');
    await tester.enterText(fields.at(3), 'jane@richwell.edu.ph');
    await tester.enterText(fields.at(4), 'different@richwell.edu.ph');
    await tester.enterText(fields.at(5), 'jane_doe');
    await tester.enterText(fields.at(6), 'password123');
    await tester.enterText(fields.at(7), 'password123');

    expect(find.text('One symbol (!@#\$%^&*)'), findsOneWidget);
    expect(find.text('Email addresses do not match'), findsOneWidget);
    expect(find.text('Fair'), findsOneWidget);
    expect(find.text('Password requirements met'), findsNothing);
    final createButton = find.text('Create Account');
    final submitInkWell = find
        .ancestor(of: createButton, matching: find.byType(InkWell))
        .first;
    expect(tester.widget<InkWell>(submitInkWell).onTap, isNull);
    expect(repository.registrationCount, 0);

    await tester.enterText(fields.at(4), 'jane@richwell.edu.ph');
    await tester.enterText(fields.at(6), 'Password1!');
    await tester.enterText(fields.at(7), 'still-not-matching');
    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(tester.widget<InkWell>(submitInkWell).onTap, isNull);
    expect(repository.registrationCount, 0);

    await tester.enterText(fields.at(7), 'Password1!');
    await tester.pumpAndSettle();
    expect(find.text('Strong'), findsOneWidget);
    expect(find.text('Password requirements met'), findsOneWidget);
    expect(
      List.generate(
        fields.evaluate().length,
        (index) =>
            tester.widget<TextFormField>(fields.at(index)).controller?.text,
      ),
      [
        'Jane',
        'Doe',
        '12345',
        'jane@richwell.edu.ph',
        'jane@richwell.edu.ph',
        'jane_doe',
        'Password1!',
        'Password1!',
      ],
    );
    expect(tester.widget<InkWell>(submitInkWell).onTap, isNotNull);

    await tester.ensureVisible(createButton);
    await tester.tap(createButton);
    await tester.pump();

    expect(repository.registrationCount, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repository.completer.complete(
      const RegistrationResult(
        session: AuthResponse(
          token: '',
          user: UserModel(
            id: 'user_3',
            name: 'Jane Doe',
            email: 'jane@richwell.edu.ph',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(repository.registrationCount, 1);
  });

  test('registration keeps a newly created signed-in account after a later '
      'registration step fails', () async {
    final repository = _CreatedAccountRecoveryRepository();
    final notifier = AuthNotifier(repository);
    addTearDown(notifier.dispose);

    await notifier.register(
      name: 'Jane Doe',
      email: 'jane@richwell.edu.ph',
      password: 'password123',
      username: 'jane_doe',
      studentId: '12345',
    );

    expect(notifier.state.isAuthenticated, isTrue);
    expect(notifier.state.user?.email, 'jane@richwell.edu.ph');
    expect(notifier.state.error, isNull);
  });

  test(
    'registration disables duplicate requests and clears loading state',
    () async {
      final repository = _DelayedRegistrationRepository();
      final notifier = AuthNotifier(repository);
      addTearDown(notifier.dispose);

      final registration = notifier.register(
        name: 'Jane Doe',
        email: 'jane@richwell.edu.ph',
        password: 'password123',
      );
      expect(notifier.state.isLoading, isTrue);

      await notifier.register(
        name: 'Jane Doe',
        email: 'jane@richwell.edu.ph',
        password: 'password123',
      );
      expect(repository.registrationCount, 1);

      repository.completer.complete(
        RegistrationResult(
          session: const AuthResponse(
            token: '',
            user: UserModel(
              id: 'user_3',
              name: 'Jane Doe',
              email: 'jane@richwell.edu.ph',
            ),
          ),
          profileSyncPending: true,
        ),
      );
      await registration;

      expect(notifier.state.isLoading, isFalse);
      expect(notifier.state.isAuthenticated, isTrue);
      expect(notifier.state.profileSyncPending, isTrue);
      expect(
        notifier.state.infoMessage,
        contains('profile could not be saved'),
      );
    },
  );

  test(
    'password recovery updates the password on the active session',
    () async {
      final repository = _PasswordUpdateRepository();
      final notifier = AuthNotifier(repository);
      addTearDown(notifier.dispose);

      final updated = await notifier.updatePassword(password: 'new-password');

      expect(updated, isTrue);
      expect(repository.updatedPassword, 'new-password');
      expect(notifier.state.infoMessage, 'Your password has been updated.');
    },
  );

  test('valid recovery OTP establishes authorized recovery state', () async {
    final repository = _RecoverySessionRepository();
    final notifier = AuthNotifier(repository);
    addTearDown(notifier.dispose);

    final verified = await notifier.verifyPasswordResetOtp(
      email: 'student@richwell.edu.ph',
      token: '123456',
    );

    expect(verified, isTrue);
    expect(notifier.state.recoveryVerified, isTrue);
    expect(notifier.state.recoverySessionValid, isTrue);
    expect(notifier.state.recoveryUserId, 'recovery-user');
  });

  test('expired or replaced recovery sessions are rejected', () async {
    final repository = _RecoverySessionRepository();
    repository.expired = true;
    final notifier = AuthNotifier(repository);
    addTearDown(notifier.dispose);

    final verified = await notifier.verifyPasswordResetOtp(
      email: 'student@richwell.edu.ph',
      token: '123456',
    );

    expect(verified, isFalse);
    expect(notifier.state.recoveryVerified, isFalse);
  });

  test('recovery session belonging to another user is rejected', () async {
    final repository = _MismatchedRecoverySessionRepository();
    final notifier = AuthNotifier(repository);
    addTearDown(notifier.dispose);

    final verified = await notifier.verifyPasswordResetOtp(
      email: 'student@richwell.edu.ph',
      token: '123456',
    );

    expect(verified, isFalse);
    expect(notifier.state.recoveryUserId, isNull);
  });

  test('ordinary session cannot use recovery-only password update', () async {
    final repository = _OrdinarySessionRepository();
    final notifier = AuthNotifier(repository);
    addTearDown(notifier.dispose);

    final updated = await notifier.updatePassword(password: 'new-password');

    expect(updated, isFalse);
    expect(repository.updatedPassword, isNull);
  });

  test(
    'a failed profile write is retried at the next successful sign-in',
    () async {
      SharedPreferences.setMockInitialValues({});
      final repository = _PendingProfileRecoveryRepository();
      final notifier = AuthNotifier(repository);
      addTearDown(notifier.dispose);

      await notifier.register(
        name: 'Jane Doe',
        email: 'jane@richwell.edu.ph',
        password: 'password123',
        username: 'jane_doe',
        studentId: '12345',
      );
      expect(notifier.state.profileSyncPending, isTrue);

      await notifier.login('jane@richwell.edu.ph', 'password123');

      expect(repository.syncedUser?.username, 'jane_doe');
      expect(repository.syncedUser?.studentId, '12345');
      expect(notifier.state.profileSyncPending, isFalse);
      expect(notifier.state.isLoading, isFalse);
    },
  );

  testWidgets('login accepts a username and passes it to authentication', (
    tester,
  ) async {
    final repository = _RecordingAuthRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'campus_user');
    await tester.enterText(find.byType(TextFormField).last, 'password123');

    final signInButton = find.byType(ElevatedButton);
    await tester.ensureVisible(signInButton);
    await tester.tap(signInButton);
    await tester.pumpAndSettle();

    expect(repository.identifier, 'campus_user');
    expect(find.text('Please enter a valid email address'), findsNothing);
  });

  testWidgets('forgot password sends a Supabase reset email', (tester) async {
    final repository = _RecordingAuthRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).first,
      'student@richwell.edu.ph',
    );
    final resetButton = find.text('Forgot Password?');
    await tester.ensureVisible(resetButton);
    await tester.tap(resetButton);
    await tester.pumpAndSettle();

    expect(find.byType(ForgotPasswordOtpDialog), findsOneWidget);
    await tester.tap(find.text('Send Reset Email'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(repository.resetEmail, 'student@richwell.edu.ph');
    expect(find.text('Password Reset Email Sent'), findsOneWidget);
    expect(find.text('st***@richwell.edu.ph'), findsOneWidget);

    final otpFields = find.descendant(
      of: find.byType(ForgotPasswordOtpDialog),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(otpFields.first, '123456');
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();

    expect(repository.verifiedEmail, 'student@richwell.edu.ph');
    expect(repository.verifiedOtp, '123456');
  });

  testWidgets('reset password screen blocks unauthorized direct access', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        ],
        child: const MaterialApp(home: ResetPasswordScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Verification Required'), findsOneWidget);
    expect(find.text('Go to Forgot Password'), findsOneWidget);
  });

  testWidgets('verify email screen checks Supabase link verification', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = _RecordingAuthRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(
          home: VerifyEmailScreen(initialEmail: 'student@richwell.edu.ph'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Verify Your Email'), findsOneWidget);
    expect(find.text('student@richwell.edu.ph'), findsOneWidget);
    expect(find.text('Resend Link'), findsOneWidget);
    final linkButton = find.text("I've Verified My Email");
    await tester.ensureVisible(linkButton);
    await tester.tap(linkButton);
    await tester.pumpAndSettle();

    expect(repository.verifiedEmail, 'student@richwell.edu.ph');
    expect(tester.takeException(), isNull);
  });

  testWidgets('verify email accepts a typed 6-digit signup code', (
    tester,
  ) async {
    final repository = _RecordingAuthRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(
          home: VerifyEmailScreen(initialEmail: 'student@richwell.edu.ph'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '123456');
    await tester.tap(find.text('Verify Code'));
    await tester.pumpAndSettle();

    expect(repository.verifiedOtpEmail, 'student@richwell.edu.ph');
    expect(repository.verifiedOtp, '123456');
    expect(tester.takeException(), isNull);
  });
}

class _RecordingAuthRepository extends FakeAuthRepository {
  String? identifier;
  String? resetEmail;
  String? verifiedEmail;
  String? verifiedOtpEmail;
  String? verifiedOtp;
  String? updatedPassword;

  @override
  Future<AuthResponse> verifyEmail({required String email}) async {
    verifiedEmail = email;
    throw StateError('Stop navigation in unit test');
  }

  @override
  Future<AuthResponse> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    verifiedOtpEmail = email;
    verifiedOtp = token;
    throw StateError('Stop navigation in unit test');
  }

  @override
  Future<AuthResponse> login({
    required String identifier,
    required String password,
  }) async {
    this.identifier = identifier;
    throw StateError('Reject test login');
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    resetEmail = email;
  }

  @override
  Future<void> verifyPasswordResetOtp({
    required String email,
    required String token,
  }) async {
    verifiedEmail = email;
    verifiedOtp = token;
    throw StateError('Stop navigation in unit test');
  }

  @override
  Future<void> updatePassword({required String password}) async {
    updatedPassword = password;
  }
}

class _DelayedRegistrationRepository extends FakeAuthRepository {
  final Completer<RegistrationResult> completer =
      Completer<RegistrationResult>();
  int registrationCount = 0;

  @override
  Future<RegistrationResult> register({
    required String name,
    required String email,
    required String password,
    String? username,
    String? studentId,
  }) {
    registrationCount++;
    return completer.future;
  }
}

class _PendingProfileRecoveryRepository extends FakeAuthRepository {
  UserModel? syncedUser;

  @override
  Future<RegistrationResult> register({
    required String name,
    required String email,
    required String password,
    String? username,
    String? studentId,
  }) async {
    return RegistrationResult(
      session: AuthResponse(
        token: '',
        user: UserModel(id: 'user_pending', name: name, email: email),
      ),
      profileSyncPending: true,
    );
  }

  @override
  Future<void> syncUserProfile(UserModel user) async {
    syncedUser = user;
  }
}

class _CreatedAccountRecoveryRepository extends FakeAuthRepository {
  @override
  Future<RegistrationResult> register({
    required String name,
    required String email,
    required String password,
    String? username,
    String? studentId,
  }) async {
    throw StateError('Profile setup failed after account creation');
  }

  @override
  Future<UserModel?> getCurrentUser() async => const UserModel(
    id: 'created-user',
    name: 'Jane Doe',
    email: 'jane@richwell.edu.ph',
    username: 'jane_doe',
    studentId: '12345',
  );
}

class _PasswordUpdateRepository extends FakeAuthRepository {
  String? updatedPassword;

  @override
  bool get isRecoverySessionValid => true;

  @override
  String? get recoveryUserId => 'recovery-user';

  @override
  Future<void> updatePassword({required String password}) async {
    updatedPassword = password;
  }
}

class _RecoverySessionRepository extends FakeAuthRepository {
  bool expired = false;

  @override
  bool get isRecoverySessionValid => !expired;

  @override
  String? get recoveryUserId => expired ? null : 'recovery-user';

  @override
  Future<void> verifyPasswordResetOtp({
    required String email,
    required String token,
  }) async {}

  @override
  Future<void> updatePassword({required String password}) async {}
}

class _OrdinarySessionRepository extends FakeAuthRepository {
  String? updatedPassword;

  @override
  bool get isRecoverySessionValid => false;

  @override
  Future<void> updatePassword({required String password}) async {
    throw StateError('Recovery authorization required');
  }
}

class _MismatchedRecoverySessionRepository extends FakeAuthRepository {
  @override
  bool get isRecoverySessionValid => false;

  @override
  String? get recoveryUserId => null;

  @override
  Future<void> verifyPasswordResetOtp({
    required String email,
    required String token,
  }) async {}
}
