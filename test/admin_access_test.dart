import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/routing/app_router.dart';
import 'package:my_app/features/admin/services/admin_access.dart';
import 'package:my_app/features/admin/services/admin_service.dart';
import 'package:my_app/features/admin/widgets/admin_access_gate.dart';
import 'package:my_app/features/auth/data/repositories/auth_repository.dart';
import 'package:my_app/features/auth/presentation/state/auth_provider.dart';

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
}
