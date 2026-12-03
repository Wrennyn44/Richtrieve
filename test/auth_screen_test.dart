import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/features/auth/data/models/auth_response.dart';
import 'package:my_app/features/auth/data/repositories/auth_repository.dart';
import 'package:my_app/features/auth/presentation/screens/login_screen.dart';
import 'package:my_app/features/auth/presentation/screens/register_screen.dart';
import 'package:my_app/features/auth/presentation/state/auth_provider.dart';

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
}

class _RecordingAuthRepository implements AuthRepository {
  String? identifier;

  @override
  Future<AuthResponse> login({
    required String identifier,
    required String password,
  }) async {
    this.identifier = identifier;
    throw StateError('Reject test login');
  }

  @override
  Future<AuthResponse> register({
    required String name,
    required String email,
    required String password,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> logout() async {}
}
