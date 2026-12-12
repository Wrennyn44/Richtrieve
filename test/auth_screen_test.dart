import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/features/auth/data/models/auth_response.dart';
import 'package:my_app/features/auth/data/repositories/auth_repository.dart';
import 'package:my_app/features/auth/presentation/screens/login_screen.dart';
import 'package:my_app/features/auth/presentation/screens/register_screen.dart';
import 'package:my_app/features/auth/presentation/screens/verify_email_screen.dart';
import 'package:my_app/features/auth/presentation/state/auth_provider.dart';
import 'package:my_app/shared/models/user_model.dart';

void main() {
  testWidgets('login screen renders on a phone-sized viewport', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: LoginScreen())),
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
      const ProviderScope(child: MaterialApp(home: RegisterScreen())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Student ID'), findsOneWidget);
    expect(find.textContaining('Create Account'), findsOneWidget);
    expect(tester.takeException(), isNull);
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

  testWidgets('verify email screen renders 6-box code input and submits code', (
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
    expect(find.byType(TextField), findsNWidgets(6));

    const code = '123456';
    for (var i = 0; i < 6; i++) {
      await tester.enterText(find.byType(TextField).at(i), code[i]);
    }
    await tester.pumpAndSettle();

    expect(repository.verifiedEmail, 'student@richwell.edu.ph');
    expect(repository.verifiedCode, '123456');
    expect(tester.takeException(), isNull);
  });
}

class _RecordingAuthRepository extends FakeAuthRepository {
  String? identifier;
  String? verifiedEmail;
  String? verifiedCode;

  @override
  Future<AuthResponse> verifyEmail({
    required String email,
    required String code,
  }) async {
    verifiedEmail = email;
    verifiedCode = code;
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
