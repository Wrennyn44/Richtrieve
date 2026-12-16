import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_app/core/routing/app_router.dart';
import 'package:my_app/features/admin/services/admin_access.dart';
import 'package:my_app/features/admin/services/admin_service.dart';
import 'package:my_app/features/admin/widgets/admin_access_gate.dart';
import 'package:my_app/features/auth/data/models/auth_response.dart';
import 'package:my_app/features/auth/data/repositories/auth_repository.dart';
import 'package:my_app/features/auth/presentation/screens/login_screen.dart';
import 'package:my_app/features/auth/presentation/state/auth_provider.dart';
import 'package:my_app/shared/models/user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('admin routes hide their content from non-admin accounts', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        adminAccessProvider.overrideWith(
          (ref) => Stream.value(AdminAccess.denied),
        ),
      ],
    );
    addTearDown(container.dispose);
    final router = container.read(appRouterProvider);
    addTearDown(router.dispose);

    router.go('/admin/users');
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin access required'), findsOneWidget);
    expect(find.text('User management'), findsNothing);
  });

  testWidgets('admin route content is shown only for verified admins', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          adminAccessProvider.overrideWith(
            (ref) => Stream.value(AdminAccess.allowed),
          ),
        ],
        child: const MaterialApp(
          home: AdminAccessGate(child: Text('Protected admin content')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Protected admin content'), findsOneWidget);
  });

  testWidgets('admin base route opens the responsive dashboard for admins', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        adminAccessProvider.overrideWith(
          (ref) => Stream.value(AdminAccess.allowed),
        ),
        adminServiceProvider.overrideWithValue(const EmptyAdminService()),
      ],
    );
    addTearDown(container.dispose);
    final router = container.read(appRouterProvider);
    addTearDown(router.dispose);
    router.go('/admin');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Registered users'), findsOneWidget);
    expect(find.text('Open reports'), findsOneWidget);
  });

  testWidgets('admin map verification route opens for authorized admins', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        adminAccessProvider.overrideWith(
          (ref) => Stream.value(AdminAccess.allowed),
        ),
        adminServiceProvider.overrideWithValue(const EmptyAdminService()),
      ],
    );
    addTearDown(container.dispose);
    final router = container.read(appRouterProvider);
    addTearDown(router.dispose);
    router.go('/admin/map-verification');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Map verification'), findsOneWidget);
  });

  test('isAdminProfileRole and UserModel.isActiveAdmin support role=admin', () {
    expect(isAdminProfileRole('admin'), isTrue);
    expect(isAdminProfileRole('administrator'), isTrue);
    expect(isAdminProfileRole('student'), isFalse);

    const activeAdmin = UserModel(
      id: '1',
      name: 'Admin',
      email: 'grimaldojosemarie123@gmail.com',
      role: 'admin',
      accountStatus: 'Active',
    );
    const suspendedAdmin = UserModel(
      id: '2',
      name: 'Suspended',
      email: 'a@b.com',
      role: 'admin',
      accountStatus: 'Suspended',
    );
    const student = UserModel(
      id: '3',
      name: 'Student',
      email: 's@b.com',
      role: 'student',
      accountStatus: 'Active',
    );

    expect(activeAdmin.isActiveAdmin, isTrue);
    expect(suspendedAdmin.isActiveAdmin, isFalse);
    expect(student.isActiveAdmin, isFalse);
  });

  testWidgets('admin login grants access for active role=admin and denies non-admins', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final repo = _RoleAwareAuthRepository();
    final router = GoRouter(
      initialLocation: '/admin/login',
      routes: [
        GoRoute(
          path: '/admin/login',
          builder: (_, _) => const LoginScreen(adminOnly: true),
        ),
        GoRoute(
          path: '/admin/dashboard',
          builder: (_, _) => const Scaffold(body: Text('Admin Dashboard')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    // Non-admin is signed out with access denied message.
    repo.nextRole = 'student';
    await tester.enterText(
      find.byType(TextFormField).first,
      'student@richwell.edu.ph',
    );
    await tester.enterText(find.byType(TextFormField).last, 'password123');
    final signInBtn = find.byType(ElevatedButton);
    await tester.ensureVisible(signInBtn);
    await tester.tap(signInBtn);
    await tester.pumpAndSettle();

    expect(repo.logoutCount, 1);
    expect(
      find.text('Access denied: Admin privileges required'),
      findsWidgets,
    );

    ScaffoldMessenger.of(
      tester.element(find.byType(LoginScreen)),
    ).clearSnackBars();
    await tester.pumpAndSettle();

    // Active role=admin is redirected to /admin/dashboard.
    repo.nextRole = 'admin';
    await tester.enterText(
      find.byType(TextFormField).first,
      'grimaldojosemarie123@gmail.com',
    );
    await tester.ensureVisible(signInBtn);
    await tester.tap(signInBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Admin Dashboard'), findsOneWidget);
  });
}

class _RoleAwareAuthRepository extends FakeAuthRepository {
  String nextRole = 'student';
  int logoutCount = 0;

  @override
  Future<AuthResponse> login({
    required String identifier,
    required String password,
  }) async {
    return AuthResponse(
      token: 'jwt',
      user: UserModel(
        id: 'uid-1',
        name: 'Admin User',
        email: identifier,
        role: nextRole,
        accountStatus: 'Active',
      ),
    );
  }

  @override
  Future<void> logout() async {
    logoutCount++;
  }
}
