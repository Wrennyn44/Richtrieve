import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/app.dart';
import 'package:my_app/core/routing/app_router.dart';
import 'package:my_app/features/home/presentation/screens/home_screen.dart';
import 'package:my_app/features/profile/presentation/screens/profile_screen.dart';

void main() {
  testWidgets('app loads onboarding screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LostAndFoundApp()));

    await tester.pumpAndSettle();

    expect(find.text('Safe & Private'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('feed is empty when there are no reports', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: HomeScreen())),
    );
    await tester.pumpAndSettle();

    expect(find.text('No reports yet'), findsOneWidget);
    expect(find.textContaining('Casio'), findsNothing);
  });

  testWidgets('profile renders hero stats and menu actions', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: ProfileScreen())),
    );
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();

    expect(find.text('PROFILE'), findsOneWidget);
    expect(find.text('Reported'), findsOneWidget);
    expect(find.text('Resolved'), findsOneWidget);
    expect(find.text('My reports'), findsOneWidget);
    expect(find.text('Resolved items'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);
  });

  testWidgets('settings replaces inbox in the bottom navigation', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final router = container.read(appRouterProvider);
    router.go('/settings');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    final destinations = tester
        .widget<NavigationBar>(find.byType(NavigationBar))
        .destinations
        .whereType<NavigationDestination>()
        .map((destination) => destination.label);
    expect(destinations, contains('Settings'));
    expect(destinations, isNot(contains('Inbox')));
    expect(find.text('Settings'), findsWidgets);
  });
}
